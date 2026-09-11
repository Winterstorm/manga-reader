/// Durations, curves, and the amplitude that reduced motion collapses.
///
/// The budgets are here rather than in a comment because they are checked:
/// no micro-interaction over 300 ms, no transition over 500 ms. Slower than
/// that stops reading as responsiveness and starts reading as waiting.
library;

import 'package:flutter/material.dart';

@immutable
class MotionTokens extends ThemeExtension<MotionTokens> {
  const MotionTokens({
    required this.instant,
    required this.quick,
    required this.settle,
    required this.travel,
    required this.stagger,
    required this.standard,
    required this.decelerate,
    required this.emphasised,
    required this.amplitude,
  });

  /// A state change with no perceptible duration — used when reduced motion
  /// is on, and available deliberately otherwise.
  final Duration instant;

  /// Hover, focus, press. The ceiling for these is 300 ms.
  final Duration quick;
  final Duration settle;

  /// Screen-to-screen. The ceiling for these is 500 ms.
  final Duration travel;

  /// The gap between one list entry arriving and the next. Short enough
  /// that a shelf reads as filling rather than as dealing cards: the last
  /// entry of a staggered run must still be inside the micro-interaction
  /// ceiling, which is what caps how many entries may be staggered.
  final Duration stagger;

  final Curve standard;
  final Curve decelerate;
  final Curve emphasised;

  /// Scales how far things move, not how long they take. Reduced motion and
  /// the neutral treatment both drive this to zero, which removes travel
  /// while leaving crossfades — the difference between still and broken.
  final double amplitude;

  static const Duration microInteractionCeiling = Duration(milliseconds: 300);
  static const Duration transitionCeiling = Duration(milliseconds: 500);

  @override
  MotionTokens copyWith({
    Duration? instant,
    Duration? quick,
    Duration? settle,
    Duration? travel,
    Duration? stagger,
    Curve? standard,
    Curve? decelerate,
    Curve? emphasised,
    double? amplitude,
  }) =>
      MotionTokens(
        instant: instant ?? this.instant,
        quick: quick ?? this.quick,
        settle: settle ?? this.settle,
        travel: travel ?? this.travel,
        stagger: stagger ?? this.stagger,
        standard: standard ?? this.standard,
        decelerate: decelerate ?? this.decelerate,
        emphasised: emphasised ?? this.emphasised,
        amplitude: amplitude ?? this.amplitude,
      );

  @override
  MotionTokens lerp(ThemeExtension<MotionTokens>? other, double t) {
    if (other is! MotionTokens) {
      return this;
    }
    // Durations and curves do not interpolate meaningfully mid-animation;
    // switching at the halfway point is honest about that.
    return t < 0.5
        ? this
        : other.copyWith(amplitude: amplitude + (other.amplitude - amplitude) * t);
  }
}
