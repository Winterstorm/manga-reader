/// Which distance the app is being used at, decided from the input device
/// and the window rather than from the operating system (T051, FR-007).
///
/// "It is macOS, therefore a pointer" is wrong twice over: an iPad with a
/// keyboard and trackpad is a pointer, and a Windows convertible folded
/// into a tablet is not. Asking the OS gets both backwards, and the cost
/// is not cosmetic — the density profile sets the minimum size of
/// anything a person acts on.
///
/// Density is about the *input device*. Layout is about the *width*, and
/// the two are kept apart on purpose: a desktop window dragged narrow is
/// still driven by a mouse and must keep pointer-sized targets, while its
/// shelves reflow. Conflating them is how a narrow desktop window ends up
/// with finger-sized buttons nobody asked for.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'package:manga_reader/app/di.dart';
import 'package:manga_reader/design/tokens/density_tokens.dart';

/// Below this, a platform with no pointer attached is being held rather
/// than sat in front of.
const double pointerWindowMinimum = 600;

bool isDesktopPlatform(TargetPlatform platform) => switch (platform) {
      TargetPlatform.linux ||
      TargetPlatform.macOS ||
      TargetPlatform.windows =>
        true,
      TargetPlatform.android || TargetPlatform.iOS || TargetPlatform.fuchsia =>
        false,
    };

DensityProfile resolveDensityProfile({
  required Size window,
  required bool mouseConnected,
  required TargetPlatform platform,
}) {
  // A mouse settles it wherever it is plugged in, which is the tablet
  // case the operating system would have got wrong.
  if (mouseConnected) {
    return DensityProfile.pointer;
  }
  // A desktop with no mouse still has a keyboard and a screen at desk
  // distance — unless its window has been made phone-sized, at which
  // point it is being used like one.
  if (isDesktopPlatform(platform) &&
      window.shortestSide >= pointerWindowMinimum) {
    return DensityProfile.pointer;
  }
  // The third profile is defined and not built (FR-007a). Reaching it
  // needs a television and a gamepad, neither of which can be inferred
  // from here, so it is selected rather than detected.
  return DensityProfile.touch;
}

/// Re-themes its subtree at the resolved density.
///
/// Stateful because a mouse can be plugged in while the app is running,
/// and the targets have to grow back when it is unplugged.
class DensityScope extends StatefulWidget {
  const DensityScope({
    required this.components,
    required this.child,
    this.forced,
    super.key,
  });

  final AppComponents components;
  final Widget child;

  /// Forces a profile, bypassing detection. For tests, and for the
  /// eventual setting that lets someone pick the television profile by
  /// hand — it cannot be detected from here.
  final DensityProfile? forced;

  @override
  State<DensityScope> createState() => _DensityScopeState();
}

class _DensityScopeState extends State<DensityScope> {
  MouseTracker get _tracker => RendererBinding.instance.mouseTracker;

  @override
  void initState() {
    super.initState();
    _tracker.addListener(_onPointerChange);
  }

  @override
  void dispose() {
    _tracker.removeListener(_onPointerChange);
    super.dispose();
  }

  void _onPointerChange() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final DensityProfile profile = widget.forced ??
        resolveDensityProfile(
          window: MediaQuery.sizeOf(context),
          mouseConnected: _tracker.mouseIsConnected,
          platform: defaultTargetPlatform,
        );
    return Theme(
      data: widget.components.themeFor(
        Theme.of(context).brightness,
        density: profile,
      ),
      child: widget.child,
    );
  }
}
