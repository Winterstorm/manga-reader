/// Where reading is remembered.
///
/// Two rules shape everything here, and both are answers to mistakes this
/// project has already made.
///
/// **There is no per-title record.** Where a title resumes from is a
/// query over the per-chapter rows — the most recently updated one —
/// rather than a second thing that is written alongside them. A second
/// copy of one truth is a second answer to the same question, and they
/// disagree the first time anything writes to one of them. That is not
/// hypothetical here: a cached list of sources let a source be switched
/// off and never back on, because the screen and the registry held
/// different ideas of the same fact.
///
/// **Writing is the durability guarantee, so it is not batched.** The
/// requirement is that an abrupt termination loses no more than one page,
/// and an abrupt termination runs no lifecycle callback — so the usual
/// debounce-and-flush-on-pause satisfies the polite case and fails
/// precisely the one the requirement names.
library;

import 'package:clock/clock.dart';
import 'package:drift/drift.dart';

import '../../domain/model/identifiers.dart';
import '../../domain/model/reading.dart';
import 'database.dart';

class ReadingProgressDao {
  const ReadingProgressDao(this._db);

  final AppDatabase _db;

  /// Called on every page change.
  ///
  /// Callers do not await this on the path that shows the next page: the
  /// write goes to the isolate the database already runs on, and what the
  /// UI pays is a message send.
  ///
  /// [chapterLabel] is stored when given and kept when not, so a write
  /// from a caller that does not know the label never erases one.
  Future<void> recordPage(
    ChapterId chapter, {
    required int page,
    int? pageCount,
    String? chapterLabel,
  }) =>
      _db.into(_db.readingPositions).insert(
            ReadingPositionsCompanion.insert(
              sourceId: chapter.title.source.value,
              titleId: chapter.title.value,
              chapterId: chapter.value,
              page: Value<int>(page),
              pageCount: Value<int?>(pageCount),
              chapterLabel: Value<String?>(chapterLabel),
              updatedAt: Value<DateTime>(clock.now()),
            ),
            onConflict: DoUpdate(
              (_) => ReadingPositionsCompanion(
                page: Value<int>(page),
                pageCount: Value<int?>(pageCount),
                chapterLabel: chapterLabel == null
                    ? const Value<String?>.absent()
                    : Value<String?>(chapterLabel),
                updatedAt: Value<DateTime>(clock.now()),
              ),
            ),
          );

  /// Keeps the title's name and cover for Continue reading. Written when
  /// a chapter opens and the title's details are at hand; a recorded next
  /// chapter is kept.
  Future<void> recordTitle(
    TitleId title, {
    required String name,
    String? coverRef,
  }) =>
      _db.into(_db.titleSnapshots).insert(
            TitleSnapshotsCompanion.insert(
              sourceId: title.source.value,
              titleId: title.value,
              name: name,
              coverRef: Value<String?>(coverRef),
              updatedAt: Value<DateTime>(clock.now()),
            ),
            onConflict: DoUpdate(
              (_) => TitleSnapshotsCompanion(
                name: Value<String>(name),
                coverRef: Value<String?>(coverRef),
                updatedAt: Value<DateTime>(clock.now()),
              ),
            ),
          );

  /// Called when a chapter opens. Opening the chapter that was offered as
  /// next means it is no longer next — it is being read — so the offer is
  /// withdrawn. Separate from [recordTitle] because it needs no details:
  /// it holds even when the title's page cannot be reached.
  Future<void> openedChapter(ChapterId chapter) =>
      (_db.update(_db.titleSnapshots)
            ..where(($TitleSnapshotsTable t) =>
                _isTitle(chapter.title)(t) &
                t.nextChapterId.equals(chapter.value)))
          .write(const TitleSnapshotsCompanion(
        nextChapterId: Value<String?>(null),
        nextChapterLabel: Value<String?>(null),
      ));

  /// Called when a chapter is finished and the sequence has another.
  /// Without a snapshot there is no title to attach it to, and nothing is
  /// written: the snapshot is created when a chapter opens, which comes
  /// first.
  Future<void> recordNext(ChapterId next, {required String label}) =>
      (_db.update(_db.titleSnapshots)..where(_isTitle(next.title))).write(
        TitleSnapshotsCompanion(
          nextChapterId: Value<String?>(next.value),
          nextChapterLabel: Value<String?>(label),
          updatedAt: Value<DateTime>(clock.now()),
        ),
      );

  /// The most recent position across every title, with its title's
  /// snapshot. Null when nothing has been read, or when the title of the
  /// most recent position has no snapshot — there is nothing to draw it
  /// with, and inventing a name would be worse than no cell.
  Future<(ReadingPosition, TitleSnapshot)?> mostRecent() async {
    final ReadingPositionRow? row = await (_db.select(_db.readingPositions)
          ..orderBy(<OrderClauseGenerator<$ReadingPositionsTable>>[
            ($ReadingPositionsTable t) => OrderingTerm.desc(t.updatedAt),
            // Finishing a chapter also marks the ones before it, at the
            // same instant. Those carry no page count unless they were
            // opened, so among a tie the chapter actually read comes first.
            ($ReadingPositionsTable t) =>
                OrderingTerm.asc(t.pageCount.isNull()),
          ])
          ..limit(1))
        .getSingleOrNull();
    if (row == null) {
      return null;
    }
    final TitleId title = TitleId(SourceId(row.sourceId), row.titleId);
    final TitleSnapshotRow? snapshot = await _snapshotRow(title);
    if (snapshot == null) {
      return null;
    }
    return (
      _toPosition(row),
      TitleSnapshot(
        title: title,
        name: snapshot.name,
        coverRef: snapshot.coverRef,
        nextChapter: snapshot.nextChapterId == null
            ? null
            : ChapterId(title, snapshot.nextChapterId!),
        nextChapterLabel: snapshot.nextChapterLabel,
      ),
    );
  }

  Future<TitleSnapshotRow?> _snapshotRow(TitleId title) =>
      (_db.select(_db.titleSnapshots)..where(_isTitle(title)))
          .getSingleOrNull();

  Expression<bool> Function($TitleSnapshotsTable) _isTitle(TitleId title) =>
      ($TitleSnapshotsTable t) =>
          t.sourceId.equals(title.source.value) &
          t.titleId.equals(title.value);

  Future<void> markFinished(ChapterId chapter) => _setFinished(chapter, true);

  /// Undoing an implicit mark. It deliberately does not clear the page:
  /// marking a chapter unread is not forgetting where you were in it.
  Future<void> markUnfinished(ChapterId chapter) =>
      _setFinished(chapter, false);

  Future<void> _setFinished(ChapterId chapter, bool finished) async {
    final int updated = await (_db.update(_db.readingPositions)
          ..where(_isChapter(chapter)))
        .write(ReadingPositionsCompanion(
      finished: Value<bool>(finished),
      updatedAt: Value<DateTime>(clock.now()),
    ));
    if (updated == 0) {
      await _db.into(_db.readingPositions).insertOnConflictUpdate(
            ReadingPositionsCompanion.insert(
              sourceId: chapter.title.source.value,
              titleId: chapter.title.value,
              chapterId: chapter.value,
              finished: Value<bool>(finished),
              updatedAt: Value<DateTime>(clock.now()),
            ),
          );
    }
  }

  /// Marks every chapter earlier than [chapter] in [order] as read.
  ///
  /// [order] is the sequence the source returned, and it is passed in
  /// rather than derived because chapter numbers repeat, skip and are
  /// absent. Feature 001 refused to invent them; ordering by them here
  /// would reinvent the invention one layer up.
  ///
  /// Chapters marked this way get no page and no page count: nothing is
  /// known about them except that the reader has decided they are behind.
  Future<void> markEverythingBefore(
    ChapterId chapter,
    List<ChapterId> order,
  ) async {
    final int index = order.indexOf(chapter);
    if (index <= 0) {
      return;
    }
    await _db.batch((Batch batch) {
      for (final ChapterId earlier in order.take(index)) {
        batch.insert(
          _db.readingPositions,
          ReadingPositionsCompanion.insert(
            sourceId: earlier.title.source.value,
            titleId: earlier.title.value,
            chapterId: earlier.value,
            finished: const Value<bool>(true),
            updatedAt: Value<DateTime>(clock.now()),
          ),
          onConflict: DoUpdate(
            (_) => ReadingPositionsCompanion(
              finished: const Value<bool>(true),
              updatedAt: Value<DateTime>(clock.now()),
            ),
          ),
        );
      }
    });
  }

  Future<ReadingPosition?> positionFor(ChapterId chapter) async {
    final ReadingPositionRow? row = await (_db.select(_db.readingPositions)
          ..where(_isChapter(chapter)))
        .getSingleOrNull();
    return row == null ? null : _toPosition(row);
  }

  /// Where a title continues from.
  ///
  /// A query, never a stored pointer. Returns the position updated most
  /// recently among the title's chapters — which is where the reader
  /// actually was, even if it is not the furthest they have got.
  Future<ReadingPosition?> resume(TitleId title) async {
    final ReadingPositionRow? row = await (_db.select(_db.readingPositions)
          ..where(($ReadingPositionsTable t) =>
              t.sourceId.equals(title.source.value) &
              t.titleId.equals(title.value))
          ..orderBy(<OrderClauseGenerator<$ReadingPositionsTable>>[
            ($ReadingPositionsTable t) =>
                OrderingTerm.desc(t.updatedAt),
          ])
          ..limit(1))
        .getSingleOrNull();
    return row == null ? null : _toPosition(row);
  }

  /// Every finished chapter of a title, in one query rather than one per
  /// row: a chapter list of three thousand must not become three thousand
  /// queries.
  Future<Set<ChapterId>> finishedIn(TitleId title) async {
    final List<ReadingPositionRow> rows = await (_db
            .select(_db.readingPositions)
          ..where(($ReadingPositionsTable t) =>
              t.sourceId.equals(title.source.value) &
              t.titleId.equals(title.value) &
              t.finished.equals(true)))
        .get();
    return <ChapterId>{
      for (final ReadingPositionRow row in rows)
        ChapterId(title, row.chapterId),
    };
  }

  /// Never null: a title with no row reads right to left in paged mode.
  /// The table holds departures from the default, so a fresh install has
  /// no rows and still behaves correctly.
  Future<ReadingPreference> preferenceFor(TitleId title) async {
    final ReadingPreferenceRow? row = await (_db.select(_db.readingPreferences)
          ..where(($ReadingPreferencesTable t) =>
              t.sourceId.equals(title.source.value) &
              t.titleId.equals(title.value)))
        .getSingleOrNull();
    if (row == null) {
      return ReadingPreference(title: title);
    }
    return ReadingPreference(
      title: title,
      mode: _mode(row.mode),
      direction: _direction(row.direction),
    );
  }

  Future<void> setPreference(
    TitleId title, {
    ReadingMode? mode,
    ReadingDirection? direction,
  }) async {
    final ReadingPreference current = await preferenceFor(title);
    final ReadingPreference next =
        current.copyWith(mode: mode, direction: direction);
    await _db.into(_db.readingPreferences).insertOnConflictUpdate(
          ReadingPreferencesCompanion.insert(
            sourceId: title.source.value,
            titleId: title.value,
            mode: next.mode.name,
            direction: next.direction.name,
            updatedAt: Value<DateTime>(clock.now()),
          ),
        );
  }

  Expression<bool> Function($ReadingPositionsTable) _isChapter(
    ChapterId chapter,
  ) =>
      ($ReadingPositionsTable t) =>
          t.sourceId.equals(chapter.title.source.value) &
          t.titleId.equals(chapter.title.value) &
          t.chapterId.equals(chapter.value);

  ReadingPosition _toPosition(ReadingPositionRow row) => ReadingPosition(
        chapter: ChapterId(
          TitleId(SourceId(row.sourceId), row.titleId),
          row.chapterId,
        ),
        page: row.page,
        pageCount: row.pageCount,
        finished: row.finished,
        updatedAt: row.updatedAt,
        chapterLabel: row.chapterLabel,
      );

  /// Unrecognised reads as the default rather than refusing the row: an
  /// older build must not decline to open a title because a newer one
  /// stored a mode it has never heard of.
  static ReadingMode _mode(String raw) => switch (raw) {
        'continuous' => ReadingMode.continuous,
        _ => ReadingMode.paged,
      };

  static ReadingDirection _direction(String raw) => switch (raw) {
        'leftToRight' => ReadingDirection.leftToRight,
        _ => ReadingDirection.rightToLeft,
      };
}
