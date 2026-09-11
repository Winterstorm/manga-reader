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

  return gateCandidate(
    AmbientCandidate(
      palette: _tint(neutral, scheme),
      seed: scheme.primary,
    ),
    neutral,
  );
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
