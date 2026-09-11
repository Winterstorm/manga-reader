/// The home surface: a hero and shelves.
///
/// Every state it can be in is rendered from feature 001's catalogue
/// rather than from words invented here (FR-022). A failure replaces the
/// region that failed and nothing else, so a broken shelf never takes the
/// screen with it (FR-023).
library;

import 'package:flutter/material.dart' hide Title;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:manga_reader/design/focus/pressable.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/domain/messages/source_messages.dart';
import 'package:manga_reader/domain/model/paged_result.dart';
import 'package:manga_reader/domain/model/source_failure.dart';
import 'package:manga_reader/domain/model/source_result.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/ui/ambient/ambient_scope.dart';
import 'package:manga_reader/ui/ambient/providers.dart';
import 'package:manga_reader/ui/browse/cover_tile.dart';
import 'package:manga_reader/ui/browse/hero_panel.dart';
import 'package:manga_reader/ui/browse/providers.dart';
import 'package:manga_reader/ui/browse/shelf.dart';
import 'package:manga_reader/ui/shell/routes.dart';
import 'package:manga_reader/ui/states/failure_region.dart';
import 'package:manga_reader/ui/states/state_renderers.dart';

class BrowseScreen extends ConsumerWidget {
  const BrowseScreen({
    this.onOpenTitle,
    this.onOpenSearch,
    this.onOpenSettings,
    this.imageOverride,
    super.key,
  });

  /// The placement is carried out with the title so the route can name
  /// where the cover flew from.
  final void Function(Title title, String placement)? onOpenTitle;
  final VoidCallback? onOpenSearch;

  /// Where the "no sources" state sends the reader. The catalogue
  /// offers that action, and an action with nowhere to go is worse
  /// than none.
  final VoidCallback? onOpenSettings;

  /// Test seam, handed down to every tile. See CoverImage.imageOverride.
  final ImageProvider<Object>? imageOverride;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Tokens t = context.tokens;
    final AsyncValue<SourceResult<PagedResult<Title>>?> popular = ref.watch(
      popularProvider,
    );
    final AsyncValue<SourceResult<PagedResult<Title>>?> latest = ref.watch(
      latestProvider,
    );

    return AmbientScope(
      child: Scaffold(
        backgroundColor: t.colour.ground,
        body: SafeArea(
          child: CustomScrollView(
            slivers: <Widget>[
              SliverToBoxAdapter(child: _SearchBar(onTap: onOpenSearch)),
              SliverToBoxAdapter(child: _heroFor(context, ref, popular)),
              SliverToBoxAdapter(child: SizedBox(height: t.spacing.roomy)),
              SliverToBoxAdapter(
                child: _shelf(
                  context,
                  ref,
                  'Popular this week',
                  popular,
                  placement: _popularPlacement,
                ),
              ),
              SliverToBoxAdapter(child: SizedBox(height: t.spacing.roomy)),
              SliverToBoxAdapter(
                child: _shelf(
                  context,
                  ref,
                  'Recently updated',
                  latest,
                  placement: _latestPlacement,
                ),
              ),
              SliverToBoxAdapter(child: SizedBox(height: t.spacing.loose)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _heroFor(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<SourceResult<PagedResult<Title>>?> value,
  ) {
    final Tokens t = context.tokens;
    return value.when(
      loading: () => Padding(
        padding: EdgeInsets.all(t.spacing.gutter),
        child: ContentPlaceholder(
          width: t.density.tileWidth * _heroCoverFactor,
          height: t.density.tileHeight * _heroCoverFactor,
        ),
      ),
      // An error escaping the provider is a defect rather than a source
      // problem, so it is shown as the generic unusable-response message
      // instead of inventing a new one.
      error: (Object e, StackTrace s) => StateMessageView(
        message: SourceMessages.forFailure(
          const UnusableResponse(detail: 'provider failure'),
        ),
      ),
      data: (SourceResult<PagedResult<Title>>? result) => switch (result) {
        // Nothing was asked, because there is nothing to ask.
        null => EmptyRegion(
            situation: EmptySituation.noSourcesAvailable,
            onAction: onOpenSettings == null
                ? null
                : (RecoveryAction action) => onOpenSettings!(),
          ),
        Failed<PagedResult<Title>>(:final SourceFailure failure) =>
          FailureRegion(
            failure: failure,
            sourceName: _sourceName(ref),
            onAction: (RecoveryAction action) =>
                ref.invalidate(popularProvider),
          ),
        Ok<PagedResult<Title>>(:final PagedResult<Title> value) =>
          value.items.isEmpty
              ? const SizedBox.shrink()
              : _featuring(
                  ref,
                  value.items.first,
                  HeroPanel(
                    client: ref.watch(appComponentsProvider).httpClient,
                    title: value.items.first,
                    heroTag: coverHeroTag(
                      _heroPlacement,
                      value.items.first.id.source.value,
                      value.items.first.id.value,
                    ),
                    imageOverride: imageOverride,
                    onOpen: onOpenTitle == null
                        ? null
                        : () => onOpenTitle!(value.items.first, _heroPlacement),
                  ),
                ),
      },
    );
  }

  /// A region that stands in for a shelf keeps the shelf's heading, so
  /// the reader can tell *which* shelf failed. A bare message in a
  /// column of shelves belongs to no shelf in particular.
  Widget _heading(BuildContext context, String heading, Widget child) {
    final Tokens t = context.tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: EdgeInsets.symmetric(horizontal: t.spacing.gutter),
          child: Text(
            heading,
            style: t.type.titleLarge.copyWith(color: t.colour.onGround),
          ),
        ),
        SizedBox(height: t.spacing.snug),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: t.spacing.gutter),
          child: child,
        ),
      ],
    );
  }

  /// The featured title lights the room until the reader points at
  /// something else. Set after the frame, because setting provider state
  /// during a build is how a rebuild loop starts.
  Widget _featuring(WidgetRef ref, Title title, Widget child) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(ambientSourceProvider.notifier).feature(title);
    });
    return child;
  }

  Widget _shelf(
    BuildContext context,
    WidgetRef ref,
    String heading,
    AsyncValue<SourceResult<PagedResult<Title>>?> value, {
    required String placement,
  }) {
    final client = ref.watch(appComponentsProvider).httpClient;
    return value.when(
      loading: () => Shelf(
        heading: heading,
        client: client,
        placement: placement,
        titles: const <Title>[],
        isLoading: true,
        imageOverride: imageOverride,
      ),
      error: (Object e, StackTrace s) => StateMessageView(
        message: SourceMessages.forFailure(
          const UnusableResponse(detail: 'provider failure'),
        ),
      ),
      data: (SourceResult<PagedResult<Title>>? result) => switch (result) {
        // With no source there is nothing to head a shelf with, and the
        // hero above has already said so once. Saying it per shelf
        // would be three copies of one problem.
        null => const SizedBox.shrink(),
        // In place, at the row's own height: the shelf below keeps what
        // it already had and does not jump (FR-023, FR-013).
        Failed<PagedResult<Title>>(:final SourceFailure failure) => _heading(
            context,
            heading,
            FailureRegion(
              failure: failure,
              sourceName: _sourceName(ref),
              height: CoverTile.heightFor(context),
              onAction: (RecoveryAction action) => ref.invalidate(
                placement == _popularPlacement
                    ? popularProvider
                    : latestProvider,
              ),
            ),
          ),
        Ok<PagedResult<Title>>(:final PagedResult<Title> value) =>
          value.items.isEmpty
              ? _heading(
                  context,
                  heading,
                  EmptyRegion(
                    situation: EmptySituation.noResultsForQuery,
                    sourceName: _sourceName(ref),
                    height: CoverTile.heightFor(context),
                  ),
                )
              : Shelf(
                  heading: heading,
                  client: client,
                  placement: placement,
                  titles: value.items,
                  onOpen: onOpenTitle == null
                      ? null
                      : (Title title) => onOpenTitle!(title, placement),
                  // What the reader points at is what lights the room.
                  onHighlight: (Title title, bool highlighted) => ref
                      .read(ambientSourceProvider.notifier)
                      .highlight(title, highlighted: highlighted),
                  imageOverride: imageOverride,
                ),
      },
    );
  }

  String? _sourceName(WidgetRef ref) =>
      ref.watch(appComponentsProvider).registry.defaultSource?.id.value;

  static const double _heroCoverFactor = 1.4;

  /// Placement names. They end up in a URL, so they are short, stable and
  /// readable: a deep link is something a person may look at.
  static const String _heroPlacement = 'hero';
  static const String _popularPlacement = 'popular';
  static const String _latestPlacement = 'latest';
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    return Padding(
      padding: EdgeInsets.all(t.spacing.gutter),
      child: Pressable(
        onPressed: onTap,
        semanticLabel: 'Search',
        builder: (BuildContext context, bool highlighted) => DecoratedBox(
          decoration: BoxDecoration(
            color: highlighted ? t.colour.surfaceRaised : t.colour.surface,
            borderRadius: BorderRadius.circular(t.radius.pill),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: t.spacing.base,
              vertical: t.spacing.snug,
            ),
            child: Row(
              children: <Widget>[
                // Decorative: the control is already named "Search", and
                // an icon repeating the name makes a screen reader say
                // it twice.
                ExcludeSemantics(
                  child: Icon(Icons.search, color: t.colour.onSurfaceMuted),
                ),
                SizedBox(width: t.spacing.snug),
                Text(
                  'Search',
                  style: t.type.body.copyWith(color: t.colour.onSurfaceMuted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
