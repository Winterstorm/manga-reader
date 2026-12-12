/// Everything a person can act on, built once.
///
/// Before this existed the same four concerns were re-implemented in every
/// chip, button and bar: a minimum target size, a focus indicator, a hover
/// response, and a semantic label. Four repetitions is four chances to
/// forget one, and the one that gets forgotten is never noticed by the
/// person who wrote it — it is noticed by someone using a keyboard, or a
/// screen reader, or a thumb.
///
/// So the guarantees live here and nowhere else:
///
///   - never smaller than the density profile's minimum target (FR-021);
///   - focus and hover produce the same visible response (FR-014);
///   - that response differs in shape, not only in colour (FR-018);
///   - it is a button to a screen reader, with a name (FR-020).
library;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'focus_ring.dart';

class Pressable extends StatefulWidget {
  const Pressable({
    required this.onPressed,
    required this.builder,
    this.semanticLabel,
    this.selected,
    this.radius,
    this.autofocus = false,
    super.key,
  });

  final VoidCallback? onPressed;

  /// Receives whether the control is currently hovered or focused, so a
  /// caller can also change its fill — the ring is drawn for it either
  /// way.
  final Widget Function(BuildContext context, bool highlighted) builder;

  /// What a screen reader announces. Required in practice for anything
  /// whose visible content is an icon: `semantics_test` fails the build
  /// on an icon-only control with no label.
  final String? semanticLabel;

  /// Set for controls that are on or off, so the state is announced and
  /// not only drawn.
  final bool? selected;

  final double? radius;
  final bool autofocus;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _hovered = false;
  bool _focused = false;

  bool get _highlighted => _hovered || _focused;

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    final double radius = widget.radius ?? t.radius.pill;

    return Semantics(
      button: true,
      enabled: widget.onPressed != null,
      label: widget.semanticLabel,
      selected: widget.selected,
      container: true,
      // Without this the node says "button" and offers no way to press
      // it: the InkWell below is excluded from semantics to stop the
      // name being announced twice, and excluding it takes its tap
      // action with it. A button a screen reader can read and cannot
      // activate is worse than an unnamed one.
      onTap: widget.onPressed,
      child: FocusRing(
        visible: _highlighted,
        radius: radius,
        child: FocusableActionDetector(
          enabled: widget.onPressed != null,
          autofocus: widget.autofocus,
          // Activation has to be registered *here*, on the node that
          // actually holds focus. The InkWell below registers its own
          // ActivateIntent, but an Actions lookup starts at the focused
          // node and walks upward — so a handler beneath it is never
          // found, and the control ends up focusable and unpressable.
          // Keyboard-only, and therefore invisible to anyone testing
          // with a mouse.
          actions: <Type, Action<Intent>>{
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (ActivateIntent intent) {
                widget.onPressed?.call();
                return null;
              },
            ),
            ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(
              onInvoke: (ButtonActivateIntent intent) {
                widget.onPressed?.call();
                return null;
              },
            ),
          },
          mouseCursor: widget.onPressed == null
              ? MouseCursor.defer
              : SystemMouseCursors.click,
          onShowFocusHighlight: (bool v) => setState(() => _focused = v),
          onShowHoverHighlight: (bool v) => setState(() => _hovered = v),
          child: ConstrainedBox(
            // The floor for anything a person acts on, at the distance
            // they are acting from. Applied here so no caller can be
            // the one that forgot.
            constraints: BoxConstraints(
              minHeight: t.density.minimumTarget,
              minWidth: t.density.minimumTarget,
            ),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: widget.onPressed,
                borderRadius: BorderRadius.circular(radius),
                // The detector above holds focus. An InkWell that can take
                // it too is a second Tab stop on the same control, which a
                // keyboard reader meets as every button needing two presses.
                canRequestFocus: false,
                // Excluded because the Semantics above already says
                // button, and two nested buttons is what makes a screen
                // reader announce everything twice.
                excludeFromSemantics: true,
                child: widget.builder(context, _highlighted),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
