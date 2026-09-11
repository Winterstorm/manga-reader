/// FR-018: you can see what is focused, and not only if you can see
/// colour.
///
/// Two claims, tested separately because they fail separately. The
/// indicator must differ from the unfocused state in **shape**, so that
/// a reader with a colour vision deficiency — or anyone looking at a
/// phone in sunlight — still knows where they are. And it must meet the
/// 3:1 ratio that makes it visible at all.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/design/contrast.dart';
import 'package:manga_reader/design/focus/focus_ring.dart';
import 'package:manga_reader/design/focus/pressable.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/design/tokens/colour_tokens.dart';
import 'package:manga_reader/design/tokens/density_tokens.dart';

Widget host(Widget child, {Brightness brightness = Brightness.dark}) =>
    MaterialApp(
      theme: AppTheme.build(brightness: brightness),
      home: Scaffold(body: Center(child: child)),
    );

void main() {
  setUp(() {
    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;
  });
  tearDown(() {
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.automatic;
  });

  testWidgets('an unfocused control draws no ring',
      (WidgetTester tester) async {
    await tester.pumpWidget(host(
      Pressable(
        onPressed: () {},
        semanticLabel: 'Act',
        builder: (BuildContext context, bool highlighted) =>
            const SizedBox.square(dimension: 44),
      ),
    ));

    final FocusRing ring = tester.widget<FocusRing>(find.byType(FocusRing));
    expect(ring.visible, isFalse);
  });

  testWidgets('a focused control draws one', (WidgetTester tester) async {
    await tester.pumpWidget(host(
      Pressable(
        onPressed: () {},
        autofocus: true,
        semanticLabel: 'Act',
        builder: (BuildContext context, bool highlighted) =>
            const SizedBox.square(dimension: 44),
      ),
    ));
    await tester.pump();

    expect(tester.widget<FocusRing>(find.byType(FocusRing)).visible, isTrue);
  });

  testWidgets('the indicator changes the silhouette, not only the colour',
      (WidgetTester tester) async {
    // The substance of FR-018. A ring that merely recoloured an existing
    // edge would occupy the same pixels, and this measures that it does
    // not: the ring stands off the control by the gap token, on every
    // side.
    await tester.pumpWidget(host(
      Pressable(
        onPressed: () {},
        autofocus: true,
        semanticLabel: 'Act',
        builder: (BuildContext context, bool highlighted) =>
            const SizedBox.square(dimension: 60),
      ),
    ));
    await tester.pump();

    final DensityTokens density = AppTheme.build(brightness: Brightness.dark)
        .extension<DensityTokens>()!;
    final Rect control = tester.getRect(find.byType(FocusableActionDetector));
    final Rect ring = tester.getRect(
      find.descendant(
        of: find.byType(FocusRing),
        matching: find.byType(DecoratedBox),
      ).last,
    );

    expect(ring.left, closeTo(control.left - density.focusRingGap, 0.01));
    expect(ring.top, closeTo(control.top - density.focusRingGap, 0.01));
    expect(ring.right, closeTo(control.right + density.focusRingGap, 0.01));
    expect(ring.bottom, closeTo(control.bottom + density.focusRingGap, 0.01));
    expect(density.focusRingGap, greaterThan(0));
  });

  testWidgets('the ring does not move or resize what it marks',
      (WidgetTester tester) async {
    // A focus indicator that reflows the page as focus travels is its
    // own kind of unusable: the thing you were aiming at moves as you
    // arrive at it.
    late Rect unfocused;
    await tester.pumpWidget(host(
      Pressable(
        onPressed: () {},
        semanticLabel: 'Act',
        builder: (BuildContext context, bool highlighted) =>
            const SizedBox.square(dimension: 60),
      ),
    ));
    unfocused = tester.getRect(find.byType(FocusableActionDetector));

    Focus.of(tester.element(find.byType(SizedBox).last)).requestFocus();
    await tester.pump();

    expect(tester.getRect(find.byType(FocusableActionDetector)), unfocused);
  });

  group('the indicator is visible enough to be an indicator', () {
    for (final Brightness brightness in Brightness.values) {
      test('focus meets 3:1 against every surface it sits on ($brightness)',
          () {
        // 3:1 is the floor for a non-text indicator. Checked against
        // each ground the ring can be drawn over, because a ring that
        // is legible on the ground and invisible on a raised panel is
        // invisible exactly where the controls are.
        final ColourTokens c = AppTheme.neutralColours(brightness);
        for (final MapEntry<String, Color> surface in <String, Color>{
          'ground': c.ground,
          'surface': c.surface,
          'surfaceRaised': c.surfaceRaised,
          'surfaceSunken': c.surfaceSunken,
        }.entries) {
          expect(
            contrastRatio(c.focus, surface.value),
            greaterThanOrEqualTo(3.0),
            reason: 'focus on ${surface.key} is too faint to find',
          );
        }
      });
    }
  });
}
