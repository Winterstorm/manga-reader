/// Directional focus: arrow keys today, a directional pad later (T052,
/// FR-019).
///
/// The whole point of routing both through `DirectionalFocusIntent` is
/// that the screens never learn which one happened. A gamepad adapter is
/// then a key map, not a second focus model — and the third density
/// profile stays "a token set and an input adapter away" rather than
/// becoming a rewrite of every screen.
///
/// Nothing here reads a pointer position. Focus is state the app owns and
/// moves deliberately; hover is something the pointer does to it. A
/// screen that decided focus from where the mouse happened to be would
/// have no answer at all for a gamepad, and `focus_independence_test`
/// fails the build if one appears.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Wraps a subtree so the arrow keys move focus in the direction pressed.
///
/// Flutter already turns arrow keys into `DirectionalFocusIntent` in most
/// contexts; declaring it here makes the contract explicit and gives the
/// later adapter one place to bind to, rather than relying on a default
/// that a stray `Shortcuts` above could shadow.
class DirectionalFocus extends StatelessWidget {
  const DirectionalFocus({required this.child, super.key});

  final Widget child;

  static final Map<ShortcutActivator, Intent> shortcuts =
      <ShortcutActivator, Intent>{
    const SingleActivator(LogicalKeyboardKey.arrowLeft):
        const DirectionalFocusIntent(TraversalDirection.left),
    const SingleActivator(LogicalKeyboardKey.arrowRight):
        const DirectionalFocusIntent(TraversalDirection.right),
    const SingleActivator(LogicalKeyboardKey.arrowUp):
        const DirectionalFocusIntent(TraversalDirection.up),
    const SingleActivator(LogicalKeyboardKey.arrowDown):
        const DirectionalFocusIntent(TraversalDirection.down),
    // Activation, so a focused tile opens without reaching for a mouse.
    const SingleActivator(LogicalKeyboardKey.enter): const ActivateIntent(),
    const SingleActivator(LogicalKeyboardKey.space): const ActivateIntent(),
  };

  @override
  Widget build(BuildContext context) => Shortcuts(
        shortcuts: shortcuts,
        child: FocusTraversalGroup(
          // Reading order along a shelf and down the page, which is what
          // a directional pad expects and what a screen reader announces.
          policy: ReadingOrderTraversalPolicy(),
          child: child,
        ),
      );
}

/// Groups a shelf so that arrowing off its end moves to the next shelf
/// rather than to whatever happens to be nearest in pixels.
class FocusGroup extends StatelessWidget {
  const FocusGroup({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => FocusTraversalGroup(
        policy: ReadingOrderTraversalPolicy(),
        child: child,
      );
}
