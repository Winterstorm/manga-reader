/// One page, and the four things it can be.
///
/// The states are separate because they mean different things to the
/// reader, and collapsing them is how a chapter ends up looking broken
/// when it is merely early. A page that has not been asked for yet is
/// not the same as one that is loading, and one that failed is not the
/// same as one that is blank.
///
/// Every state occupies the same space. A page arriving must not move
/// the page being read (FR-006), which on a slow connection is the
/// difference between reading and chasing.
library;

import 'package:flutter/material.dart';
import 'package:manga_reader/design/focus/pressable.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/domain/messages/source_messages.dart';
import 'package:manga_reader/domain/model/source_failure.dart';
import 'package:manga_reader/ui/states/action_labels.dart';

/// What a page is doing right now. Transient: it belongs to the session,
/// because a page that failed at three in the morning on a train should
/// be retried, not remembered as broken.
enum PageState { reserved, loading, loaded, failed }

/// The space a page occupies before anything is known about it.
///
/// Sized from the surface rather than from the image, because the image
/// is what we are waiting for. Reserving the wrong size is better than
/// reserving none: the first moves the page once, the second moves
/// everything below it on every arrival.
class PagePlaceholder extends StatelessWidget {
  const PagePlaceholder({required this.index, super.key});

  final int index;

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    return ColoredBox(
      color: t.colour.surfaceSunken,
      child: Center(
        child: Semantics(
          label: 'Page ${index + 1} is loading',
          child: SizedBox(
            width: t.density.minimumTarget,
            height: t.density.minimumTarget,
            child: CircularProgressIndicator(
              strokeWidth: t.density.focusRingWidth,
              color: t.colour.onSurfaceMuted,
            ),
          ),
        ),
      ),
    );
  }
}

/// A page that could not be fetched, reporting in its own space.
///
/// In its own space and nowhere else: the chapter is not discarded
/// because page nine failed, which is the whole difference between a
/// tunnel costing a page and costing a session (FR-022, FR-023).
class PageFailed extends StatelessWidget {
  const PageFailed({
    required this.index,
    required this.failure,
    required this.sourceName,
    this.onRetry,
    super.key,
  });

  final int index;
  final SourceFailure failure;
  final String sourceName;

  /// Retries this page alone. Refetching the chapter would throw away
  /// every page that did arrive.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    final UserMessage message = SourceMessages.forFailure(failure);
    final String headline =
        message.headline.replaceAll('{source}', sourceName);

    return ColoredBox(
      color: t.colour.surfaceSunken,
      child: Padding(
        padding: EdgeInsets.all(t.spacing.roomy),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Page ${index + 1}',
              style: t.type.label.copyWith(color: t.colour.onSurfaceMuted),
            ),
            SizedBox(height: t.spacing.snug),
            Text(
              headline,
              style: t.type.titleSmall.copyWith(color: t.colour.onSurface),
            ),
            SizedBox(height: t.spacing.tight),
            Text(
              message.body.replaceAll('{source}', sourceName),
              style: t.type.label.copyWith(color: t.colour.onSurfaceMuted),
            ),
            if (onRetry != null) ...<Widget>[
              SizedBox(height: t.spacing.base),
              _RetryThisPage(index: index, onPressed: onRetry!),
            ],
          ],
        ),
      ),
    );
  }
}

class _RetryThisPage extends StatelessWidget {
  const _RetryThisPage({required this.index, required this.onPressed});

  final int index;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    return Pressable(
      onPressed: onPressed,
      // Named for what it does to *this* page, so a screen reader does
      // not announce five identical "Try again" buttons in a chapter.
      semanticLabel: '${labelFor(RecoveryAction.retry)}, page ${index + 1}',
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
          child: Center(
            widthFactor: 1,
            child: Text(
              labelFor(RecoveryAction.retry),
              style: t.type.label.copyWith(color: t.colour.onSurface),
            ),
          ),
        ),
      ),
    );
  }
}
