/// The Aurora backdrop (feature 004, contracts/aurora-treatment.md,
/// Painting).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/design/ambient/ambient_palette.dart';
import 'package:manga_reader/design/motion/motion.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/design/theme/treatments.dart';
import 'package:manga_reader/ui/ambient/aurora_backdrop.dart';
import 'package:manga_reader/ui/ambient/providers.dart';
import 'package:manga_reader/ui/settings/providers.dart';

const List<Color> _one = <Color>[
  Color(0xFF203040),
  Color(0xFF302040),
  Color(0xFF204030),
];
const List<Color> _two = <Color>[
  Color(0xFF402020),
  Color(0xFF403020),
  Color(0xFF204040),
];

Widget _host(
  List<Color> colours, {
  bool enabled = true,
  bool reduced = false,
  Treatments treatments = Treatments.ambient,
}) =>
    MaterialApp(
      theme: AppTheme.build(
        brightness: Brightness.dark,
        treatments: treatments,
      ),
      home: Builder(
        builder: (BuildContext context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
          child: AuroraBackdrop(
            colours: colours,
            enabled: enabled,
            child: ListView(
              children: <Widget>[
                for (int i = 0; i < 40; i++)
                  SizedBox(height: 80, child: Text('Row $i')),
              ],
            ),
          ),
        ),
      ),
    );

Iterable<AuroraPainter> _painters(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.byType(CustomPaint))
    .map((CustomPaint p) => p.painter)
    .whereType<AuroraPainter>();

void main() {
  testWidgets('paints with colours and a strength', (WidgetTester tester) async {
    await tester.pumpWidget(_host(_one));
    expect(_painters(tester), hasLength(1));
    expect(_painters(tester).single.colours, _one);
  });

  testWidgets('paints nothing with no colours', (WidgetTester tester) async {
    await tester.pumpWidget(_host(const <Color>[]));
    expect(_painters(tester), isEmpty);
  });

  testWidgets('paints nothing when the user turned it off',
      (WidgetTester tester) async {
    await tester.pumpWidget(_host(_one, enabled: false));
    expect(_painters(tester), isEmpty);
  });

  testWidgets('paints nothing under the neutral treatment',
      (WidgetTester tester) async {
    await tester.pumpWidget(_host(_one, treatments: Treatments.neutral));
    expect(_painters(tester), isEmpty);
  });

  testWidgets('a new decision crossfades with motion on',
      (WidgetTester tester) async {
    await tester.pumpWidget(_host(_one));
    await tester.pumpWidget(_host(_two));
    await tester.pump(const Duration(milliseconds: 1));
    // Both the outgoing and the incoming light, mid-fade.
    expect(_painters(tester).map((AuroraPainter p) => p.colours),
        containsAll(<List<Color>>[_one, _two]));
    await tester.pump(const Duration(seconds: 1));
    expect(_painters(tester).single.colours, _two);
  });

  testWidgets('with reduced motion the change is immediate',
      (WidgetTester tester) async {
    await tester.pumpWidget(_host(_one, reduced: true));
    await tester.pumpWidget(_host(_two, reduced: true));
    await tester.pump();
    expect(_painters(tester).single.colours, _two);
  });

  testWidgets('it never animates while idle', (WidgetTester tester) async {
    await tester.pumpWidget(_host(_one));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.hasRunningAnimations, isFalse);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('it sits in its own repaint boundary and does not scroll',
      (WidgetTester tester) async {
    await tester.pumpWidget(_host(_one));
    final Finder painter = find.byWidgetPredicate(
        (Widget w) => w is CustomPaint && w.painter is AuroraPainter);
    expect(
      find.ancestor(of: painter, matching: find.byType(RepaintBoundary)),
      findsWidgets,
    );
    expect(find.ancestor(of: painter, matching: find.byType(Crossfade)),
        findsOneWidget);
    expect(
      find.ancestor(of: painter, matching: find.byType(Scrollable)),
      findsNothing,
      reason: 'the light must stay put while the content moves',
    );

    final Rect before = tester.getRect(painter);
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pump();
    expect(tester.getRect(painter), before);
  });

  group('following the ambient decision and the switch', () {
    Widget scoped({required bool enabled}) => ProviderScope(
          overrides: [
            ambientPaletteProvider.overrideWith(
              (Ref ref, Brightness b) async => AmbientDecision(
                palette: AppTheme.neutralColours(b),
                accepted: true,
                failures: const <String>[],
                auroraColours: _one,
              ),
            ),
            auroraEnabledProvider.overrideWith((Ref ref) async => enabled),
          ],
          child: MaterialApp(
            theme: AppTheme.build(brightness: Brightness.dark),
            home: const AmbientAurora(child: SizedBox.expand()),
          ),
        );

    testWidgets('draws the decision\'s colours', (WidgetTester tester) async {
      await tester.pumpWidget(scoped(enabled: true));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(_painters(tester).single.colours, _one);
    });

    testWidgets('turned off in settings, it is gone',
        (WidgetTester tester) async {
      await tester.pumpWidget(scoped(enabled: false));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(_painters(tester), isEmpty);
    });
  });
}
