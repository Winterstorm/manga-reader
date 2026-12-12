/// The Aurora UI direction's colours, measured (feature 004, User Story 4,
/// FR-026, SC-009).
///
/// Three things can put text on a colour this direction introduces: the
/// brand gradient, a tag, and the backdrop behind everything. Each is
/// checked in light and dark, and the backdrop at its least favourable
/// point — every stack of its fields at peak opacity — by the same gate the
/// cover-derived Aurora used.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/design/ambient/ambient_palette.dart';
import 'package:manga_reader/design/contrast.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/design/theme/treatments.dart';
import 'package:manga_reader/design/tokens/brand_tokens.dart';
import 'package:manga_reader/design/tokens/colour_tokens.dart';

void main() {
  for (final Brightness brightness in Brightness.values) {
    group('${brightness.name} theme', () {
      final BrandTokens brand = AppTheme.brandFor(brightness);
      final ColourTokens palette = AppTheme.neutralColours(brightness);

      test('every brand pairing meets WCAG AA', () {
        final List<String> failures = <String>[
          for (final pairing in brand.verifiablePairings)
            if (contrastRatio(pairing.foreground, pairing.background) <
                (pairing.large ? 3.0 : 4.5))
              '${pairing.name} '
                  '${contrastRatio(pairing.foreground, pairing.background).toStringAsFixed(2)}:1',
        ];
        expect(failures, isEmpty);
      });

      test('the gradient has a stop to check and white text on every one', () {
        expect(brand.gradient, hasLength(greaterThanOrEqualTo(2)));
        for (final Color stop in brand.gradient) {
          expect(contrastRatio(brand.onGradient, stop),
              greaterThanOrEqualTo(4.5));
        }
      });

      test('every palette pairing reads over the backdrop at its worst', () {
        final List<String> failures = gateAurora(
          brand.backdrop,
          palette,
          AuroraGeometry(
            peakOpacity: AppTheme.composition.auroraPeakOpacity,
            translucency: Treatments.ambient.translucency,
          ),
        );
        expect(failures, isEmpty);
      });

      test('the wordmark reads as large text on the ground, everywhere '
          'behind it', () {
        final double peak = AppTheme.composition.auroraPeakOpacity;
        final List<String> failures = <String>[];
        final int stacks = 1 << brand.backdrop.length;
        for (int mask = 0; mask < stacks; mask++) {
          Color point = palette.ground;
          for (int i = 0; i < brand.backdrop.length; i++) {
            if (mask & (1 << i) != 0) {
              point = Color.alphaBlend(
                brand.backdrop[i].withValues(alpha: peak),
                point,
              );
            }
          }
          for (final Color stop in brand.wordmark) {
            final double ratio = contrastRatio(stop, point);
            if (ratio < 3) {
              failures.add('wordmark over fields $mask '
                  '${ratio.toStringAsFixed(2)}:1');
            }
          }
        }
        expect(failures, isEmpty);
      });

      test('the palette itself passes, before any backdrop', () {
        final List<String> failures = <String>[
          for (final pairing in palette.verifiablePairings)
            if (contrastRatio(pairing.foreground, pairing.background) <
                (pairing.large ? 3.0 : 4.5))
              pairing.name,
        ];
        expect(failures, isEmpty);
      });
    });
  }

  test('the chosen direction takes no colour from covers', () {
    expect(Treatments.ambient.ambientTint, 0);
    expect(Treatments.ambient.translucency, 0);
    expect(Treatments.ambient.aurora, 1);
  });
}
