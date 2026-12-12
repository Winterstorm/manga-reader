/// The home surface: a block of highlights, then shelves.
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
import 'package:manga_reader/ui/ambient/aurora_backdrop.dart';
import 'package:manga_reader/ui/ambient/providers.dart';
import 'package:manga_reader/ui/browse/cover_tile.dart';
import 'package:manga_reader/data/http/host_http_client.dart';
import 'package:manga_reader/ui/browse/highlight_cell.dart';
import 'package:manga_reader/ui/browse/highlights.dart';
import 'package:manga_reader/ui/browse/highlights_block.dart';
import 'package:manga_reader/ui/browse/providers.dart';
import 'package:manga_reader/ui/browse/shelf.dart';
import 'package:manga_reader/ui/shell/routes.dart';
import 'package:manga_reader/ui/shell/product.dart';
import 'package:manga_reader/ui/states/failure_region.dart';
import 'package:manga_reader/ui/states/state_renderers.dart';

class BrowseScreen extends ConsumerWidget {
  const BrowseScreen({
    this.onOpenTitle,
    this.onOpenSearch,
    this.onContinueReading,
    this.onOpenSettings,
    this.imageOverride,
    super.key,
  });

  /// The placement is carried out with the title so the route can name
  /// where the cover flew from.
  final void Function(Title title, String placement)? onOpenTitle;
  final VoidCallback? onOpenSearch;

  /// Opens the reader where reading stopped. Separate from [onOpenTitle]
  /// because it goes to a chapter, not to a title's page.
  final void Function(ContinueReadingCell cell)? onContinueReading;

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
    final Highlights highlights = selectHighlights(
      popular: _itemsOf(popular),
      latest: _itemsOf(latest),
      reading: ref.watch(continueReadingProvider).value,
    );

    return AmbientScope(
      child: Scaffold(
        backgroundColor: t.colour.ground,
        // The light behind the screen: under the scroll view, so it
        // stays put while the content moves over it.
        body: AmbientAurora(
          child: SafeArea(
            child: CustomScrollView(
              slivers: <Widget>[
                SliverToBoxAdapter(
                  child: _Masthead(source: _sourceName(ref)),
                ),
                SliverToBoxAdapter(child: _SearchBar(onTap: onOpenSearch)),
                SliverToBoxAdapter(
                  child: _highlightsFor(context, ref, popular, highlights),
                ),
                SliverToBoxAdapter(child: SizedBox(height: t.spacing.roomy)),
                SliverToBoxAdapter(
                  child: _shelf(
                    context,
                    ref,
                    'Popular this week',
                    popular,
                    shown: highlights.popularShelf,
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
                    shown: highlights.latestShelf,
                    placement: _latestPlacement,
                  ),
                ),
                SliverToBoxAdapter(child: SizedBox(height: t.spacing.loose)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The listing's titles when it arrived whole, and null for every other
  /// state: the block treats "not there" alike, and the regions around it
  /// say *why* it is not there.
  static List<Title>? _itemsOf(
    AsyncValue<SourceResult<PagedResult<Title>>?> value,
  ) => switch (value.value) {
    Ok<PagedResult<Title>>(:final PagedResult<Title> value) => value.items,
    _ => null,
  };

  /// The top of Browse: the highlights block, or what stands in for it.
  ///
  /// Popular this week feeds the featured cell, so its state decides what
  /// stands in when there is no block to draw. A failure is stated in
  /// place of the featured cell, and the cells that could still be filled
  /// are drawn beneath it rather than withheld (spec FR-011).
  Widget _highlightsFor(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<SourceResult<PagedResult<Title>>?> popular,
    Highlights highlights,
  ) {
    final Tokens t = context.tokens;
    final Widget block = HighlightsBlock(
      kinds: highlights.kinds,
      cellBuilder:
          (BuildContext context, HighlightKind kind, CellShape shape) =>
              _cell(context, ref, highlights, kind, shape),
    );
    final HighlightCell? featured = highlights.featured;
    if (featured != null) {
      _featuring(ref, featured.title);
    }

    return popular.when(
      loading: () => Padding(
        padding: EdgeInsets.all(t.spacing.gutter),
        child: ContentPlaceholder(
          width: double.infinity,
          height:
              t.composition.featuredCoverWidth / t.density.tileAspect +
              t.spacing.base * 2,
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
        Failed<PagedResult<Title>>(:final SourceFailure failure) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            FailureRegion(
              failure: failure,
              sourceName: _sourceName(ref),
              onAction: (RecoveryAction action) =>
                  ref.invalidate(popularProvider),
            ),
            if (!highlights.isEmpty) ...<Widget>[
              SizedBox(height: t.spacing.snug),
              block,
            ],
          ],
        ),
        Ok<PagedResult<Title>>() => block,
      },
    );
  }

  Widget _cell(
    BuildContext context,
    WidgetRef ref,
    Highlights highlights,
    HighlightKind kind,
    CellShape shape,
  ) {
    final HostHttpClient client = ref.watch(appComponentsProvider).httpClient;
    if (kind == HighlightKind.continueReading) {
      final ContinueReadingCell reading = highlights.continueReading!;
      return HighlightCellView(
        client: client,
        source: reading.title.source,
        reason: 'Continue reading',
        name: reading.name,
        coverRef: reading.coverRef,
        shape: shape,
        tone: CellTone.gradient,
        detail: reading.isNext ? 'Next: ${reading.label}' : reading.label,
        progress: reading.progress,
        // In words as well as the bar, so progress never rests on a
        // colour or a shape alone.
        progressLabel: reading.pageCount == null || reading.isNext
            ? null
            : 'Page ${reading.page + 1} of ${reading.pageCount}',
        imageOverride: imageOverride,
        onOpen: onContinueReading == null
            ? null
            : () => onContinueReading!(reading),
      );
    }

    final HighlightCell cell = switch (kind) {
      HighlightKind.featured => highlights.featured!,
      HighlightKind.numberOne => highlights.numberOne!,
      _ => highlights.justUpdated!,
    };
    final String placement = switch (kind) {
      HighlightKind.featured => _featuredPlacement,
      HighlightKind.numberOne => _numberOnePlacement,
      _ => _updatedPlacement,
    };
    final Title title = cell.title;
    // Only the cells whose reason is a new chapter name it, and only once
    // it is known: the listings do not carry it (spec FR-003a).
    final bool wantsChapter = cell.reason != HighlightReason.numberOne;
    final ChapterLine? line = wantsChapter
        ? ref.watch(newestChapterProvider(title.id)).value
        : null;

    final String? synopsis = kind == HighlightKind.featured
        ? (title.description ??
            ref.watch(featuredSynopsisProvider(title.id)).value)
        : null;

    return HighlightCellView(
      client: client,
      source: title.id.source,
      reason: _reasonLabel(cell.reason),
      synopsis: synopsis,
      name: title.name,
      coverRef: title.coverRef,
      shape: shape,
      tone: _toneOf(cell.reason),
      detail: line?.describe(),
      heroTag: coverHeroTag(placement, title.id.source.value, title.id.value),
      imageOverride: imageOverride,
      onOpen: onOpenTitle == null ? null : () => onOpenTitle!(title, placement),
    );
  }

  static CellTone _toneOf(HighlightReason reason) => switch (reason) {
    HighlightReason.trendingNewChapter => CellTone.fresh,
    HighlightReason.numberOne => CellTone.ranked,
    HighlightReason.justUpdated => CellTone.updated,
  };

  static String _reasonLabel(HighlightReason reason) => switch (reason) {
    HighlightReason.trendingNewChapter => 'Trending · new chapter',
    HighlightReason.numberOne => '#1 Popular this week',
    HighlightReason.justUpdated => 'Just updated',
  };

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
  /// The featured title sets the ambient tint, after the frame: a
  /// provider cannot be changed while the tree that watches it builds.
  void _featuring(WidgetRef ref, Title title) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(ambientSourceProvider.notifier).feature(title);
    });
  }

  Widget _shelf(
    BuildContext context,
    WidgetRef ref,
    String heading,
    AsyncValue<SourceResult<PagedResult<Title>>?> value, {
    required List<Title> shown,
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
              placement == _popularPlacement ? popularProvider : latestProvider,
            ),
          ),
        ),
        // Everything it had is already in the block above: a heading over
        // nothing would be a shelf that looks broken.
        Ok<PagedResult<Title>>(:final PagedResult<Title> value)
            when value.items.isNotEmpty && shown.isEmpty =>
          const SizedBox.shrink(),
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
                  titles: shown,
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

  /// Placement names. They end up in a URL, so they are short, stable and
  /// readable: a deep link is something a person may look at.
  static const String _featuredPlacement = 'featured';
  static const String _numberOnePlacement = 'number-one';
  static const String _updatedPlacement = 'updated';
  static const String _popularPlacement = 'popular';
  static const String _latestPlacement = 'latest';
}

/// The top of the app's first screen: the product's name as a wordmark,
/// and which source Browse is showing (feature 004, User Story 4). The
/// name is a working title, read from one constant.
class _Masthead extends StatelessWidget {
  const _Masthead({this.source});

  /// The source's identifier, e.g. `com.weebcentral.en`.
  final String? source;

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    final String? chip = source == null ? null : shortSourceName(source!);
    return Padding(
      padding: EdgeInsetsDirectional.only(
        start: t.spacing.gutter,
        end: t.spacing.gutter,
        top: t.spacing.base,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Semantics(
              header: true,
              child: ShaderMask(
                blendMode: BlendMode.srcIn,
                shaderCallback: (Rect bounds) =>
                    t.brand.wordmarkGradient.createShader(bounds),
                child: Text(
                  productName,
                  style: t.type.titleLarge,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
          if (chip != null)
            DecoratedBox(
              decoration: BoxDecoration(
                color: t.colour.surface,
                borderRadius: BorderRadius.circular(t.radius.pill),
                border: Border.all(color: t.colour.outline),
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: t.spacing.snug,
                  vertical: t.spacing.tight,
                ),
                child: Text(
                  chip,
                  semanticsLabel: 'Source: $chip',
                  style: t.type.label.copyWith(color: t.colour.onSurfaceMuted),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A reverse-DNS source id as a reader would say it: `com.weebcentral.en`
/// becomes `weebcentral · EN`. Sources declare no display name yet; this
/// stands in until they do.
String shortSourceName(String id) {
  final List<String> parts = id.split('.');
  if (parts.length < 3) {
    return id;
  }
  return '${parts[parts.length - 2]} · ${parts.last.toUpperCase()}';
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
        radius: t.radius.pill,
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
