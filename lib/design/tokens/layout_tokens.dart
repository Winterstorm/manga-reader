/// Spacing, radius and elevation.
///
/// Named by intent rather than by number, so that changing density changes
/// what `snug` maps to rather than changing every call site. A screen asks
/// for "snug" and gets what snug means at the distance it is being viewed
/// from.
library;

import 'package:flutter/material.dart';

@immutable
class SpacingTokens extends ThemeExtension<SpacingTokens> {
  const SpacingTokens({
    required this.hair,
    required this.tight,
    required this.snug,
    required this.base,
    required this.roomy,
    required this.loose,
    required this.gutter,
  });

  final double hair;
  final double tight;
  final double snug;
  final double base;
  final double roomy;
  final double loose;

  /// The margin between content and the edge of the window.
  final double gutter;

  @override
  SpacingTokens copyWith({
    double? hair,
    double? tight,
    double? snug,
    double? base,
    double? roomy,
    double? loose,
    double? gutter,
  }) =>
      SpacingTokens(
        hair: hair ?? this.hair,
        tight: tight ?? this.tight,
        snug: snug ?? this.snug,
        base: base ?? this.base,
        roomy: roomy ?? this.roomy,
        loose: loose ?? this.loose,
        gutter: gutter ?? this.gutter,
      );

  @override
  SpacingTokens lerp(ThemeExtension<SpacingTokens>? other, double t) {
    if (other is! SpacingTokens) {
      return this;
    }
    double mix(double a, double b) => a + (b - a) * t;
    return SpacingTokens(
      hair: mix(hair, other.hair),
      tight: mix(tight, other.tight),
      snug: mix(snug, other.snug),
      base: mix(base, other.base),
      roomy: mix(roomy, other.roomy),
      loose: mix(loose, other.loose),
      gutter: mix(gutter, other.gutter),
    );
  }
}

@immutable
class RadiusTokens extends ThemeExtension<RadiusTokens> {
  const RadiusTokens({
    required this.sharp,
    required this.soft,
    required this.round,
    required this.pill,
  });

  final double sharp;
  final double soft;
  final double round;
  final double pill;

  /// Scaling every radius together is one of the treatments that carries
  /// the visual direction (FR-003b).
  RadiusTokens scaled(double factor) => RadiusTokens(
        sharp: sharp * factor,
        soft: soft * factor,
        round: round * factor,
        pill: pill,
      );

  @override
  RadiusTokens copyWith({
    double? sharp,
    double? soft,
    double? round,
    double? pill,
  }) =>
      RadiusTokens(
        sharp: sharp ?? this.sharp,
        soft: soft ?? this.soft,
        round: round ?? this.round,
        pill: pill ?? this.pill,
      );

  @override
  RadiusTokens lerp(ThemeExtension<RadiusTokens>? other, double t) {
    if (other is! RadiusTokens) {
      return this;
    }
    double mix(double a, double b) => a + (b - a) * t;
    return RadiusTokens(
      sharp: mix(sharp, other.sharp),
      soft: mix(soft, other.soft),
      round: mix(round, other.round),
      pill: mix(pill, other.pill),
    );
  }
}

/// How a raised surface separates itself from what is behind it. Which
/// mechanism is used — a shadow, a border, nothing at all — is a treatment,
/// so `flat` is a legitimate configuration and not a broken one.
enum ShadowModel { flat, soft, physical }

@immutable
class ElevationTokens extends ThemeExtension<ElevationTokens> {
  const ElevationTokens({
    required this.model,
    required this.restingBlur,
    required this.raisedBlur,
    required this.liftedBlur,
    required this.shadow,
  });

  final ShadowModel model;
  final double restingBlur;
  final double raisedBlur;
  final double liftedBlur;
  final Color shadow;

  List<BoxShadow> raised() => _shadows(raisedBlur);
  List<BoxShadow> lifted() => _shadows(liftedBlur);
  List<BoxShadow> resting() => _shadows(restingBlur);

  List<BoxShadow> _shadows(double blur) {
    if (model == ShadowModel.flat || blur == 0) {
      return const <BoxShadow>[];
    }
    return <BoxShadow>[
      BoxShadow(
        color: shadow,
        blurRadius: blur,
        offset: Offset(0, blur / (model == ShadowModel.physical ? 3 : 4)),
      ),
    ];
  }

  @override
  ElevationTokens copyWith({
    ShadowModel? model,
    double? restingBlur,
    double? raisedBlur,
    double? liftedBlur,
    Color? shadow,
  }) =>
      ElevationTokens(
        model: model ?? this.model,
        restingBlur: restingBlur ?? this.restingBlur,
        raisedBlur: raisedBlur ?? this.raisedBlur,
        liftedBlur: liftedBlur ?? this.liftedBlur,
        shadow: shadow ?? this.shadow,
      );

  @override
  ElevationTokens lerp(ThemeExtension<ElevationTokens>? other, double t) {
    if (other is! ElevationTokens) {
      return this;
    }
    double mix(double a, double b) => a + (b - a) * t;
    return ElevationTokens(
      model: t < 0.5 ? model : other.model,
      restingBlur: mix(restingBlur, other.restingBlur),
      raisedBlur: mix(raisedBlur, other.raisedBlur),
      liftedBlur: mix(liftedBlur, other.liftedBlur),
      shadow: Color.lerp(shadow, other.shadow, t)!,
    );
  }
}
