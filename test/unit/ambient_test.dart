/// The ambient gate (FR-003c).
///
/// The direction tints the interface from what is in focus. This tests the
/// rule that makes that safe: a tint that cannot be read on is discarded
/// whole, and the neutral palette is used instead. The direction yields to
/// the principle, never the other way round.
///
/// The corpus is the awkward cases on purpose — near-white, near-black, one
/// saturated hue, and a muddy average — because those are what break naive
/// derivation, and a corpus of pleasant covers would prove nothing.
library;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/design/ambient/ambient_palette.dart';
import 'package:manga_reader/design/contrast.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/design/tokens/colour_tokens.dart';

/// A one-colour image, which is enough: what is under test is the gate, not
/// the quantiser, and the quantiser belongs to the SDK.
Future<ui.Image> solid(Color colour) async {
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  ui.Canvas(recorder)
      .drawRect(const Rect.fromLTWH(0, 0, 8, 8), ui.Paint()..color = colour);
  return recorder.endRecording().toImage(8, 8);
}

void main() {
  late ColourTokens neutral;

  setUp(() {
    neutral =
        AppTheme.build(brightness: Brightness.dark).extension<ColourTokens>()!;
  });

  group('the gate', () {
    test('a candidate whose text would be unreadable is refused whole', () {
      // Not softened, not partially applied: refused. A palette that fails
      // one pairing is discarded entirely, because the alternative is a
      // screen that is legible in most places.
      final AmbientCandidate candidate = AmbientCandidate(
        palette: neutral.copyWith(
          surface: const Color(0xFF8A8A8A),
          onSurface: const Color(0xFF909090),
        ),
        seed: const Color(0xFF8A8A8A),
      );
      final AmbientDecision decision = gateCandidate(candidate, neutral);
      expect(decision.accepted, isFalse);
      expect(decision.palette, same(neutral));
      expect(decision.failures, isNotEmpty);
    });

    test('a legible candidate is accepted', () {
      final AmbientCandidate candidate = AmbientCandidate(
        palette: neutral.copyWith(surface: const Color(0xFF1B2430)),
        seed: const Color(0xFF1B2430),
      );
      final AmbientDecision decision = gateCandidate(candidate, neutral);
      expect(decision.accepted, isTrue);
      expect(decision.palette.surface, const Color(0xFF1B2430));
    });

    test('a refusal records what failed, rather than failing silently', () {
      // A systematic problem with derivation looks different from three
      // awkward covers, and only a record can tell them apart.
      final AmbientCandidate candidate = AmbientCandidate(
        palette: neutral.copyWith(
          surface: const Color(0xFFF0F0F0),
          onSurface: const Color(0xFFFFFFFF),
        ),
        seed: const Color(0xFFF0F0F0),
      );
      final AmbientDecision decision = gateCandidate(candidate, neutral);
      expect(decision.failures.first, contains('onSurface/surface'));
    });

    test('every accepted palette satisfies the same check tokens do', () {
      final AmbientCandidate candidate = AmbientCandidate(
        palette: neutral.copyWith(surface: const Color(0xFF24202E)),
        seed: const Color(0xFF24202E),
      );
      final AmbientDecision decision = gateCandidate(candidate, neutral);
      expect(decision.accepted, isTrue);
      for (final pairing in decision.palette.verifiablePairings) {
        expect(
          contrastRatio(pairing.foreground, pairing.background),
          greaterThanOrEqualTo(pairing.large ? 3.0 : 4.5),
        );
      }
    });
  });

  group('the awkward corpus', () {
    for (final (String name, Color colour) in <(String, Color)>[
      ('near-white', Color(0xFFF6F4F1)),
      ('near-black', Color(0xFF0A0A0C)),
      ('one saturated hue', Color(0xFFE01B24)),
      ('muddy average', Color(0xFF6B6255)),
    ]) {
      testWidgets('$name yields either a legible tint or the neutral palette',
          (WidgetTester tester) async {
        final ui.Image image = await solid(colour);
        addTearDown(image.dispose);

        // runAsync, because the SDK's quantiser awaits a real image stream
        // and the test binding's fake clock never pumps it. Awaiting it
        // directly deadlocks — which is exactly what the first version of
        // this test did, for five minutes, before timing out.
        final AmbientDecision decision = (await tester.runAsync(
          () => deriveAmbient(
            image: image,
            neutral: neutral,
            brightness: Brightness.dark,
          ),
        ))!;

        // Both outcomes are correct. What is forbidden is a third: an
        // accepted palette that cannot be read.
        for (final pairing in decision.palette.verifiablePairings) {
          expect(
            contrastRatio(pairing.foreground, pairing.background),
            greaterThanOrEqualTo(pairing.large ? 3.0 : 4.5),
            reason: '$name produced an illegible accepted palette: '
                '${pairing.name}',
          );
        }
      });
    }
  });

  test('an image that yields nothing usable falls back rather than throwing',
      () async {
    // No image means no stream to pump, so this one needs no escape hatch.
    final AmbientDecision decision = await deriveAmbient(
      image: null,
      neutral: neutral,
      brightness: Brightness.dark,
    );
    expect(decision.accepted, isFalse);
    expect(decision.palette, same(neutral));
  });
}
