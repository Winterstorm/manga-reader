/// Deriving a palette from what is in focus, and refusing it when it cannot
/// be read (FR-003c, contracts/ambient-theming.md).
///
/// The gate is the point of this file. Extracting a colour from an image is
/// the easy half and the SDK already does it; guaranteeing that text on the
/// result is legible is the half that Principle VI makes non-negotiable,
/// and it is ours.
///
/// The rule, restated here because it is the one most likely to be softened
/// under pressure to make a screen look better: **the direction yields to
/// the principle, never the other way round.** A cover that cannot produce
/// a legible tint gets a neutral interface. It does not get a
/// slightly-too-low ratio and a note in a backlog.
library;

import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../contrast.dart';
import '../tokens/colour_tokens.dart';

/// A palette proposed from an image, before anyone has checked it.
@immutable
class AmbientCandidate {
  const AmbientCandidate({required this.palette, required this.seed});

  final ColourTokens palette;

  /// The colour the image actually yielded, kept for diagnostics.
  final Color seed;
}

/// What the gate decided, and why.
@immutable
class AmbientDecision {
  const AmbientDecision({
    required this.palette,
    required this.accepted,
    required this.failures,
    this.seed,
    this.auroraColours = const <Color>[],
  });

  /// The palette to use. On refusal this is the neutral one, unchanged and
  /// identical, so a caller can compare by identity.
  final ColourTokens palette;

  final bool accepted;

  /// Which pairings failed and by how much. Recorded rather than discarded
  /// so that a systematic problem with derivation can be told apart from
  /// three awkward covers.
  final List<String> failures;

  final Color? seed;

  /// The colours the Aurora backdrop paints, in painting order — or none,
  /// when the tint was refused or the colours would make text illegible
  /// somewhere behind it. Empty paints nothing (feature 004, R5).
  final List<Color> auroraColours;
}

/// What the Aurora gate needs to know about how the backdrop is drawn.
@immutable
class AuroraGeometry {
  const AuroraGeometry({
    required this.peakOpacity,
    required this.translucency,
  });

  /// The strongest a colour is ever painted, at its field's centre.
  final double peakOpacity;

  /// The most of the backdrop that shows through a surface. The gate is
  /// run at the most translucent treatment, so a less translucent one can
  /// only be easier to read.
  final double translucency;
}

/// Checks Aurora colours against every pairing, over the least favourable
/// point of the backdrop (contracts/aurora-treatment.md, Gate).
///
/// Fields overlap, so the least favourable point is not one colour at its
/// peak but some stack of them. Every non-empty combination is composited
/// in painting order at peak opacity over the ground — seven for three
/// colours. Blending is monotonic in opacity, so the peak is the worst a
/// combination gets; anywhere weaker sits between it and the bare ground,
/// which the tint gate has already passed.
List<String> gateAurora(
  List<Color> colours,
  ColourTokens palette,
  AuroraGeometry geometry,
) {
  final List<String> failures = <String>[];
  final int combinations = 1 << colours.length;
  for (int mask = 1; mask < combinations; mask++) {
    Color point = palette.ground;
    for (int i = 0; i < colours.length; i++) {
      if (mask & (1 << i) != 0) {
        point = Color.alphaBlend(
          colours[i].withValues(alpha: geometry.peakOpacity),
          point,
        );
      }
    }
    Color over(Color surface) => Color.alphaBlend(
          surface.withValues(alpha: 1 - geometry.translucency),
          point,
        );
    final ColourTokens composite = palette.copyWith(
      ground: point,
      surface: over(palette.surface),
      surfaceRaised: over(palette.surfaceRaised),
      surfaceSunken: over(palette.surfaceSunken),
    );
    for (final pairing in composite.verifiablePairings) {
      final double floor = pairing.large ? 3.0 : 4.5;
      final double ratio =
          contrastRatio(pairing.foreground, pairing.background);
      if (ratio < floor) {
        failures.add('aurora: ${pairing.name} over fields $mask '
            '${ratio.toStringAsFixed(2)}:1 below $floor');
      }
    }
  }
  return failures;
}

/// A derived scheme turned into a decision: the tint, gated, and the
/// Aurora colours, gated separately. A refused Aurora leaves the tint's
/// decision exactly as it was.
AmbientDecision decideFromScheme(
  ColorScheme scheme,
  ColourTokens neutral, {
  AuroraGeometry? aurora,
}) {
  final AmbientDecision tint = gateCandidate(
    AmbientCandidate(palette: _tint(neutral, scheme), seed: scheme.primary),
    neutral,
  );
  if (!tint.accepted || aurora == null) {
    return tint;
  }
  // The derived scheme's own colours, so there is no second decode and no
  // second quantisation (R5). The container roles, not the accents: an
  // accent is built to stand out from the ground — light on a dark theme —
  // which is exactly what a backdrop behind text must not do. A container
  // sits at the ground's end of the tonal range and carries the hue.
  final List<Color> colours = <Color>[
    scheme.primaryContainer,
    scheme.tertiaryContainer,
    scheme.secondaryContainer,
  ];
  final List<String> failures = gateAurora(colours, tint.palette, aurora);
  return AmbientDecision(
    palette: tint.palette,
    accepted: true,
    failures: failures,
    seed: tint.seed,
    auroraColours: failures.isEmpty ? colours : const <Color>[],
  );
}

/// Checks a candidate against the same rule the token palette must satisfy.
AmbientDecision gateCandidate(
  AmbientCandidate candidate,
  ColourTokens neutral,
) {
  final List<String> failures = <String>[];
  for (final pairing in candidate.palette.verifiablePairings) {
    final double floor = pairing.large ? 3.0 : 4.5;
    final double ratio =
        contrastRatio(pairing.foreground, pairing.background);
    if (ratio < floor) {
      failures.add(
        '${pairing.name} ${ratio.toStringAsFixed(2)}:1 below $floor',
      );
    }
  }

  if (failures.isNotEmpty) {
    // Discarded whole. A palette that is legible in most places is a screen
    // with an illegible corner, which is worse than a plain one.
    return AmbientDecision(
      palette: neutral,
      accepted: false,
      failures: failures,
      seed: candidate.seed,
    );
  }
  return AmbientDecision(
    palette: candidate.palette,
    accepted: true,
    failures: const <String>[],
    seed: candidate.seed,
  );
}

/// Derives a tinted palette from an already-decoded image.
///
/// The image is the one already decoded for display — never a second fetch,
/// and never at full resolution (research R3).
Future<AmbientDecision> deriveAmbient({
  required ui.Image? image,
  required ColourTokens neutral,
  required Brightness brightness,
  AuroraGeometry? aurora,
}) async {
  if (image == null) {
    return AmbientDecision(
      palette: neutral,
      accepted: false,
      failures: const <String>['no image'],
    );
  }

  final ColorScheme scheme;
  try {
    scheme = await ColorScheme.fromImageProvider(
      provider: _DecodedImageProvider(image),
      brightness: brightness,
    );
  } on Object catch (e) {
    // A quantiser that cannot read an image is not an error the reader
    // should ever meet; it is a neutral screen.
    return AmbientDecision(
      palette: neutral,
      accepted: false,
      failures: <String>['derivation failed: $e'],
    );
  }

  return decideFromScheme(scheme, neutral, aurora: aurora);
}

/// Applies a derived scheme to the surfaces that carry the tint, leaving
/// the foreground roles alone.
///
/// Foregrounds stay put deliberately: moving both sides of a pairing is how
/// a derivation ends up technically contrasting and visually unrecognisable
/// from one cover to the next.
ColourTokens _tint(ColourTokens neutral, ColorScheme scheme) => neutral.copyWith(
      ground: Color.lerp(neutral.ground, scheme.surfaceContainerLowest, 0.55)!,
      surface: Color.lerp(neutral.surface, scheme.surfaceContainer, 0.55)!,
      surfaceRaised:
          Color.lerp(neutral.surfaceRaised, scheme.surfaceContainerHigh, 0.55)!,
      surfaceSunken:
          Color.lerp(neutral.surfaceSunken, scheme.surfaceContainerLowest, 0.7)!,
    );

/// Wraps an image that has already been decoded, so derivation never causes
/// a second decode or a second fetch.
class _DecodedImageProvider extends ImageProvider<_DecodedImageProvider> {
  _DecodedImageProvider(this._image);

  final ui.Image _image;

  @override
  Future<_DecodedImageProvider> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture<_DecodedImageProvider>(this);

  @override
  ImageStreamCompleter loadImage(
    _DecodedImageProvider key,
    ImageDecoderCallback decode,
  ) =>
      OneFrameImageStreamCompleter(
        SynchronousFuture<ImageInfo>(ImageInfo(image: _image.clone())),
      );
}
