/// Changing the search must cancel it, not race it (FR-006e).
///
/// The difference is invisible on a fast connection and expensive on a
/// slow one. A raced search lets every abandoned query run to completion:
/// the source is asked five times for five prefixes of one word, the rate
/// limiter dutifully queues all five, and the answer that finally lands
/// may be the one for a query the reader has already replaced.
///
/// Feature 001 built real cancellation for exactly this and made every
/// implementor honour it. These tests assert that this screen reaches for
/// it — by watching the token the search was handed, not by watching the
/// result, because a discarded result looks the same from outside.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/data/source/registry/source_registry.dart';
import 'package:manga_reader/domain/model/cancellation.dart';
import 'package:manga_reader/domain/model/chapter.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/page_reference.dart';
import 'package:manga_reader/domain/model/paged_result.dart';
import 'package:manga_reader/domain/model/search_filter.dart';
import 'package:manga_reader/domain/model/source_result.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/domain/repository/source_repository.dart';
import 'package:manga_reader/ui/search/providers.dart';

/// A source whose search never answers on its own, so the only thing that
/// can end it is cancellation.
class _HangingSource implements SourceRepository {
  _HangingSource(this.id);

  @override
  final SourceId id;

  final List<CancellationToken> tokens = <CancellationToken>[];
  final List<String> queries = <String>[];

  @override
  List<FilterDefinition> get supportedFilters => const <FilterDefinition>[
        FilterDefinition(
          key: 'status',
          kind: FilterKind.select,
          label: 'Status',
          options: <String>['Ongoing'],
        ),
      ];

  @override
  Future<SourceResult<PagedResult<Title>>> search({
    required String query,
    List<FilterValue> filters = const <FilterValue>[],
    PageCursor? cursor,
    CancellationToken? cancel,
  }) {
    queries.add(query);
    if (cancel != null) {
      tokens.add(cancel);
    }
    return Completer<SourceResult<PagedResult<Title>>>().future;
  }

  @override
  Future<SourceResult<PagedResult<Title>>> popular({
    PageCursor? cursor,
    CancellationToken? cancel,
  }) async =>
      Ok<PagedResult<Title>>(const PagedResult<Title>.last(<Title>[]));

  @override
  Future<SourceResult<PagedResult<Title>>> latest({
    PageCursor? cursor,
    CancellationToken? cancel,
  }) async =>
      Ok<PagedResult<Title>>(const PagedResult<Title>.last(<Title>[]));

  @override
  Future<SourceResult<Title>> details(TitleId id, {CancellationToken? cancel}) =>
      Completer<SourceResult<Title>>().future;

  @override
  Future<SourceResult<List<Chapter>>> chapters(TitleId id,
          {CancellationToken? cancel}) =>
      Completer<SourceResult<List<Chapter>>>().future;

  @override
  Future<SourceResult<List<PageReference>>> pages(ChapterId id,
          {CancellationToken? cancel}) =>
      Completer<SourceResult<List<PageReference>>>().future;
}

RegisteredSource _registered(SourceRepository repository) => RegisteredSource(
      repository: repository,
      isBuiltIn: true,
      isEnabled: true,
      isAdult: false,
    );

void main() {
  late _HangingSource first;
  late _HangingSource second;
  late ProviderContainer container;

  setUp(() {
    first = _HangingSource(const SourceId('first'));
    second = _HangingSource(const SourceId('second'));
    container = ProviderContainer(
      overrides: [
        searchableSourcesProvider.overrideWithValue(<RegisteredSource>[
          _registered(first),
          _registered(second),
        ]),
        searchSourceResolvedProvider.overrideWith((Ref ref) {
          final SourceId? chosen = ref.watch(searchSourceProvider);
          return chosen == second.id
              ? _registered(second)
              : _registered(first);
        }),
      ],
    );
    addTearDown(container.dispose);
  });

  /// Keeps the result provider alive the way a mounted screen does. A
  /// provider nobody is listening to is disposed immediately, which would
  /// make every one of these tests pass for the wrong reason.
  void listen() {
    container.listen(searchResultsProvider, (Object? previous, Object? next) {},
        fireImmediately: true);
  }

  test('changing the query cancels the search already in flight', () async {
    listen();
    container.read(searchQueryProvider.notifier).update('sil');
    await Future<void>.delayed(Duration.zero);
    expect(first.tokens, hasLength(1));
    expect(first.tokens.single.isCancelled, isFalse);

    container.read(searchQueryProvider.notifier).update('silent');
    await Future<void>.delayed(Duration.zero);

    expect(first.tokens.first.isCancelled, isTrue,
        reason: 'The superseded search must stop, not finish unheard.');
    expect(first.tokens, hasLength(2));
    expect(first.tokens.last.isCancelled, isFalse);
  });

  test('clearing the query cancels the search and asks for nothing more',
      () async {
    listen();
    container.read(searchQueryProvider.notifier).update('silent');
    await Future<void>.delayed(Duration.zero);

    container.read(searchQueryProvider.notifier).clear();
    await Future<void>.delayed(Duration.zero);

    expect(first.tokens.single.isCancelled, isTrue);
    expect(first.queries, hasLength(1),
        reason: 'An empty query is not a search. Sending one asks a source '
            'for its entire catalogue on the way back from a typo.');
  });

  test('changing the source cancels the old source, not the new one',
      () async {
    listen();
    container.read(searchQueryProvider.notifier).update('silent');
    await Future<void>.delayed(Duration.zero);
    expect(first.tokens, hasLength(1));

    container.read(searchSourceProvider.notifier).select(second.id);
    await Future<void>.delayed(Duration.zero);

    expect(first.tokens.single.isCancelled, isTrue);
    expect(second.tokens, hasLength(1));
    expect(second.tokens.single.isCancelled, isFalse);
    expect(second.queries, <String>['silent']);
  });

  test('changing a filter cancels the search it invalidates', () async {
    listen();
    container.read(searchQueryProvider.notifier).update('silent');
    await Future<void>.delayed(Duration.zero);

    container.read(searchFiltersProvider.notifier).set('status', 'Ongoing');
    await Future<void>.delayed(Duration.zero);

    expect(first.tokens.first.isCancelled, isTrue);
    expect(first.tokens, hasLength(2));
  });
}
