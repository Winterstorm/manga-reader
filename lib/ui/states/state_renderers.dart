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

import 'package:flutter/material.dart';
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
    return ConstrainedBox(
      // FR-021: nothing a person acts on is smaller than the floor for the
      // distance they are acting from.
      constraints: BoxConstraints(minHeight: t.density.minimumTarget),
      child: Material(
        color: enabled ? t.colour.surfaceRaised : t.colour.surfaceSunken,
        borderRadius: BorderRadius.circular(t.radius.pill),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(t.radius.pill),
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
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: t.colour.surfaceSunken,
          borderRadius:
              BorderRadius.circular(rounded ? t.radius.soft : t.radius.sharp),
        ),
      ),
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
        'Saved ${_ago(DateTime.now().difference(retrievedAt))}, may be out of date',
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
