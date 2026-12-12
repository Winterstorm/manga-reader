/// Reading progress: one record per chapter, and no second copy of it.
///
/// The contract in `contracts/reading-progress.md` turns on one claim:
/// there is no per-title pointer, so nothing can disagree with the
/// per-chapter rows. This project has already paid once for two copies of
/// one truth — a cached source list that let a switch be turned off and
/// never back on — and these tests are what stop it happening again.
library;

import 'package:clock/clock.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/data/persistence/database.dart';
import 'package:manga_reader/data/persistence/reading_progress_dao.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/reading.dart';

const SourceId source = SourceId('io.example');
final TitleId title = TitleId(source, 'title-1');
final TitleId other = TitleId(source, 'title-2');

ChapterId chapter(String id, [TitleId? of]) => ChapterId(of ?? title, id);

void main() {
  late AppDatabase db;
  late ReadingProgressDao dao;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    dao = ReadingProgressDao(db);
  });
  tearDown(() => db.close());

  group('a position per chapter', () {
    test('a chapter never opened has no position', () async {
      expect(await dao.positionFor(chapter('c1')), isNull);
    });

    test('recording a page can be read back', () async {
      await dao.recordPage(chapter('c1'), page: 6, pageCount: 20);
      final ReadingPosition? position = await dao.positionFor(chapter('c1'));
      expect(position!.page, 6);
      expect(position.pageCount, 20);
      expect(position.finished, isFalse);
    });

    test('a chapter returned to out of order resumes at its own page',
        () async {
      await dao.recordPage(chapter('c5'), page: 11);
      await dao.recordPage(chapter('c3'), page: 2);
      expect((await dao.positionFor(chapter('c5')))!.page, 11);
      expect((await dao.positionFor(chapter('c3')))!.page, 2);
    });

    test('positions do not leak between titles', () async {
      await dao.recordPage(chapter('c1'), page: 9);
      expect(await dao.positionFor(chapter('c1', other)), isNull);
    });
  });

  group('resume is a query, not a record', () {
    test('a title never opened resumes at nothing', () async {
      expect(await dao.resume(title), isNull);
    });

    test('a title resumes at the chapter read most recently', () async {
      // Not the furthest. Reading 5 and then 3 means the reader is in 3,
      // and that is where continuing should go.
      await dao.recordPage(chapter('c5'), page: 11);
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await dao.recordPage(chapter('c3'), page: 2);

      final ReadingPosition resumed = (await dao.resume(title))!;
      expect(resumed.chapter.value, 'c3');
      expect(resumed.page, 2);
    });

    test('resuming one title is unaffected by another', () async {
      await dao.recordPage(chapter('c1'), page: 4);
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await dao.recordPage(chapter('c9', other), page: 40);

      expect((await dao.resume(title))!.chapter.value, 'c1');
      expect((await dao.resume(other))!.chapter.value, 'c9');
    });
  });

  group('read state', () {
    test('finishing a chapter marks it read', () async {
      await dao.recordPage(chapter('c1'), page: 19, pageCount: 20);
      await dao.markFinished(chapter('c1'));
      expect((await dao.positionFor(chapter('c1')))!.finished, isTrue);
      expect(await dao.finishedIn(title), contains(chapter('c1')));
    });

    test('finishing a chapter marks the earlier unread ones read too',
        () async {
      // FR-014a. Reading from chapter 40 onward otherwise leaves
      // thirty-nine marked unread for good, and "unread" stops meaning
      // anything.
      final List<ChapterId> order = <ChapterId>[
        for (int i = 1; i <= 5; i++) chapter('c$i'),
      ];
      await dao.markEverythingBefore(chapter('c4'), order);

      final Set<ChapterId> finished = await dao.finishedIn(title);
      expect(finished, containsAll(order.take(3)));
      expect(finished, isNot(contains(chapter('c5'))));
    });

    test('implicitly marked chapters record that nothing is known of them',
        () async {
      await dao.markEverythingBefore(
        chapter('c3'),
        <ChapterId>[chapter('c1'), chapter('c2'), chapter('c3')],
      );
      final ReadingPosition marked = (await dao.positionFor(chapter('c1')))!;
      expect(marked.finished, isTrue);
      expect(marked.page, 0);
      expect(marked.pageCount, isNull,
          reason: 'nobody opened it, so nothing is known except that the '
              'reader has decided it is behind');
    });

    test('marking unread is possible and keeps the page', () async {
      // FR-014b. markEverythingBefore will sometimes be wrong — someone
      // jumping to the newest chapter has not read the rest — so the
      // mistake has to be undoable, and undoing it is not forgetting
      // where you were.
      await dao.recordPage(chapter('c1'), page: 7);
      await dao.markFinished(chapter('c1'));
      await dao.markUnfinished(chapter('c1'));

      final ReadingPosition position = (await dao.positionFor(chapter('c1')))!;
      expect(position.finished, isFalse);
      expect(position.page, 7);
    });

    test('marking everything before uses the order given, not chapter numbers',
        () async {
      // Chapter numbers repeat, skip and are absent. Feature 001 refused
      // to invent them; deriving an order from them here would reinvent
      // the invention.
      final List<ChapterId> order = <ChapterId>[
        chapter('later-but-first'),
        chapter('earlier-but-second'),
      ];
      await dao.markEverythingBefore(order[1], order);
      expect(await dao.finishedIn(title), <ChapterId>{order[0]});
    });
  });

  group('preferences', () {
    test('an unconfigured title reads right to left, paged', () async {
      final ReadingPreference preference = await dao.preferenceFor(title);
      expect(preference.mode, ReadingMode.paged);
      expect(preference.direction, ReadingDirection.rightToLeft);
    });

    test('a configured title keeps what it was given', () async {
      await dao.setPreference(title,
          mode: ReadingMode.continuous, direction: ReadingDirection.leftToRight);
      final ReadingPreference preference = await dao.preferenceFor(title);
      expect(preference.mode, ReadingMode.continuous);
      expect(preference.direction, ReadingDirection.leftToRight);
    });

    test('one title does not reach another', () async {
      await dao.setPreference(title, direction: ReadingDirection.leftToRight);
      expect((await dao.preferenceFor(other)).direction,
          ReadingDirection.rightToLeft);
    });

    test('setting one field leaves the other alone', () async {
      await dao.setPreference(title, direction: ReadingDirection.leftToRight);
      await dao.setPreference(title, mode: ReadingMode.continuous);
      final ReadingPreference preference = await dao.preferenceFor(title);
      expect(preference.direction, ReadingDirection.leftToRight);
      expect(preference.mode, ReadingMode.continuous);
    });

    test('a value written by a later version reads as the default', () async {
      // An older build must not refuse a title because a newer one stored
      // a mode it has never heard of.
      await db.customStatement(
        'INSERT INTO reading_preferences (source_id, title_id, mode, '
        "direction, updated_at) VALUES ('${source.value}', "
        "'${title.value}', 'spiral', 'diagonal', 0)",
      );
      final ReadingPreference preference = await dao.preferenceFor(title);
      expect(preference.mode, ReadingMode.paged);
      expect(preference.direction, ReadingDirection.rightToLeft);
    });
  });

  group('what Continue reading is drawn from (feature 004)', () {
    test('a position keeps its chapter label, and a write without one '
        'does not erase it', () async {
      await dao.recordPage(chapter('c1'),
          page: 2, pageCount: 20, chapterLabel: 'Chapter 1');
      await dao.recordPage(chapter('c1'), page: 3, pageCount: 20);
      final ReadingPosition? position = await dao.positionFor(chapter('c1'));
      expect(position!.page, 3);
      expect(position.chapterLabel, 'Chapter 1');
    });

    test('recordTitle keeps a recorded next chapter', () async {
      await dao.recordTitle(title, name: 'Title');
      await dao.recordNext(chapter('c4'), label: 'Chapter 4');
      await dao.recordTitle(title, name: 'Title', coverRef: 'new.png');
      await dao.recordPage(chapter('c3'), page: 1, pageCount: 9);
      expect((await dao.mostRecent())!.$2.nextChapter, chapter('c4'));
    });

    test('recordTitle upserts a snapshot', () async {
      await dao.recordTitle(title, name: 'Old name');
      await dao.recordTitle(title, name: 'New name', coverRef: 'c.png');
      await dao.recordPage(chapter('c1'), page: 1, pageCount: 9);
      final (ReadingPosition, TitleSnapshot)? recent = await dao.mostRecent();
      expect(recent!.$2.name, 'New name');
      expect(recent.$2.coverRef, 'c.png');
    });

    test('nothing read is no answer', () async {
      expect(await dao.mostRecent(), isNull);
    });

    test('a position with no snapshot is no answer', () async {
      await dao.recordPage(chapter('c1'), page: 1, pageCount: 9);
      expect(await dao.mostRecent(), isNull);
    });

    test('the most recent position across every title', () async {
      await withClock(Clock.fixed(DateTime.utc(2026, 1, 1)), () async {
        await dao.recordTitle(other, name: 'Other');
        await dao.recordPage(chapter('c1', other), page: 4, pageCount: 9);
      });
      await withClock(Clock.fixed(DateTime.utc(2026, 1, 2)), () async {
        await dao.recordTitle(title, name: 'Title');
        await dao.recordPage(chapter('c7'), page: 2, pageCount: 9);
      });
      final (ReadingPosition, TitleSnapshot)? recent = await dao.mostRecent();
      expect(recent!.$1.chapter, chapter('c7'));
      expect(recent.$2.name, 'Title');
    });

    test('finishing a chapter is still the most recent, not the chapters '
        'marked read with it', () async {
      await withClock(Clock.fixed(DateTime.utc(2026, 1, 3)), () async {
        await dao.recordTitle(title, name: 'Title');
        await dao.recordPage(chapter('c3'), page: 19, pageCount: 20);
        await dao.markFinished(chapter('c3'));
        await dao.markEverythingBefore(chapter('c3'),
            <ChapterId>[chapter('c1'), chapter('c2'), chapter('c3')]);
      });
      final (ReadingPosition, TitleSnapshot)? recent = await dao.mostRecent();
      expect(recent!.$1.chapter, chapter('c3'));
      expect(recent.$1.finished, isTrue);
    });

    test('recordNext sets the next chapter; opening it clears it', () async {
      await dao.recordTitle(title, name: 'Title');
      await dao.recordNext(chapter('c4'), label: 'Chapter 4');
      await dao.recordPage(chapter('c3'), page: 19, pageCount: 20);
      (ReadingPosition, TitleSnapshot)? recent = await dao.mostRecent();
      expect(recent!.$2.nextChapter, chapter('c4'));
      expect(recent.$2.nextChapterLabel, 'Chapter 4');

      // Opening some other chapter keeps it.
      await dao.openedChapter(chapter('c2'));
      recent = await dao.mostRecent();
      expect(recent!.$2.nextChapter, chapter('c4'));

      await dao.openedChapter(chapter('c4'));
      recent = await dao.mostRecent();
      expect(recent!.$2.nextChapter, isNull);
      expect(recent.$2.nextChapterLabel, isNull);
    });

    test('recordNext without a snapshot writes nothing', () async {
      await dao.recordNext(chapter('c4'), label: 'Chapter 4');
      await dao.recordPage(chapter('c3'), page: 1, pageCount: 20);
      expect(await dao.mostRecent(), isNull);
    });
  });
}
