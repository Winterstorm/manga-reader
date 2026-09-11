/// Search state: what is being searched, where, and with which filters.
///
/// The cancellation in here is FR-006e, and it is the reason this is three
/// small providers rather than one screen holding a `Future`. Riverpod
/// disposes a computation before recomputing it, so changing the query,
/// the source or a filter runs [CancellationToken.cancel] on the search
/// already in flight — which reaches feature 001's contract and aborts the
/// request, rather than letting it finish and throwing the answer away.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:manga_reader/data/source/registry/content_visibility.dart';
import 'package:manga_reader/data/source/registry/source_registry.dart';
import 'package:manga_reader/domain/model/cancellation.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/paged_result.dart';
import 'package:manga_reader/domain/model/search_filter.dart';
import 'package:manga_reader/domain/model/source_result.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/domain/repository/source_repository.dart';
import 'package:manga_reader/ui/browse/providers.dart';

class SearchQuery extends Notifier<String> {
  @override
  String build() => '';

  void update(String value) => state = value;

  void clear() => state = '';
}

final NotifierProvider<SearchQuery, String> searchQueryProvider =
    NotifierProvider<SearchQuery, String>(SearchQuery.new);

/// Null means "whichever source the registry considers default", so a
/// fresh search screen does not have to wait for anything to be chosen.
class SearchSource extends Notifier<SourceId?> {
  @override
  SourceId? build() => null;

  void select(SourceId id) => state = id;
}

final NotifierProvider<SearchSource, SourceId?> searchSourceProvider =
    NotifierProvider<SearchSource, SourceId?>(SearchSource.new);

class SearchFilters extends Notifier<List<FilterValue>> {
  @override
  List<FilterValue> build() => const <FilterValue>[];

  /// Setting a filter to null removes it, so "no choice" and "the empty
  /// choice" stay distinguishable.
  void set(String key, Object? value) {
    final List<FilterValue> next = state
        .where((FilterValue f) => f.key != key)
        .toList(growable: true);
    if (value != null) {
      next.add(FilterValue(key: key, value: value));
    }
    state = List<FilterValue>.unmodifiable(next);
  }

  void clear() => state = const <FilterValue>[];
}

final NotifierProvider<SearchFilters, List<FilterValue>>
    searchFiltersProvider =
    NotifierProvider<SearchFilters, List<FilterValue>>(SearchFilters.new);

/// Adult sources stay hidden until the setting feature 001 already stores
/// says otherwise, and while the answer is in flight they stay hidden —
/// a default that reveals and then corrects itself is the wrong way round.
final FutureProvider<bool> adultSourcesVisibleProvider =
    FutureProvider<bool>((Ref ref) =>
        ContentVisibility(ref.watch(appComponentsProvider).database)
            .showAdultSources());

/// The sources the picker may offer (FR-006a).
final Provider<List<RegisteredSource>> searchableSourcesProvider =
    Provider<List<RegisteredSource>>((Ref ref) {
  final SourceRegistry registry = ref.watch(appComponentsProvider).registry;
  final bool showAdult = ref.watch(adultSourcesVisibleProvider).when(
        data: (bool value) => value,
        loading: () => false,
        error: (Object error, StackTrace stack) => false,
      );
  return registry.usable(showAdult: showAdult);
});

/// The source a search will actually run against. Resolved rather than
/// stored, so a source being disabled cannot leave the screen pointing at
/// something that is no longer there — and null when there is nothing
/// to point at.
final Provider<RegisteredSource?> searchSourceResolvedProvider =
    Provider<RegisteredSource?>((Ref ref) {
  final SourceRegistry registry = ref.watch(appComponentsProvider).registry;
  final SourceId? chosen = ref.watch(searchSourceProvider);
  return (chosen == null ? null : registry.byId(chosen)) ??
      registry.defaultSource;
});

/// The filters the active source declares, and only those (FR-006c).
final Provider<List<FilterDefinition>> declaredFiltersProvider =
    Provider<List<FilterDefinition>>((Ref ref) =>
        ref.watch(searchSourceResolvedProvider)?.repository.supportedFilters ??
        const <FilterDefinition>[]);

/// Null means no query has been entered. That is a third state, distinct
/// from "found nothing" and from "failed", and collapsing it into either
/// would make an untouched screen accuse the source of something.
final FutureProvider<SourceResult<PagedResult<Title>>?> searchResultsProvider =
    FutureProvider<SourceResult<PagedResult<Title>>?>((Ref ref) async {
  final String query = ref.watch(searchQueryProvider).trim();
  if (query.isEmpty) {
    return null;
  }
  final SourceRepository? repository =
      ref.watch(searchSourceResolvedProvider)?.repository;
  if (repository == null) {
    return null;
  }
  final List<FilterValue> filters = ref.watch(searchFiltersProvider);

  // Registered before the call, so a dependency changing during the await
  // aborts the request instead of racing it.
  final CancellationToken cancel = CancellationToken();
  ref.onDispose(cancel.cancel);

  return repository.search(query: query, filters: filters, cancel: cancel);
});
