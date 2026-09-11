/// One title: what it is, and what there is to read.
///
/// Ambient-tinted from its own cover, which is where the chosen direction
/// is most visible — and where its gate matters most, because a cover that
/// cannot produce a legible tint must leave this screen plain rather than
/// pretty and unreadable (FR-003c).
library;

import 'package:flutter/material.dart' hide Title;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:manga_reader/data/http/host_http_client.dart';
import 'package:manga_reader/design/motion/motion.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/domain/messages/source_messages.dart';
import 'package:manga_reader/domain/model/chapter.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/source_failure.dart';
import 'package:manga_reader/domain/model/source_result.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/ui/ambient/ambient_scope.dart';
import 'package:manga_reader/ui/ambient/providers.dart';
import 'package:manga_reader/ui/browse/providers.dart';
import 'package:manga_reader/ui/detail/chapter_list.dart';
import 'package:manga_reader/ui/detail/providers.dart';
import 'package:manga_reader/ui/image/cover_image.dart';
import 'package:manga_reader/ui/states/failure_region.dart';
import 'package:manga_reader/ui/states/state_renderers.dart';

class DetailScreen extends ConsumerWidget {
  const DetailScreen({
    required this.titleId,
    this.heroTag,
    this.onOpenChapter,
    this.imageOverride,
    super.key,
  });

  final TitleId titleId;

  /// The cover this screen was opened from, so it can fly rather than
  /// appear. Null on a deep link, which has no origin to fly from.
  final String? heroTag;
  final void Function(Chapter chapter)? onOpenChapter;

  /// Test seam, as everywhere else covers are drawn.
  final ImageProvider<Object>? imageOverride;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Tokens t = context.tokens;
    final AsyncValue<SourceResult<Title>?> detail = ref.watch(
      titleDetailProvider(titleId),
    );
    final AsyncValue<SourceResult<List<Chapter>>?> chapters = ref.watch(
      chaptersProvider(titleId),
    );

    return AmbientScope(
      child: Scaffold(
        backgroundColor: t.colour.ground,
        body: SafeArea(
          child: CustomScrollView(
            slivers: <Widget>[
              SliverToBoxAdapter(child: _header(context, ref, detail)),
              SliverToBoxAdapter(child: SizedBox(height: t.spacing.base)),
              _chapters(context, ref, chapters),
              SliverToBoxAdapter(child: SizedBox(height: t.spacing.loose)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<SourceResult<Title>?> value,
  ) {
    final Tokens t = context.tokens;
    return value.when(
      loading: () => Padding(
        padding: EdgeInsets.all(t.spacing.gutter),
        child: ContentPlaceholder(
          width: t.density.tileWidth,
          height: t.density.tileHeight,
        ),
      ),
      error: (Object e, StackTrace s) => StateMessageView(
        message: SourceMessages.forFailure(
          const UnusableResponse(detail: 'provider failure'),
        ),
      ),
      data: (SourceResult<Title>? result) => switch (result) {
        // A deep link that outlived the source it pointed at.
        null => EmptyRegion(
            situation: EmptySituation.noSourcesAvailable,
            sourceName: titleId.source.value,
          ),
        Failed<Title>(:final SourceFailure failure) => StateMessageView(
          message: SourceMessages.forFailure(failure),
          sourceName: titleId.source.value,
          onAction: (_) => ref.invalidate(titleDetailProvider(titleId)),
        ),
        Ok<Title>(:final Title value) => _lit(
          ref,
          value,
          _TitleHeader(
            title: value,
            heroTag: heroTag,
            client: ref.watch(appComponentsProvider).httpClient,
            imageOverride: imageOverride,
          ),
        ),
      },
    );
  }

  Widget _chapters(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<SourceResult<List<Chapter>>?> value,
  ) {
    final Tokens t = context.tokens;
    return value.when(
      loading: () => SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: t.spacing.gutter),
          child: Column(
            children: <Widget>[
              for (int i = 0; i < _placeholderRows; i++) ...<Widget>[
                ContentPlaceholder(
                  width: double.infinity,
                  height: t.density.minimumTarget,
                  rounded: false,
                ),
                SizedBox(height: t.spacing.snug),
              ],
            ],
          ),
        ),
      ),
      error: (Object e, StackTrace s) => SliverToBoxAdapter(
        child: StateMessageView(
          message: SourceMessages.forFailure(
            const UnusableResponse(detail: 'provider failure'),
          ),
        ),
      ),
      data: (SourceResult<List<Chapter>>? result) => switch (result) {
        null => const SliverToBoxAdapter(child: SizedBox.shrink()),
        Failed<List<Chapter>>(:final SourceFailure failure) =>
          SliverToBoxAdapter(
            child: StateMessageView(
              message: SourceMessages.forFailure(failure),
              sourceName: titleId.source.value,
              onAction: (_) => ref.invalidate(chaptersProvider(titleId)),
            ),
          ),
        Ok<List<Chapter>>(:final List<Chapter> value) =>
          value.isEmpty
              ? SliverToBoxAdapter(
                  child: StateMessageView(
                    message: SourceMessages.forEmpty(
                      EmptySituation.noResultsForQuery,
                    ),
                    sourceName: titleId.source.value,
                  ),
                )
              : ChapterList(chapters: value, onOpen: onOpenChapter),
      },
    );
  }

  /// This screen has exactly one thing worth taking light from, and it
  /// is the reason ambient theming is most visible here — and the reason
  /// the gate matters most here too, because a cover that cannot produce
  /// a legible tint must leave this screen plain rather than pretty and
  /// unreadable.
  Widget _lit(WidgetRef ref, Title title, Widget child) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(ambientSourceProvider.notifier)
          .highlight(title, highlighted: true);
    });
    return child;
  }

  static const int _placeholderRows = 6;
}

class _TitleHeader extends StatelessWidget {
  const _TitleHeader({
    required this.title,
    required this.client,
    this.heroTag,
    this.imageOverride,
  });

  final Title title;
  final HostHttpClient client;
  final String? heroTag;
  final ImageProvider<Object>? imageOverride;

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    return Padding(
      padding: EdgeInsets.all(t.spacing.gutter),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SharedElement(
                tag: heroTag,
                child: CoverImage(
                  client: client,
                  source: title.id.source,
                  url: title.coverRef,
                  title: title.name,
                  width: t.density.tileWidth,
                  height: t.density.tileHeight,
                  imageOverride: imageOverride,
                ),
              ),
              SizedBox(width: t.spacing.base),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      title.name,
                      style: t.type.titleLarge.copyWith(
                        color: t.colour.onGround,
                      ),
                    ),
                    if (title.authors.isNotEmpty) ...<Widget>[
                      SizedBox(height: t.spacing.tight),
                      Text(
                        title.authors.join(', '),
                        style: t.type.label.copyWith(
                          color: t.colour.onSurfaceMuted,
                        ),
                      ),
                    ],
                    SizedBox(height: t.spacing.snug),
                    Text(
                      _statusLabel(title),
                      style: t.type.label.copyWith(
                        color: t.colour.onSurfaceMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (title.description != null) ...<Widget>[
            SizedBox(height: t.spacing.base),
            Text(
              title.description!,
              style: t.type.body.copyWith(color: t.colour.onSurfaceMuted),
            ),
          ],
        ],
      ),
    );
  }

  static String _statusLabel(Title title) => switch (title.status) {
    PublicationStatus.ongoing => 'Ongoing',
    PublicationStatus.completed => 'Completed',
    PublicationStatus.hiatus => 'On hiatus',
    PublicationStatus.cancelled => 'Cancelled',
    PublicationStatus.unknown => 'Status unknown',
  };
}
