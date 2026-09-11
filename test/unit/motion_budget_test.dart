/// The motion budgets, checked rather than documented.
///
/// No micro-interaction over 300 ms and no transition over 500 ms. Past
/// those, movement stops reading as responsiveness and starts reading as
/// waiting — and the number that crosses the line is always one somebody
/// nudged for a good reason on a fast machine.
///
/// The budgets are asserted against the tokens themselves and against
/// what the factory resolves for each role, because a token inside budget
/// is worth nothing if a role multiplies it.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/design/motion/motion.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/design/theme/treatments.dart';
import 'package:manga_reader/design/tokens/motion_tokens.dart';

void main() {
  final MotionTokens tokens =
      AppTheme.build(brightness: Brightness.dark).extension<MotionTokens>()!;

  test('micro-interaction durations stay inside 300 ms', () {
    for (final Duration d in <Duration>[
      tokens.instant,
      tokens.quick,
      tokens.settle,
    ]) {
      expect(d, lessThanOrEqualTo(MotionTokens.microInteractionCeiling));
    }
  });

  test('transition durations stay inside 500 ms', () {
    expect(tokens.travel, lessThanOrEqualTo(MotionTokens.transitionCeiling));
  });

  testWidgets('no role resolves past its own ceiling',
      (WidgetTester tester) async {
    late BuildContext captured;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.build(brightness: Brightness.dark),
      home: Builder(builder: (BuildContext context) {
        captured = context;
        return const SizedBox.shrink();
      }),
    ));

    for (final MotionRole role in MotionRole.values) {
      final MotionSpec spec = MotionSpec.of(captured, role);
      // origin is the only role that crosses a screen, and the only one
      // allowed the transition ceiling rather than the interaction one.
      final Duration ceiling = role == MotionRole.origin
          ? MotionTokens.transitionCeiling
          : MotionTokens.microInteractionCeiling;
      expect(
        spec.duration,
        lessThanOrEqualTo(ceiling),
        reason: '$role resolved to ${spec.duration.inMilliseconds} ms',
      );
    }
  });

  testWidgets('the neutral treatment removes travel and keeps duration',
      (WidgetTester tester) async {
    // Still is not broken. Neutral drops amplitude so nothing slides, and
    // leaves the durations so crossfades still read as changes rather
    // than as glitches.
    late BuildContext captured;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.build(
        brightness: Brightness.dark,
        treatments: Treatments.neutral,
      ),
      home: Builder(builder: (BuildContext context) {
        captured = context;
        return const SizedBox.shrink();
      }),
    ));

    final MotionSpec spec = MotionSpec.of(captured, MotionRole.continuity);
    expect(spec.amplitude, 0);
    expect(spec.duration, greaterThan(Duration.zero));
    expect(spec.isInstant, isFalse);
  });

  testWidgets('reduced motion collapses duration as well as travel',
      (WidgetTester tester) async {
    late BuildContext captured;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.build(brightness: Brightness.dark),
      home: MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: Builder(builder: (BuildContext context) {
          captured = context;
          return const SizedBox.shrink();
        }),
      ),
    ));

    for (final MotionRole role in MotionRole.values) {
      final MotionSpec spec = MotionSpec.of(captured, role);
      expect(spec.duration, Duration.zero, reason: '$role still animates');
      expect(spec.amplitude, 0);
      expect(spec.isInstant, isTrue);
    }
  });
}
