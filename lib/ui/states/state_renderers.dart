/// Where feature 001's message catalogue becomes something a person sees.
///
/// Until this file existed, every one of those messages lived only in a
/// test. Principle III is the reason they were written; this is the reason
/// they are true.
///
/// Three rules hold across everything here. A loading state is the shape
/// and size of what is coming, so nothing moves when it arrives (FR-013). A
/// failure replaces only the region that failed, never the screen (FR-023).
/// And nothing shown to a reader carries a status code, an exception name
/// or a stack trace — which is checked, not trusted (FR-025).
library;

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:manga_reader/design/focus/pressable.dart';
import 'package:manga_reader/design/motion/motion.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/domain/messages/source_messages.dart';

import 'action_labels.dart';

/// A situation from the catalogue, rendered where the content would be.
class StateMessageView extends StatelessWidget {
  const StateMessageView({
    required this.message,
    this.sourceName,
    this.onAction,
    super.key,
  });

  final UserMessage message;

  /// Substituted into `{source}`. The catalogue writes the placeholder so
  /// that no screen concatenates strings.
  final String? sourceName;

  final void Function(RecoveryAction action)? onAction;

  String _fill(String text) =>
      sourceName == null ? text : text.replaceAll('{source}', sourceName!);

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    return Padding(
      padding: EdgeInsets.all(t.spacing.roomy),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(_fill(message.headline), style: t.type.titleLarge),
          SizedBox(height: t.spacing.snug),
          Text(
            _fill(message.body),
            style: t.type.bodyMuted.copyWith(color: t.colour.onSurfaceMuted),
          ),
          SizedBox(height: t.spacing.base),
          Wrap(
            spacing: t.spacing.snug,
            runSpacing: t.spacing.snug,
            children: <Widget>[
              for (final RecoveryAction action in message.actions)
                _ActionChip(
                  action: action,
                  onPressed: isPressable(action) && onAction != null
                      ? () => onAction!(action)
                      : null,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({required this.action, this.onPressed});

  final RecoveryAction action;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    final bool enabled = onPressed != null;
    return Pressable(
      onPressed: onPressed,
      semanticLabel: labelFor(action),
      builder: (BuildContext context, bool highlighted) => DecoratedBox(
        decoration: BoxDecoration(
          color: !enabled
              ? t.colour.surfaceSunken
              : (highlighted ? t.colour.surfaceRaised : t.colour.surface),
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
              labelFor(action),
              style: t.type.label.copyWith(
                color: enabled ? t.colour.onSurface : t.colour.onSurfaceMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A placeholder in the shape and size of the content that is coming.
///
/// Not a spinner in the middle of the screen: a spinner says "something is
/// happening somewhere" and then everything jumps into place around it. A
/// placeholder of the right size says what is coming and leaves nothing to
/// move when it does.
class ContentPlaceholder extends StatelessWidget {
  const ContentPlaceholder({
    required this.width,
    required this.height,
    this.rounded = true,
    super.key,
  });

  final double width;
  final double height;
  final bool rounded;

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    return Semantics(
      label: 'Loading',
      // Role progress: the pulse says this is still happening. It is the
      // only thing on a loading screen that moves, and it stops the moment
      // the reader has asked for no motion — a still placeholder of the
      // right size is a perfectly good loading state, which is exactly why
      // the pulse is allowed to be optional.
      child: Breathe(
        child: Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: t.colour.surfaceSunken,
            borderRadius:
                BorderRadius.circular(rounded ? t.radius.soft : t.radius.sharp),
          ),
        ),
      ),
    );
  }
}

/// Content taking the place a placeholder was holding.
///
/// The space is already the right size — that is [ContentPlaceholder]'s
/// job — so this is not covering up a jump. It says the region filled
/// rather than blinking from grey to populated in one frame, which is the
/// difference between a screen that loaded and a screen that flickered
/// (FR-012).
///
/// [position] staggers entries so a list reads as filling rather than as
/// one block appearing.
///
/// The cap is not a round number chosen for tidiness. What the reader
/// waits is the last entry's delay *plus* its duration, and that sum has
/// to stay inside the micro-interaction ceiling: at a 12 ms step and a
/// 220 ms arrival, six is what fits. The first version staggered eight at
/// 24 ms, which put the last tile at 412 ms — over the budget, and past
/// the point where a ripple stops reading as one. `motion_interrupt_test`
/// is what caught it and is what will catch the next nudge.
class ContentArrival extends StatelessWidget {
  const ContentArrival({
    required this.child,
    this.position = 0,
    super.key,
  });

  final Widget child;
  final int position;

  static const int maxStaggered = 6;

  @override
  Widget build(BuildContext context) {
    // Past the staggered window, nothing animates at all — and that is
    // a correction, not an optimisation.
    //
    // A shelf builds its tiles lazily, so wrapping every tile in an
    // arrival meant a tile animated when it was *scrolled into view*.
    // That is not content arriving; it is the reader moving, and the
    // shelf answering by dealing cards at them. The role was
    // `progress`, but nothing was in progress: the data had been there
    // for some time. An animation whose role only holds for the first
    // few entries should only exist for the first few entries.
    if (position > maxStaggered) {
      return child;
    }
    return Arrive(
      role: MotionRole.progress,
      delay: context.tokens.motion.stagger * position,
      child: child,
    );
  }
}

/// Content that is older than its freshness, shown with its age stated.
///
/// The age goes beside the content, never in front of it: hiding what the
/// reader already had behind a warning is how an offline app becomes a
/// blank one (FR-024).
class StalenessNote extends StatelessWidget {
  const StalenessNote({required this.retrievedAt, super.key});

  final DateTime retrievedAt;

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: t.spacing.base,
        vertical: t.spacing.tight,
      ),
      child: Text(
        'Saved ${_ago(clock.now().difference(retrievedAt))}, may be out of date',
        style: t.type.label.copyWith(color: t.colour.onSurfaceMuted),
      ),
    );
  }

  static String _ago(Duration d) {
    if (d.inMinutes < 1) {
      return 'just now';
    }
    if (d.inHours < 1) {
      return '${d.inMinutes} minutes ago';
    }
    if (d.inDays < 1) {
      return '${d.inHours} hours ago';
    }
    return '${d.inDays} days ago';
  }
}
