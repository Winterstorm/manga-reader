/// The direction is data, and turning it off must leave a coherent screen
/// rather than a broken one (FR-003b). This is the first half of SC-003a;
/// the other half is the golden images in Phase 8.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/design/theme/treatments.dart';
import 'package:manga_reader/design/tokens/colour_tokens.dart';
import 'package:manga_reader/design/tokens/layout_tokens.dart';
import 'package:manga_reader/design/tokens/motion_tokens.dart';

void main() {
  for (final Brightness brightness in Brightness.values) {
    group('${brightness.name} theme', () {
      test('resolves every token family under the chosen direction', () {
        final ThemeData theme = AppTheme.build(brightness: brightness);
        expect(theme.extension<ColourTokens>(), isNotNull);
        expect(theme.extension<MotionTokens>(), isNotNull);
        expect(theme.extension<ElevationTokens>(), isNotNull);
      });

      test('resolves every token family with all treatments neutral', () {
        // Neutral is a complete configuration, not a degraded one.
        final ThemeData theme = AppTheme.build(
          brightness: brightness,
          treatments: Treatments.neutral,
        );
        expect(theme.extension<ColourTokens>(), isNotNull);
        expect(theme.extension<MotionTokens>()!.amplitude, 0);
        expect(theme.extension<ElevationTokens>()!.model, ShadowModel.flat);
      });

      test('neutral still has a readable ground and a real palette', () {
        // The failure this guards against is a neutral configuration that
        // resolves but renders an invisible screen — treatments gone and
        // nothing left underneath them.
        final ThemeData theme = AppTheme.build(
          brightness: brightness,
          treatments: Treatments.neutral,
        );
        final ColourTokens colours = theme.extension<ColourTokens>()!;
        expect(colours.ground.a, 1.0);
        expect(colours.onGround, isNot(colours.ground));
        expect(theme.scaffoldBackgroundColor, colours.ground);
      });
    });
  }

  test('the neutral configuration reports itself as neutral', () {
    expect(Treatments.neutral.isNeutral, isTrue);
    expect(Treatments.ambient.isNeutral, isFalse);
  });

  test('reduced motion overrides whatever the direction asked for', () {
    expect(Treatments.ambient.withoutMotion().motionAmplitude, 0);
    expect(Treatments.ambient.withoutMotion().ambientTint, 1,
        reason: 'reduced motion removes movement, not colour');
  });

  test('token families interpolate, which is what ambient theming needs', () {
    final ColourTokens a =
        AppTheme.build(brightness: Brightness.dark).extension<ColourTokens>()!;
    final ColourTokens b =
        AppTheme.build(brightness: Brightness.light).extension<ColourTokens>()!;
    final ColourTokens half = a.lerp(b, 0.5);
    expect(half.ground, isNot(a.ground));
    expect(half.ground, isNot(b.ground));
  });
}
