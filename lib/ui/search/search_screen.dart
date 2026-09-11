/// Searching one source.
///
/// Three things this screen is careful about, all of them requirements
/// rather than taste:
///
///   - results are drawn with the same [CoverTile] the shelves use, so a
///     result is recognisably the same kind of object as a browse tile and
///     nobody learns a second layout (FR-006b);
///   - a query that matched nothing says so from feature 001's catalogue
///     and is never dressed up as a failure (FR-006d);
///   - the source being searched is always named on screen (FR-006a).
library;

import 'package:flutter/material.dart' hide Title;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:manga_reader/data/source/registry/source_registry.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/domain/messages/source_messages.dart';
import 'package:manga_reader/domain/model/paged_result.dart';
import 'package:manga_reader/domain/model/search_filter.dart';
import 'package:manga_reader/domain/model/source_failure.dart';
import 'package:manga_reader/domain/model/source_result.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/ui/browse/cover_tile.dart';
import 'package:manga_reader/ui/browse/providers.dart';
import 'package:manga_reader/ui/search/filters.dart';
import 'package:manga_reader/ui/search/providers.dart';
import 'package:manga_reader/ui/shell/routes.dart';
import 'package:manga_reader/ui/states/state_renderers.dart';

class SearchScreen extends ConsumerWidget {
  const SearchScreen({this.onOpenTitle, this.imageOverride, super.key});

  final void Function(Title title, String placement)? onOpenTitle;

  /// Test seam, as on every other surface that draws covers.
  final ImageProvider<Object>? imageOverride;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Tokens t = context.tokens;
    final RegisteredSource? active = ref.watch(searchSourceResolvedProvider);
    final List<FilterDefinition> declared = ref.watch(declaredFiltersProvider);

    return Scaffold(
      backgroundColor: t.colour.ground,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const _QueryField(),
            _SourcePicker(active: active),
            if (declared.isNotEmpty) ...<Widget>[
              SizedBox(height: t.spacing.snug),
              FilterBar(
                definitions: declared,
                values: ref.watch(searchFiltersProvider),
                onChanged: (String key, Object? value) =>
                    ref.read(searchFiltersProvider.notifier).set(key, value),
              ),
            ],
            SizedBox(height: t.spacing.snug),
            Expanded(
              child: _Results(
                imageOverride: imageOverride,
                onOpenTitle: onOpenTitle,
                sourceName: active?.id.value,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QueryField extends ConsumerStatefulWidget {
  const _QueryField();

  @override
  ConsumerState<_QueryField> createState() => _QueryFieldState();
}

class _QueryFieldState extends ConsumerState<_QueryField> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    // Watched so the clear affordance appears and disappears with the
    // query; without this the field would keep a stale suffix.
    final bool hasQuery = ref.watch(searchQueryProvider).isNotEmpty;
    return Padding(
      padding: EdgeInsets.all(t.spacing.gutter),
      child: TextField(
        controller: _controller,
        autofocus: true,
        textInputAction: TextInputAction.search,
        style: t.type.body.copyWith(color: t.colour.onSurface),
        // Each keystroke supersedes the last, and the search it supersedes
        // is cancelled rather than left running (FR-006e).
        onChanged: (String value) =>
            ref.read(searchQueryProvider.notifier).update(value),
        decoration: InputDecoration(
          hintText: 'Search',
          hintStyle: t.type.body.copyWith(color: t.colour.onSurfaceMuted),
          prefixIcon: Icon(Icons.search, color: t.colour.onSurfaceMuted),
          suffixIcon: !hasQuery
              ? null
              : IconButton(
                  icon: Icon(Icons.close, color: t.colour.onSurfaceMuted),
                  tooltip: 'Clear search',
                  onPressed: () {
                    _controller.clear();
                    ref.read(searchQueryProvider.notifier).clear();
                  },
                ),
          filled: true,
          fillColor: t.colour.surface,
          contentPadding: EdgeInsets.symmetric(
            horizontal: t.spacing.base,
            vertical: t.spacing.snug,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(t.radius.pill),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}

/// Which source this will search, always visible, changeable in place
/// (FR-006a). With one source installed it is a label; the control and
/// the label are the same thing, so nothing appears or disappears when a
/// second source arrives.
class _SourcePicker extends ConsumerWidget {
  const _SourcePicker({required this.active});

  final RegisteredSource? active;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Tokens t = context.tokens;
    final List<RegisteredSource> sources =
        ref.watch(searchableSourcesProvider);

    return SizedBox(
      height: t.density.minimumTarget,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: t.spacing.gutter),
        itemCount: sources.length,
        separatorBuilder: (BuildContext context, int index) =>
            SizedBox(width: t.spacing.snug),
        itemBuilder: (BuildContext context, int index) {
          final RegisteredSource source = sources[index];
          return FilterChoice(
            label: source.id.value,
            selected: source.id == active?.id,
            // Changing source cancels whatever the previous one was
            // already doing, through the provider's disposal.
            onPressed: () =>
                ref.read(searchSourceProvider.notifier).select(source.id),
          );
        },
      ),
    );
  }
}

class _Results extends ConsumerWidget {
  const _Results({
    required this.sourceName,
    this.onOpenTitle,
    this.imageOverride,
  });

  final String? sourceName;
  final void Function(Title title, String placement)? onOpenTitle;
  final ImageProvider<Object>? imageOverride;

  /// One placement for the whole result set: a title appears at most once
  /// in it, so the tag is unique without any further scoping.
  static const String placement = 'search';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Tokens t = context.tokens;
    final AsyncValue<SourceResult<PagedResult<Title>>?> results =
        ref.watch(searchResultsProvider);
    final bool filtered = ref.watch(searchFiltersProvider).isNotEmpty;

    return results.when(
      loading: () => _grid(
        context,
        count: _placeholderCount,
        builder: (BuildContext context, int index) => ContentPlaceholder(
          width: t.density.tileWidth,
          height: t.density.tileHeight,
        ),
      ),
      error: (Object e, StackTrace s) => StateMessageView(
        message: SourceMessages.forFailure(
          const UnusableResponse(detail: 'provider failure'),
        ),
      ),
      data: (SourceResult<PagedResult<Title>>? result) {
        if (result == null) {
          // Nothing typed yet. Not empty, not failed: a third state, and
          // it says nothing about the source.
          return const SizedBox.shrink();
        }
        return switch (result) {
          Failed<PagedResult<Title>>(:final SourceFailure failure) =>
            StateMessageView(
              message: SourceMessages.forFailure(failure),
              sourceName: sourceName,
              onAction: (RecoveryAction action) => switch (action) {
                RecoveryAction.clearSearch =>
                  ref.read(searchQueryProvider.notifier).clear(),
                RecoveryAction.adjustFilters =>
                  ref.read(searchFiltersProvider.notifier).clear(),
                _ => ref.invalidate(searchResultsProvider),
              },
            ),
          Ok<PagedResult<Title>>(:final PagedResult<Title> value) =>
            value.items.isEmpty
                ? StateMessageView(
                    // The two empties are different situations and the
                    // catalogue has both: one offers a different query,
                    // the other offers loosening the filters.
                    message: SourceMessages.forEmpty(filtered
                        ? EmptySituation.noResultsForFilters
                        : EmptySituation.noResultsForQuery),
                    sourceName: sourceName,
                    onAction: (RecoveryAction action) => switch (action) {
                      RecoveryAction.adjustFilters =>
                        ref.read(searchFiltersProvider.notifier).clear(),
                      _ => ref.read(searchQueryProvider.notifier).clear(),
                    },
                  )
                : _grid(
                    context,
                    count: value.items.length,
                    builder: (BuildContext context, int index) =>
                        ContentArrival(
                      position: index,
                      child: CoverTile(
                        client: ref.watch(appComponentsProvider).httpClient,
                        title: value.items[index],
                        heroTag: coverHeroTag(
                          placement,
                          value.items[index].id.source.value,
                          value.items[index].id.value,
                        ),
                        onOpen: onOpenTitle == null
                            ? null
                            : () => onOpenTitle!(value.items[index], placement),
                        imageOverride: imageOverride,
                      ),
                    ),
                  ),
        };
      },
    );
  }

  /// The shelves' tile, laid out in a grid because a result set has no
  /// curation to express — but the same tile, at the same size, so the
  /// vocabulary is one (FR-006b).
  Widget _grid(
    BuildContext context, {
    required int count,
    required Widget Function(BuildContext, int) builder,
  }) {
    final Tokens t = context.tokens;
    return GridView.builder(
      padding: EdgeInsets.symmetric(horizontal: t.spacing.gutter),
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: t.density.tileWidth + t.spacing.roomy,
        mainAxisExtent: CoverTile.heightFor(context),
        crossAxisSpacing: t.spacing.base,
        mainAxisSpacing: t.spacing.base,
      ),
      itemCount: count,
      itemBuilder: builder,
    );
  }

  static const int _placeholderCount = 9;
}
