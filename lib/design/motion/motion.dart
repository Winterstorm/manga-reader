/// The one way to make an animation.
///
/// Every animation in this app is built here and declares what job it is
/// doing. That is not bookkeeping: `motion_inventory_test` scans `lib/ui/`
/// and fails on an animation constructed any other way, which is what
/// turns "no animation is ornament" from a sentence in a document into a
/// fact about the code. A hand-maintained list of animations and their
/// justifications is a document that goes stale in a fortnight.
///
/// Two separate things can still the app, and they are not the same:
///
///   - **Reduced motion** is the reader's instruction. Duration collapses
///     to zero and travel to nothing; the state change still happens, so
///     the end state is always reached and nothing becomes unreachable.
///   - **The neutral treatment** is the design's own configuration. It
///     drives amplitude to zero, which removes travel while leaving
///     crossfades — the difference between still and broken.
///
/// Both are read here, once, because a rule applied in thirty widgets is
/// a rule applied in twenty-nine.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../tokens/motion_tokens.dart';

/// What an animation is saying. An animation that fits none of these is
/// removed, not shortened — shortening ornament produces brief ornament.
enum MotionRole {
  /// This matters more, or less, than that.
  hierarchy,

  /// This came from there.
  origin,

  /// This is the same thing, changed.
  continuity,

  /// Something is happening, and it has not finished.
  progress,
}

@immutable
class MotionSpec {
  const MotionSpec({
    required this.role,
    required this.duration,
    required this.curve,
    required this.amplitude,
  });

  final MotionRole role;
  final Duration duration;
  final Curve curve;

  /// Scales how far something travels, never how long it takes.
  final double amplitude;

  /// True when the reader asked for no motion. Travel is gone and so is
  /// the duration; what remains is the state change.
  bool get isInstant => duration == Duration.zero;

  /// Resolves the spec for [role] from the tokens in scope, honouring the
  /// platform's reduced-motion setting.
  static MotionSpec of(BuildContext context, MotionRole role) {
    final MotionTokens m = context.tokens.motion;
    final bool reduced = MediaQuery.disableAnimationsOf(context);
    return MotionSpec(
      role: role,
      duration: reduced ? m.instant : _durationFor(m, role),
      curve: _curveFor(m, role),
      amplitude: reduced ? 0 : m.amplitude,
    );
  }

  static Duration _durationFor(MotionTokens m, MotionRole role) =>
      switch (role) {
        // Hover, focus, press: the fastest thing in the system, because it
        // is answering something the reader just did.
        MotionRole.continuity => m.quick,
        MotionRole.progress => m.settle,
        MotionRole.hierarchy => m.settle,
        // Screen to screen, and the only role allowed past the
        // micro-interaction ceiling.
        MotionRole.origin => m.travel,
      };

  static Curve _curveFor(MotionTokens m, MotionRole role) => switch (role) {
        MotionRole.origin => m.emphasised,
        MotionRole.hierarchy => m.decelerate,
        MotionRole.continuity => m.standard,
        MotionRole.progress => m.standard,
      };
}

/// Content arriving: it fades up and travels a short way in, once.
///
/// Never a replacement for a placeholder of the wrong size. The placeholder
/// already occupies the space; this says the space has been filled.
class Arrive extends StatefulWidget {
  const Arrive({
    required this.role,
    required this.child,
    this.delay = Duration.zero,
    this.travel = _defaultTravel,
    super.key,
  });

  final MotionRole role;
  final Widget child;

  /// Stagger. Entries arriving together read as one block appearing;
  /// entries arriving in sequence read as a list filling.
  final Duration delay;

  /// Fraction of the child's own height, scaled by amplitude. Expressed
  /// as a fraction so it means the same thing at every density.
  final double travel;

  static const double _defaultTravel = 0.08;

  @override
  State<Arrive> createState() => _ArriveState();
}

class _ArriveState extends State<Arrive> {
  bool _shown = false;

  /// Held rather than fired and forgotten. A stagger is a timer per list
  /// entry, and a reader who scrolls away or taps through mid-stagger
  /// must not leave a hundred of them running against a dead widget —
  /// which is also half of what makes an animation interruptible.
  Timer? _timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_shown || _timer != null) {
      return;
    }
    if (MotionSpec.of(context, widget.role).isInstant) {
      // Reduced motion never delays. A stagger with no travel is a list
      // that appears slowly for no reason.
      _shown = true;
      return;
    }
    // Even at zero the callback lands after this build, so the first
    // frame is the "before" state and there is something to travel from.
    _timer = Timer(widget.delay, () {
      _timer = null;
      if (mounted) {
        setState(() => _shown = true);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final MotionSpec spec = MotionSpec.of(context, widget.role);
    final bool settled = _shown || spec.isInstant;
    return AnimatedSlide(
      offset: Offset(0, settled ? 0 : widget.travel * spec.amplitude),
      duration: spec.duration,
      curve: spec.curve,
      child: AnimatedOpacity(
        opacity: settled ? 1 : 0,
        duration: spec.duration,
        curve: spec.curve,
        child: widget.child,
      ),
    );
  }
}

/// One thing giving way to another of the same kind — a backdrop to the
/// next cover's, say — by fading across rather than cutting (role:
/// continuity). [identity] says when it is a different thing; a rebuild
/// with the same identity changes nothing. With reduced motion the change
/// is immediate.
class Crossfade extends StatelessWidget {
  const Crossfade({
    required this.identity,
    required this.child,
    this.role = MotionRole.continuity,
    super.key,
  });

  final Object identity;
  final Widget child;
  final MotionRole role;

  @override
  Widget build(BuildContext context) {
    final MotionSpec spec = MotionSpec.of(context, role);
    return AnimatedSwitcher(
      duration: spec.duration,
      switchInCurve: spec.curve,
      switchOutCurve: spec.curve,
      // Stacked to fill, so the outgoing and incoming layers cover the
      // same area rather than sizing to whichever is larger.
      layoutBuilder: (Widget? current, List<Widget> previous) => Stack(
        fit: StackFit.expand,
        children: <Widget>[...previous, ?current],
      ),
      child: KeyedSubtree(key: ValueKey<Object>(identity), child: child),
    );
  }
}

/// The response to hover, focus or press: the same response to all three,
/// so hover is never the only signal that something is interactive.
class Respond extends StatelessWidget {
  const Respond({
    required this.active,
    required this.child,
    this.role = MotionRole.continuity,
    this.lift = _defaultLift,
    super.key,
  });

  final bool active;
  final Widget child;
  final MotionRole role;

  /// How much larger the element gets, scaled by amplitude — so the
  /// neutral treatment and reduced motion both leave the size alone while
  /// whatever else marks the state (a focus ring) stays.
  final double lift;

  static const double _defaultLift = 0.04;

  @override
  Widget build(BuildContext context) {
    final MotionSpec spec = MotionSpec.of(context, role);
    return AnimatedScale(
      scale: active ? 1 + lift * spec.amplitude : 1,
      duration: spec.duration,
      curve: spec.curve,
      child: child,
    );
  }
}

/// This came from there: the cover carried from a tile into the detail
/// view.
///
/// [tag] must be unique within a route, which is why callers scope it by
/// where the cover is being shown rather than by which title it is — the
/// same title legitimately appears in a hero and on a shelf at once.
class SharedElement extends StatelessWidget {
  const SharedElement({
    required this.tag,
    required this.child,
    super.key,
  });

  final String? tag;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final String? id = tag;
    // No tag means no shared element — a deep link that arrived without
    // an origin has nothing to fly from, and inventing one would fly the
    // wrong thing.
    if (id == null) {
      return child;
    }
    return Hero(
      tag: id,
      // The flight is a crossfade rather than the default push, so a
      // cover whose aspect differs between placements does not distort.
      flightShuttleBuilder: (
        BuildContext flightContext,
        Animation<double> animation,
        HeroFlightDirection direction,
        BuildContext fromContext,
        BuildContext toContext,
      ) =>
          toContext.widget,
      child: child,
    );
  }
}

/// A theme change that travels instead of snapping.
///
/// This is the whole mechanism behind the ambient palette following focus
/// (FR-005). No interpolation code is written here: every token family is
/// a `ThemeExtension` and therefore already knows how to lerp, which is
/// the reason they were built as extensions rather than as a plain
/// inherited widget. Choosing that shape early is what makes this widget
/// four lines instead of a colour-blending pass over seven token sets.
class MotionTheme extends StatelessWidget {
  const MotionTheme({
    required this.data,
    required this.child,
    this.role = MotionRole.continuity,
    super.key,
  });

  final ThemeData data;
  final Widget child;
  final MotionRole role;

  @override
  Widget build(BuildContext context) {
    final MotionSpec spec = MotionSpec.of(context, role);
    return AnimatedTheme(
      data: data,
      duration: spec.duration,
      curve: spec.curve,
      child: child,
    );
  }
}

/// Something is happening and has not finished: a placeholder breathing
/// while its content loads.
///
/// Still under reduced motion, and still under the neutral treatment,
/// because a pulse is travel in the opacity channel.
class Breathe extends StatefulWidget {
  const Breathe({required this.child, super.key});

  final Widget child;

  @override
  State<Breathe> createState() => _BreatheState();
}

/// [TickerProviderStateMixin] and not the single-ticker one, which was
/// the first version and was wrong: the single variant permits exactly
/// one ticker for the lifetime of the state, so a reader who turned
/// reduced motion on and then off again got no pulse back — the
/// controller had been disposed and a replacement could never be made.
class _BreatheState extends State<Breathe> with TickerProviderStateMixin {
  AnimationController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final MotionSpec spec = MotionSpec.of(context, MotionRole.progress);
    if (spec.isInstant || spec.amplitude == 0) {
      _controller?.dispose();
      _controller = null;
      return;
    }
    _controller ??= AnimationController(
      vsync: this,
      // Slower than the role's own duration on purpose: a pulse at
      // interaction speed reads as a fault light.
      duration: spec.duration * _periodFactor,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  static const int _periodFactor = 4;
  static const double _floor = 0.55;

  @override
  Widget build(BuildContext context) {
    final AnimationController? controller = _controller;
    if (controller == null) {
      return widget.child;
    }
    return FadeTransition(
      opacity: Tween<double>(begin: _floor, end: 1).animate(
        CurvedAnimation(parent: controller, curve: Curves.easeInOut),
      ),
      child: widget.child,
    );
  }
}
