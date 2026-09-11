/// An in-memory source. No engine, no network, no database.
///
/// Its job is to prove SC-008: the domain suite must run to completion with
/// no execution engine present and no network access. It is also the first
/// implementor the contract suite runs against, which means the contract is
/// exercised before anything real exists to exercise it.
library;

import 'package:manga_reader/domain/model/cancellation.dart';
import 'package:manga_reader/domain/model/chapter.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/page_reference.dart';
import 'package:manga_reader/domain/model/paged_result.dart';
import 'package:manga_reader/domain/model/search_filter.dart';
import 'package:manga_reader/domain/model/source_failure.dart';
import 'package:manga_reader/domain/model/source_result.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/domain/repository/source_repository.dart';

/// Faults the harness can arrange. Mirrors the contract suite's enum without
/// importing it, so production-shaped code never depends on test scaffolding.
enum FakeFault { offline, unreachable, throttled, garbage }

/// Degenerate but legitimate data shapes the fake can serve on demand.
enum FakeDegenerate {
  emptyChapter,
  duplicateChapterNumbers,
  nonSequentialChapterNumbers,
  absentChapterNumbers,
  unparseableDate,
  hugeChapterList,
}

class FakeSource implements SourceRepository {
  FakeSource({
    SourceId? id,
    int titleCount = 7,
    this.pageSize = 3,
  })  : id = id ?? const SourceId('fake.source'),
        _titles = <Title>[] {
    for (int i = 0; i < titleCount; i++) {
      final TitleId titleId = TitleId(this.id, 'title-$i');
      _titles.add(
        Title(
          id: titleId,
          name: 'Fake Title $i',
          coverRef: 'https://fixtures.invalid/cover-$i.jpg',
          description: 'A title that exists only in memory.',
          authors: <String>['Author $i'],
          tags: <String>['fixture', if (i.isEven) 'even' else 'odd'],
          status: PublicationStatus.ongoing,
        ),
      );
      _chapters[titleId] = List<Chapter>.generate(
        4,
        (int c) => Chapter(
          id: ChapterId(titleId, 'ch-$c'),
          number: c + 1.0,
          name: 'Chapter ${c + 1}',
          publishedAt: DateTime.utc(2026, 1, c + 1),
          language: 'en',
        ),
      );
    }
  }

  @override
  final SourceId id;

  final int pageSize;
  final List<Title> _titles;
  final Map<TitleId, List<Chapter>> _chapters = <TitleId, List<Chapter>>{};

  /// Consumed by the next call, then cleared. One arrangement, one failure.
  FakeFault? pendingFault;

  /// Sticky, unlike [pendingFault]: a degenerate catalogue is a state the
  /// source is in, not a one-shot event.
  FakeDegenerate? degenerate;

  @override
  List<FilterDefinition> get supportedFilters => const <FilterDefinition>[
        FilterDefinition(
          key: 'status',
          kind: FilterKind.select,
          label: 'Status',
          options: <String>['ongoing', 'completed'],
        ),
      ];

  TitleId get firstTitleId => _titles.first.id;
  ChapterId get firstChapterId => _chapters[_titles.first.id]!.first.id;

  @override
  Future<SourceResult<PagedResult<Title>>> popular({
    PageCursor? cursor,
    CancellationToken? cancel,
  }) =>
      _paged(_titles, cursor, cancel);

  @override
  Future<SourceResult<PagedResult<Title>>> latest({
    PageCursor? cursor,
    CancellationToken? cancel,
  }) =>
      _paged(_titles.reversed.toList(), cursor, cancel);

  @override
  Future<SourceResult<PagedResult<Title>>> search({
    required String query,
    List<FilterValue> filters = const <FilterValue>[],
    PageCursor? cursor,
    CancellationToken? cancel,
  }) {
    final List<Title> matches = _titles
        .where((Title t) => t.name.toLowerCase().contains(query.toLowerCase()))
        .toList();
    return _paged(matches, cursor, cancel);
  }

  @override
  Future<SourceResult<Title>> details(
    TitleId id, {
    CancellationToken? cancel,
  }) async {
    final SourceFailure? failure = await _precondition(cancel);
    if (failure != null) {
      return Failed<Title>(failure);
    }
    final Title? found =
        _titles.where((Title t) => t.id == id).cast<Title?>().firstOrNull;
    if (found == null) {
      return const Failed<Title>(
        UnusableResponse(detail: 'unknown title'),
      );
    }
    return Ok<Title>(found);
  }

  @override
  Future<SourceResult<List<Chapter>>> chapters(
    TitleId id, {
    CancellationToken? cancel,
  }) async {
    final SourceFailure? failure = await _precondition(cancel);
    if (failure != null) {
      return Failed<List<Chapter>>(failure);
    }
    return Ok<List<Chapter>>(_degenerateChapters(id) ?? _chapters[id] ?? const <Chapter>[]);
  }

  @override
  Future<SourceResult<List<PageReference>>> pages(
    ChapterId id, {
    CancellationToken? cancel,
  }) async {
    final SourceFailure? failure = await _precondition(cancel);
    if (failure != null) {
      return Failed<List<PageReference>>(failure);
    }
    if (degenerate == FakeDegenerate.emptyChapter) {
      // A real occurrence: a chapter announced in the list whose pages the
      // source has not published yet.
      return const Ok<List<PageReference>>(<PageReference>[]);
    }
    return Ok<List<PageReference>>(
      List<PageReference>.generate(
        5,
        (int i) => PageReference(
          index: i,
          imageUrl: 'https://fixtures.invalid/${id.value}/$i.jpg',
          requestHeaders: const <String, String>{'Referer': 'https://fixtures.invalid/'},
        ),
      ),
    );
  }

  List<Chapter>? _degenerateChapters(TitleId id) {
    final FakeDegenerate? kind = degenerate;
    if (kind == null) {
      return null;
    }
    Chapter make(int i, {double? number, DateTime? at}) => Chapter(
          id: ChapterId(id, 'ch-$i'),
          number: number,
          name: 'Chapter $i',
          publishedAt: at,
          language: 'en',
        );
    return switch (kind) {
      FakeDegenerate.emptyChapter => null,
      FakeDegenerate.duplicateChapterNumbers => <Chapter>[
          make(0, number: 1, at: DateTime.utc(2026, 1, 1)),
          make(1, number: 1, at: DateTime.utc(2026, 1, 2)),
          make(2, number: 2, at: DateTime.utc(2026, 1, 3)),
        ],
      FakeDegenerate.nonSequentialChapterNumbers => <Chapter>[
          make(0, number: 12, at: DateTime.utc(2026, 1, 1)),
          make(1, number: 3, at: DateTime.utc(2026, 1, 2)),
          make(2, number: 105.5, at: DateTime.utc(2026, 1, 3)),
        ],
      FakeDegenerate.absentChapterNumbers => <Chapter>[
          make(0, at: DateTime.utc(2026, 1, 1)),
          make(1, number: 1, at: DateTime.utc(2026, 1, 2)),
        ],
      // An unreadable date arrives as null: the parser refused to invent one.
      FakeDegenerate.unparseableDate => <Chapter>[
          make(0, number: 1),
          make(1, number: 2, at: DateTime.utc(2026, 1, 2)),
        ],
      FakeDegenerate.hugeChapterList => List<Chapter>.generate(
          3000,
          (int i) => make(i, number: i + 1.0, at: DateTime.utc(2026, 1, 1)),
        ),
    };
  }

  Future<SourceResult<PagedResult<Title>>> _paged(
    List<Title> all,
    PageCursor? cursor,
    CancellationToken? cancel,
  ) async {
    final SourceFailure? failure = await _precondition(cancel);
    if (failure != null) {
      return Failed<PagedResult<Title>>(failure);
    }
    final int offset = cursor == null ? 0 : int.parse(cursor.value);
    final List<Title> slice = all.skip(offset).take(pageSize).toList();
    final bool hasMore = offset + slice.length < all.length;
    return Ok<PagedResult<Title>>(
      PagedResult<Title>(
        items: slice,
        hasMore: hasMore,
        nextCursor:
            hasMore ? PageCursor('${offset + slice.length}') : null,
      ),
    );
  }

  /// Cancellation and arranged faults, checked in that order because a
  /// cancelled call should report cancellation whatever else was arranged.
  Future<SourceFailure?> _precondition(CancellationToken? cancel) async {
    await Future<void>.delayed(Duration.zero);
    if (cancel?.isCancelled ?? false) {
      return const Cancelled();
    }
    final FakeFault? fault = pendingFault;
    pendingFault = null;
    return switch (fault) {
      null => null,
      FakeFault.offline => const NoConnectivity(),
      FakeFault.unreachable => const SourceUnreachable(cause: 'arranged'),
      FakeFault.throttled =>
        const Throttled(retryAfter: Duration(seconds: 30)),
      FakeFault.garbage =>
        const UnusableResponse(detail: 'arranged malformed payload'),
    };
  }
}
