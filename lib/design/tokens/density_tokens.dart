/// Density: how big things are, and how far apart, at one viewing distance.
///
/// The third profile is defined and not built (FR-007a). Defining it now is
/// what keeps it a token set and an input adapter later rather than a
/// redesign.
library;

import 'package:flutter/material.dart';

enum DensityProfile {
  /// A phone or tablet at arm's length.
  touch,

  /// A desktop with a pointer and a keyboard.
  pointer,

  /// A television across a room with a gamepad. Defined, not built.
  distant,
}

@immutable
class DensityTokens extends ThemeExtension<DensityTokens> {
  const DensityTokens({
    required this.profile,
    required this.minimumTarget,
    required this.typeScale,
    required this.tileWidth,
    required this.tileAspect,
    required this.focusRingWidth,
    required this.focusRingGap,
  });

  final DensityProfile profile;

  /// The floor for anything a person acts on. 44 logical pixels on touch is
  /// FR-021, and it is verified across every interactive widget rather than
  /// measured by hand.
  final double minimumTarget;

  final double typeScale;
  final double tileWidth;

  /// Width divided by height. Covers are roughly 2:3.
  final double tileAspect;

  final double focusRingWidth;

  /// How far the ring sits outside the element it marks.
  ///
  /// The gap is the point. A focus indicator that only recolours an
  /// existing edge is a colour difference, and a colour difference is
  /// what a reader with a colour vision deficiency, or a screen in
  /// sunlight, does not get. A ring standing off the element changes its
  /// silhouette, which survives both.
  final double focusRingGap;

  double get tileHeight => tileWidth / tileAspect;

  @override
  DensityTokens copyWith({
    DensityProfile? profile,
    double? minimumTarget,
    double? typeScale,
    double? tileWidth,
    double? tileAspect,
    double? focusRingWidth,
    double? focusRingGap,
  }) =>
      DensityTokens(
        profile: profile ?? this.profile,
        minimumTarget: minimumTarget ?? this.minimumTarget,
        typeScale: typeScale ?? this.typeScale,
        tileWidth: tileWidth ?? this.tileWidth,
        tileAspect: tileAspect ?? this.tileAspect,
        focusRingWidth: focusRingWidth ?? this.focusRingWidth,
        focusRingGap: focusRingGap ?? this.focusRingGap,
      );

  @override
  DensityTokens lerp(ThemeExtension<DensityTokens>? other, double t) {
    if (other is! DensityTokens) {
      return this;
    }
    double mix(double a, double b) => a + (b - a) * t;
    return DensityTokens(
      profile: t < 0.5 ? profile : other.profile,
      minimumTarget: mix(minimumTarget, other.minimumTarget),
      typeScale: mix(typeScale, other.typeScale),
      tileWidth: mix(tileWidth, other.tileWidth),
      tileAspect: mix(tileAspect, other.tileAspect),
      focusRingWidth: mix(focusRingWidth, other.focusRingWidth),
      focusRingGap: mix(focusRingGap, other.focusRingGap),
    );
  }
}
