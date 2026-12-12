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
import 'package:manga_reader/data/persistence/reading_progress_dao.dart';
import 'package:manga_reader/design/motion/motion.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/domain/messages/source_messages.dart';
import 'package:manga_reader/design/focus/pressable.dart';
import 'package:manga_reader/domain/model/chapter.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/source_failure.dart';
import 'package:manga_reader/domain/model/reading.dart';
import 'package:manga_reader/domain/model/source_result.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/ui/ambient/ambient_scope.dart';
import 'package:manga_reader/ui/ambient/aurora_backdrop.dart';
import 'package:manga_reader/ui/ambient/providers.dart';
import 'package:manga_reader/ui/browse/providers.dart';
import 'package:manga_reader/ui/detail/chapter_label.dart';
import 'package:manga_reader/ui/detail/chapter_list.dart';
import 'package:manga_reader/ui/detail/providers.dart';
import 'package:manga_reader/ui/image/cover_image.dart';
import 'package:manga_reader/ui/reader/providers.dart';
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
        // The light behind the screen: under the scroll view, so it
        // stays put while the content moves over it.
        body: AmbientAurora(
          child: SafeArea(
            child: CustomScrollView(
              slivers: <Widget>[
                SliverToBoxAdapter(child: _header(context, ref, detail)),
                SliverToBoxAdapter(child: _continue(context, ref, chapters)),
                SliverToBoxAdapter(child: SizedBox(height: t.spacing.base)),
                _chapters(context, ref, chapters),
                SliverToBoxAdapter(child: SizedBox(height: t.spacing.loose)),
              ],
            ),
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
              : ChapterList(
                  chapters: value,
                  finished: ref
                      .watch(finishedChaptersProvider(titleId))
                      .when(
                        data: (Set<ChapterId> ids) => ids,
                        // Unknown reads as unread rather than as read: a
                        // chapter wrongly dimmed for a moment is worse
                        // than one that brightens late.
                        loading: () => const <ChapterId>{},
                        error: (Object e, StackTrace s) => const <ChapterId>{},
                      ),
                  onOpen: onOpenChapter,
                  onSetRead: (Chapter chapter, {required bool read}) async {
                    final ReadingProgressDao progress = ref.read(
                      readingProgressProvider,
                    );
                    await (read
                        ? progress.markFinished(chapter.id)
                        : progress.markUnfinished(chapter.id));
                    ref.invalidate(finishedChaptersProvider(titleId));
                  },
                ),
      },
    );
  }

  /// Where this title continues from.
  ///
  /// Drawn from the resume query rather than from a stored pointer, and
  /// shown only when the chapter it names is still in the list — a
  /// source can withdraw a chapter, and offering to continue into
  /// nothing is worse than offering nothing.
  Widget _continue(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<SourceResult<List<Chapter>>?> chapters,
  ) {
    final Tokens t = context.tokens;
    final ReadingPosition? position = ref
        .watch(resumeProvider(titleId))
        .when(
          data: (ReadingPosition? value) => value,
          loading: () => null,
          error: (Object e, StackTrace s) => null,
        );
    if (position == null || onOpenChapter == null) {
      return const SizedBox.shrink();
    }

    final List<Chapter> known = chapters.when(
      data: (SourceResult<List<Chapter>>? result) => switch (result) {
        Ok<List<Chapter>>(:final List<Chapter> value) => value,
        _ => const <Chapter>[],
      },
      loading: () => const <Chapter>[],
      error: (Object e, StackTrace s) => const <Chapter>[],
    );
    final int index = known.indexWhere((Chapter c) => c.id == position.chapter);
    if (index < 0) {
      return const SizedBox.shrink();
    }
    final Chapter chapter = known[index];
    final String name = chapterLabel(chapter);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: t.spacing.gutter),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Pressable(
          onPressed: () => onOpenChapter!(chapter),
          semanticLabel: 'Continue reading $name',
          radius: t.radius.pill,
          // The title's primary action, on the brand gradient — one of the
          // three places the direction reserves it for (FR-024).
          builder: (BuildContext context, bool highlighted) => DecoratedBox(
            decoration: BoxDecoration(
              gradient: t.brand.linearGradient,
              borderRadius: BorderRadius.circular(t.radius.pill),
              boxShadow:
                  highlighted ? t.elevation.lifted() : t.elevation.raised(),
            ),
            child: ConstrainedBox(
              constraints:
                  BoxConstraints(minHeight: t.density.minimumTarget),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: t.spacing.roomy,
                  vertical: t.spacing.snug,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        'Continue  ·  $name',
                        style: t.type.titleSmall
                            .copyWith(color: t.brand.onGradient),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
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
