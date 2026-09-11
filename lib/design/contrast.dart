/// WCAG relative luminance and contrast ratio.
///
/// Twenty lines from a stable specification, written here rather than taken
/// from a package, so that the ambient gate, the token verification and the
/// golden tests share one implementation instead of three that can disagree
/// about whether a screen is legible (research R4).
library;

import 'dart:math' as math;
import 'dart:ui' show Color;

/// WCAG 2.1 relative luminance: the perceived brightness of a colour, with
/// green weighted heavily because human vision is.
double relativeLuminance(Color colour) {
  double channel(double value) => value <= 0.03928
      ? value / 12.92
      : math.pow((value + 0.055) / 1.055, 2.4).toDouble();

  return 0.2126 * channel(colour.r) +
      0.7152 * channel(colour.g) +
      0.0722 * channel(colour.b);
}

/// The ratio between two colours, from 1 (identical) to 21 (black on white).
///
/// Both colours must be opaque. A translucent foreground has a real ratio
/// against what is actually behind it, and that is rarely the surface the
/// caller passed — composing against an assumed background would produce a
/// number that looks like a measurement and is a guess. Refusing is safer.
double contrastRatio(Color foreground, Color background) {
  if (foreground.a < 1.0 || background.a < 1.0) {
    throw ArgumentError(
      'Contrast is only meaningful between opaque colours. Compose the '
      'translucent one against what is really behind it first.',
    );
  }
  final double a = relativeLuminance(foreground);
  final double b = relativeLuminance(background);
  final double lighter = math.max(a, b);
  final double darker = math.min(a, b);
  return (lighter + 0.05) / (darker + 0.05);
}

/// AA for body text.
bool meetsAA(Color foreground, Color background) =>
    contrastRatio(foreground, background) >= 4.5;

/// AA for large text, and the floor for focus indicators and other
/// non-text elements that must be distinguishable (Principle VI).
bool meetsAALarge(Color foreground, Color background) =>
    contrastRatio(foreground, background) >= 3.0;
