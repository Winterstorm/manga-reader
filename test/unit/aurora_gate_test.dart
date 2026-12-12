/// The Aurora gate over a synthetic corpus (feature 004, research R7,
/// contracts/aurora-treatment.md, Gate).
///
/// Real covers would be better and need a reachable source; these stand
/// in for the cases that break colour derivation: near-white, near-black,
/// saturated hues all round the wheel, two-hue splits and low-contrast
/// grey. The assertion is not that Aurora is accepted — it is that when it
/// is, every pairing reads everywhere behind it, and when it is not, the
/// tint is left exactly as it would have been.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/design/ambient/ambient_palette.dart';
import 'package:manga_reader/design/contrast.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/design/theme/treatments.dart';
import 'package:manga_reader/design/tokens/colour_tokens.dart';

/// Seeds that stand for covers. A scheme from a seed is what the
/// quantiser would hand on for a cover dominated by that colour.
List<(String, Color, Color?)> corpus() => <(String, Color, Color?)>[
      ('near white', const Color(0xFFF8F8F6), null),
      ('near black', const Color(0xFF070708), null),
      ('low-contrast grey', const Color(0xFF8A8A8C), null),
      for (int hue = 0; hue < 360; hue += 30)
        (
          'saturated hue $hue',
          HSVColor.fromAHSV(1, hue.toDouble(), 0.9, 0.9).toColor(),
          null,
        ),
      (
        'two-hue split red/cyan',
        const Color(0xFFE02020),
        const Color(0xFF20D0E0),
      ),
      (
        'two-hue split yellow/violet',
        const Color(0xFFF0D020),
        const Color(0xFF6020C0),
      ),
    ];

ColorScheme schemeFor(Color seed, Color? second, Brightness brightness) {
  final ColorScheme base =
      ColorScheme.fromSeed(seedColor: seed, brightness: brightness);
  if (second == null) {
    return base;
  }
  final ColorScheme other =
      ColorScheme.fromSeed(seedColor: second, brightness: brightness);
  return base.copyWith(tertiary: other.primary, secondary: other.secondary);
}

final AuroraGeometry geometry = AuroraGeometry(
  peakOpacity: AppTheme.composition.auroraPeakOpacity,
  translucency: Treatments.ambient.translucency,
);

void main() {
  for (final Brightness brightness in Brightness.values) {
    final ColourTokens neutral = AppTheme.neutralColours(brightness);

    group(brightness.name, () {
      for (final (String name, Color seed, Color? second) in corpus()) {
        test(name, () {
          final ColorScheme scheme = schemeFor(seed, second, brightness);
          final AmbientDecision withAurora =
              decideFromScheme(scheme, neutral, aurora: geometry);
          final AmbientDecision tintOnly = decideFromScheme(scheme, neutral);

          // A refused Aurora never changes the tint's own decision.
          expect(withAurora.accepted, tintOnly.accepted);
          for (final (String, Color, Color) pair in <(String, Color, Color)>[
            ('ground', withAurora.palette.ground, tintOnly.palette.ground),
            ('surface', withAurora.palette.surface, tintOnly.palette.surface),
            ('surfaceRaised', withAurora.palette.surfaceRaised,
                tintOnly.palette.surfaceRaised),
            ('surfaceSunken', withAurora.palette.surfaceSunken,
                tintOnly.palette.surfaceSunken),
          ]) {
            expect(pair.$2, pair.$3, reason: '${pair.$1} moved');
          }

          if (withAurora.auroraColours.isEmpty) {
            if (withAurora.accepted) {
              expect(withAurora.failures, isNotEmpty);
              expect(
                withAurora.failures,
                everyElement(startsWith('aurora:')),
                reason: 'a refused Aurora must say why, apart from the tint',
              );
            }
            return;
          }

          // Accepted: independently sample the backdrop — every stack of
          // fields, at a grid of opacities up to the peak — and check
          // every pairing at every sample.
          final List<Color> colours = withAurora.auroraColours;
          final ColourTokens palette = withAurora.palette;
          for (int mask = 1; mask < 1 << colours.length; mask++) {
            for (double step = 0.25; step <= 1.0; step += 0.25) {
              Color point = palette.ground;
              for (int i = 0; i < colours.length; i++) {
                if (mask & (1 << i) != 0) {
                  point = Color.alphaBlend(
                    colours[i]
                        .withValues(alpha: geometry.peakOpacity * step),
                    point,
                  );
                }
              }
              Color over(Color c) => Color.alphaBlend(
                  c.withValues(alpha: 1 - geometry.translucency), point);
              final ColourTokens sample = palette.copyWith(
                ground: point,
                surface: over(palette.surface),
                surfaceRaised: over(palette.surfaceRaised),
                surfaceSunken: over(palette.surfaceSunken),
              );
              for (final pairing in sample.verifiablePairings) {
                expect(
                  contrastRatio(pairing.foreground, pairing.background),
                  greaterThanOrEqualTo(pairing.large ? 3.0 : 4.5),
                  reason: '${pairing.name}, fields $mask at $step',
                );
              }
            }
          }
        });
      }
    });
  }

  test('the corpus is not refused wholesale', () {
    // A gate that refuses everything passes every test above and ships a
    // feature nobody can see. Some of the corpus must get through.
    int accepted = 0;
    for (final Brightness brightness in Brightness.values) {
      for (final (String _, Color seed, Color? second) in corpus()) {
        final AmbientDecision d = decideFromScheme(
          schemeFor(seed, second, brightness),
          AppTheme.neutralColours(brightness),
          aurora: geometry,
        );
        if (d.auroraColours.isNotEmpty) {
          accepted++;
        }
      }
    }
    debugPrint('Aurora accepted for $accepted of ${corpus().length * 2}');
    expect(accepted, greaterThan(0));
  });
}
