/// FR-004: every pairing that can put a foreground on a surface meets AA,
/// in both themes, verified rather than inspected.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/design/contrast.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/design/theme/treatments.dart';
import 'package:manga_reader/design/tokens/colour_tokens.dart';

void main() {
  for (final Brightness brightness in Brightness.values) {
    for (final (String label, Treatments treatments) in <(String, Treatments)>[
      ('chosen direction', Treatments.ambient),
      ('neutral', Treatments.neutral),
    ]) {
      group('${brightness.name}, $label', () {
        final ColourTokens colours =
            AppTheme.build(brightness: brightness, treatments: treatments)
                .extension<ColourTokens>()!;

        for (final pairing in colours.verifiablePairings) {
          test('${pairing.name} meets AA', () {
            final double ratio =
                contrastRatio(pairing.foreground, pairing.background);
            final double floor = pairing.large ? 3.0 : 4.5;
            expect(
              ratio,
              greaterThanOrEqualTo(floor),
              reason: '${pairing.name} is ${ratio.toStringAsFixed(2)}:1, '
                  'below the $floor floor. Change the palette, not the floor.',
            );
          });
        }
      });
    }
  }

  test('the pairing list covers every colour role', () {
    // A role added without its pairings is a role nobody checks. This keeps
    // the list honest by construction rather than by remembering.
    final ColourTokens colours = AppTheme.build(brightness: Brightness.dark)
        .extension<ColourTokens>()!;
    final Set<Color> covered = <Color>{
      for (final p in colours.verifiablePairings) ...<Color>[
        p.foreground,
        p.background,
      ],
    };
    for (final (String name, Color colour) in <(String, Color)>[
      ('ground', colours.ground),
      ('surface', colours.surface),
      ('surfaceRaised', colours.surfaceRaised),
      ('surfaceSunken', colours.surfaceSunken),
      ('onGround', colours.onGround),
      ('onSurface', colours.onSurface),
      ('onSurfaceMuted', colours.onSurfaceMuted),
      ('accent', colours.accent),
      ('onAccent', colours.onAccent),
      ('focus', colours.focus),
      ('outlineStrong', colours.outlineStrong),
      ('danger', colours.danger),
      ('onDanger', colours.onDanger),
    ]) {
      expect(covered, contains(colour), reason: '$name is never verified');
    }
  });
}
