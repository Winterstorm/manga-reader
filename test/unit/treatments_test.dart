/// The direction is data, and turning it off must leave a coherent screen
/// rather than a broken one (FR-003b). This is the first half of SC-003a;
/// the other half is the golden images in Phase 8.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/design/theme/treatments.dart';
import 'package:manga_reader/design/tokens/colour_tokens.dart';
import 'package:manga_reader/design/tokens/composition_tokens.dart';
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
    final Treatments tinted = Treatments.ambient.copyWith(ambientTint: 1);
    expect(tinted.withoutMotion().ambientTint, 1,
        reason: 'reduced motion removes movement, not colour');
    expect(Treatments.ambient.withoutMotion().aurora, 1);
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

  group('Aurora (feature 004)', () {
    test('ambient turns it on and neutral turns it off', () {
      expect(Treatments.ambient.aurora, 1);
      expect(Treatments.neutral.aurora, 0);
    });

    test('neutral means no Aurora too', () {
      expect(Treatments.neutral.copyWith(aurora: 1).isNeutral, isFalse);
    });

    test('copyWith carries it, and reduced motion leaves it alone', () {
      expect(Treatments.ambient.copyWith(aurora: 0.5).aurora, 0.5);
      expect(Treatments.ambient.copyWith(translucency: 0).aurora, 1);
      expect(Treatments.ambient.withoutMotion().aurora, 1,
          reason: 'reduced motion removes movement, not colour');
    });

    test('the theme carries the treatment into the composition tokens', () {
      CompositionTokens of(Treatments t) => AppTheme.build(
            brightness: Brightness.dark,
            treatments: t,
          ).extension<CompositionTokens>()!;
      expect(of(Treatments.ambient).auroraStrength, 1);
      expect(of(Treatments.neutral).auroraStrength, 0);
    });
  });
}
