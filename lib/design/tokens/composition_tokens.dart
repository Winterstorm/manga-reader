/// How the highlights block is laid out, and how Aurora is painted.
///
/// Feature 004. Kept apart from spacing because these are composition
/// decisions — where a column count changes, how wide content may grow,
/// how strongly a cover lights the room — rather than steps on a scale.
/// Every value the drafted canvas used either maps to an existing spacing
/// or radius token or lives here; none is written into a widget.
library;

import 'package:flutter/material.dart';

/// Where one Aurora field sits, as fractions of the backdrop's size, so it
/// means the same thing on a phone and on a desktop window.
@immutable
class AuroraField {
  const AuroraField({
    required this.centreX,
    required this.centreY,
    required this.radius,
  });

  /// Fraction of the backdrop's width.
  final double centreX;

  /// Fraction of the backdrop's width as well, not its height: a tall
  /// screen should not stretch the glow down the page.
  final double centreY;

  /// Fraction of the backdrop's width.
  final double radius;

  AuroraField lerp(AuroraField other, double t) => AuroraField(
        centreX: centreX + (other.centreX - centreX) * t,
        centreY: centreY + (other.centreY - centreY) * t,
        radius: radius + (other.radius - radius) * t,
      );

  @override
  bool operator ==(Object other) =>
      other is AuroraField &&
      other.centreX == centreX &&
      other.centreY == centreY &&
      other.radius == radius;

  @override
  int get hashCode => Object.hash(centreX, centreY, radius);
}

@immutable
class CompositionTokens extends ThemeExtension<CompositionTokens> {
  const CompositionTokens({
    required this.narrowThreshold,
    required this.wideThreshold,
    required this.contentMaxWidth,
    required this.tallCoverWidth,
    required this.featuredCoverWidth,
    required this.cellCoverWidth,
    required this.auroraStrength,
    required this.auroraPeakOpacity,
    required this.surfaceTranslucency,
    required this.auroraFields,
  });

  /// Below this width the highlights block is a single column.
  final double narrowThreshold;

  /// At or above this width the block has four columns.
  final double wideThreshold;

  /// The block never grows wider than this; a wide window gets margin,
  /// not stretched cells.
  final double contentMaxWidth;

  /// The cover inside the tall cell, when it shows one.
  final double tallCoverWidth;

  /// The cover beside the featured cell's text.
  final double featuredCoverWidth;

  /// The small cover beside a compact cell's text.
  final double cellCoverWidth;

  /// The Aurora treatment as the theme was built: 1 in the ambient
  /// direction, 0 at neutral. The user's switch multiplies it.
  final double auroraStrength;

  /// How opaque an Aurora field is at its centre, before strength. The
  /// contrast gate checks surfaces over exactly this point.
  final double auroraPeakOpacity;

  /// How much of what is behind a highlight cell shows through it, from
  /// the treatment of the same name: 0 is an opaque surface.
  final double surfaceTranslucency;

  /// One per derived colour, in the order the colours are given.
  final List<AuroraField> auroraFields;

  @override
  CompositionTokens copyWith({
    double? narrowThreshold,
    double? wideThreshold,
    double? contentMaxWidth,
    double? tallCoverWidth,
    double? featuredCoverWidth,
    double? cellCoverWidth,
    double? auroraStrength,
    double? auroraPeakOpacity,
    double? surfaceTranslucency,
    List<AuroraField>? auroraFields,
  }) =>
      CompositionTokens(
        narrowThreshold: narrowThreshold ?? this.narrowThreshold,
        wideThreshold: wideThreshold ?? this.wideThreshold,
        contentMaxWidth: contentMaxWidth ?? this.contentMaxWidth,
        tallCoverWidth: tallCoverWidth ?? this.tallCoverWidth,
        featuredCoverWidth: featuredCoverWidth ?? this.featuredCoverWidth,
        cellCoverWidth: cellCoverWidth ?? this.cellCoverWidth,
        auroraStrength: auroraStrength ?? this.auroraStrength,
        auroraPeakOpacity: auroraPeakOpacity ?? this.auroraPeakOpacity,
        surfaceTranslucency: surfaceTranslucency ?? this.surfaceTranslucency,
        auroraFields: auroraFields ?? this.auroraFields,
      );

  @override
  CompositionTokens lerp(ThemeExtension<CompositionTokens>? other, double t) {
    if (other is! CompositionTokens) {
      return this;
    }
    double mix(double a, double b) => a + (b - a) * t;
    return CompositionTokens(
      narrowThreshold: mix(narrowThreshold, other.narrowThreshold),
      wideThreshold: mix(wideThreshold, other.wideThreshold),
      contentMaxWidth: mix(contentMaxWidth, other.contentMaxWidth),
      tallCoverWidth: mix(tallCoverWidth, other.tallCoverWidth),
      featuredCoverWidth: mix(featuredCoverWidth, other.featuredCoverWidth),
      cellCoverWidth: mix(cellCoverWidth, other.cellCoverWidth),
      auroraStrength: mix(auroraStrength, other.auroraStrength),
      auroraPeakOpacity: mix(auroraPeakOpacity, other.auroraPeakOpacity),
      surfaceTranslucency:
          mix(surfaceTranslucency, other.surfaceTranslucency),
      auroraFields: other.auroraFields.length == auroraFields.length
          ? <AuroraField>[
              for (int i = 0; i < auroraFields.length; i++)
                auroraFields[i].lerp(other.auroraFields[i], t),
            ]
          : (t < 0.5 ? auroraFields : other.auroraFields),
    );
  }
}
