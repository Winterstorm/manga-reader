/// The focus indicator (T053, FR-018).
///
/// One implementation, used everywhere, for the reason every rule in this
/// project is implemented once: a focus style applied in thirty widgets
/// is a focus style applied in twenty-nine, and the one that was missed
/// is the control somebody cannot find with a keyboard.
///
/// It differs from the unfocused state in **shape** as well as colour.
/// That is not belt and braces. A reader with a colour vision deficiency,
/// or anyone looking at a phone in sunlight, may not see the colour
/// change at all — and a focus indicator that cannot be seen is the same
/// as no focus indicator, which makes the keyboard path unusable rather
/// than merely plain.
///
/// The ring stands *off* the element by a gap rather than recolouring its
/// existing edge, so the silhouette changes. It is drawn outside the
/// element's own bounds and therefore never moves or resizes what it
/// marks: a focus indicator that reflows the page as focus travels is its
/// own kind of unusable.
library;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class FocusRing extends StatelessWidget {
  const FocusRing({
    required this.visible,
    required this.child,
    this.radius,
    super.key,
  });

  final bool visible;
  final Widget child;

  /// The radius of the element being marked. The ring's own radius is
  /// this plus the gap, so the two stay concentric.
  final double? radius;

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    final double inner = radius ?? t.radius.soft;
    final double gap = t.density.focusRingGap;

    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        child,
        if (visible)
          Positioned(
            left: -gap,
            top: -gap,
            right: -gap,
            bottom: -gap,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(inner + gap),
                  border: Border.all(
                    color: t.colour.focus,
                    width: t.density.focusRingWidth,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
