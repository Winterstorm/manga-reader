/// The visual direction, expressed as data.
///
/// Seven switches, each independently addressable, each with a neutral
/// value. Turning all of them neutral must still produce a coherent screen
/// — that is the difference between a direction that is reversible and one
/// that is merely configurable (FR-003b), and it is checked by rendering
/// every screen under both configurations (SC-003a).
///
/// Ambient theming is the most structurally invasive of the three
/// directions that were drafted, which is why it is the one built: an
/// abstraction that carries it carries the simpler ones by turning
/// treatments off. Starting simpler and adding ambient later would have
/// been the rebuild.
library;

import 'package:flutter/material.dart';

import '../tokens/layout_tokens.dart';

@immutable
class Treatments {
  const Treatments({
    required this.ambientTint,
    required this.translucency,
    required this.blur,
    required this.texture,
    required this.radiusScale,
    required this.shadowModel,
    required this.motionAmplitude,
  });

  /// The chosen direction: the interface takes its light from whatever is
  /// in focus.
  static const Treatments ambient = Treatments(
    ambientTint: 1,
    translucency: 0.38,
    blur: 18,
    texture: 0,
    radiusScale: 1,
    shadowModel: ShadowModel.soft,
    motionAmplitude: 1,
  );

  /// Every treatment off. Not a fallback and not a degraded mode — a
  /// complete configuration that must render every screen coherently, which
  /// is what makes the direction reversible.
  static const Treatments neutral = Treatments(
    ambientTint: 0,
    translucency: 0,
    blur: 0,
    texture: 0,
    radiusScale: 1,
    shadowModel: ShadowModel.flat,
    motionAmplitude: 0,
  );

  /// How strongly surfaces take the focused content's colour. 0 leaves the
  /// palette exactly as the theme declared it.
  final double ambientTint;

  /// Panel transparency over the ground.
  final double translucency;

  /// Backdrop blur behind translucent panels, in logical pixels. The most
  /// expensive treatment per frame, and the first to question if the frame
  /// budget is missed.
  final double blur;

  /// Grain over the ground. Zero in the chosen direction; it is what
  /// direction C used.
  final double texture;

  final double radiusScale;
  final ShadowModel shadowModel;

  /// Scales travel distance, never duration. Reduced motion forces it to
  /// zero, which removes movement while leaving crossfades.
  final double motionAmplitude;

  bool get isNeutral =>
      ambientTint == 0 &&
      translucency == 0 &&
      blur == 0 &&
      texture == 0 &&
      shadowModel == ShadowModel.flat &&
      motionAmplitude == 0;

  Treatments copyWith({
    double? ambientTint,
    double? translucency,
    double? blur,
    double? texture,
    double? radiusScale,
    ShadowModel? shadowModel,
    double? motionAmplitude,
  }) =>
      Treatments(
        ambientTint: ambientTint ?? this.ambientTint,
        translucency: translucency ?? this.translucency,
        blur: blur ?? this.blur,
        texture: texture ?? this.texture,
        radiusScale: radiusScale ?? this.radiusScale,
        shadowModel: shadowModel ?? this.shadowModel,
        motionAmplitude: motionAmplitude ?? this.motionAmplitude,
      );

  /// Reduced motion is not a treatment the design chooses; it is the
  /// reader's instruction. It overrides whatever the direction asked for.
  Treatments withoutMotion() => copyWith(motionAmplitude: 0);
}
