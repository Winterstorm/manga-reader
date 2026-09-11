/// Things that change while the app is running (spec Edge Cases).
///
/// Both cases here are the same shape: a setting changes mid-flight, and
/// the app must *settle* rather than strand. Stranding is the specific
/// failure — an element left half-faded, half-moved, or holding a colour
/// from a theme that no longer exists — and it happens because the
/// obvious implementation reads the setting once, at the start.
///
/// Someone switching to dark mode at dusk, or turning reduced motion on
/// because the app made them queasy, is the person most likely to hit
/// this and the least likely to be forgiving about it.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/design/motion/motion.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/design/tokens/colour_tokens.dart';
import 'package:manga_reader/ui/states/state_renderers.dart';

class _Harness extends StatefulWidget {
  const _Harness({required this.child});

  final Widget child;

  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> {
  Brightness brightness = Brightness.dark;
  bool reduced = false;

  /// The harness's own API. Calling `setState` from a test reaches into
  /// a protected member and reads as if the test were the widget.
  void switchTo({Brightness? brightness, bool? reduced}) {
    setState(() {
      this.brightness = brightness ?? this.brightness;
      this.reduced = reduced ?? this.reduced;
    });
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        theme: AppTheme.build(brightness: brightness),
        home: Builder(
          builder: (BuildContext context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
            child: Scaffold(body: widget.child),
          ),
        ),
      );
}

void main() {
  testWidgets('the system theme changing mid-animation settles',
      (WidgetTester tester) async {
    await tester.pumpWidget(const _Harness(
      child: Center(
        child: ContentArrival(child: Text('Arriving')),
      ),
    ));
    // One frame in: the arrival is under way.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));

    final _HarnessState state =
        tester.state<_HarnessState>(find.byType(_Harness));
    state.switchTo(brightness: Brightness.light);
    await tester.pumpAndSettle();

    // Settled: fully arrived, and wearing the new theme rather than a
    // colour from the old one.
    for (final AnimatedOpacity o
        in tester.widgetList<AnimatedOpacity>(find.byType(AnimatedOpacity))) {
      expect(o.opacity, 1);
    }
    final ColourTokens light = AppTheme.neutralColours(Brightness.light);
    expect(
      Theme.of(tester.element(find.text('Arriving')))
          .extension<ColourTokens>()!
          .ground,
      light.ground,
    );
  });

  testWidgets('reduced motion switched on mid-flight lands, not strands',
      (WidgetTester tester) async {
    // The stranding case in its purest form. An arrival that starts at
    // zero opacity and has its duration cut to nothing halfway must end
    // up visible. Getting this wrong leaves the element permanently
    // invisible — the app has not become still, it has become empty.
    await tester.pumpWidget(const _Harness(
      child: Center(
        child: ContentArrival(child: Text('Arriving')),
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));

    final _HarnessState state =
        tester.state<_HarnessState>(find.byType(_Harness));
    state.switchTo(reduced: true);
    await tester.pump();
    await tester.pump();

    expect(find.text('Arriving'), findsOneWidget);
    for (final AnimatedOpacity o
        in tester.widgetList<AnimatedOpacity>(find.byType(AnimatedOpacity))) {
      expect(o.opacity, 1,
          reason: 'Turning motion off left the content invisible.');
    }
    for (final AnimatedSlide s
        in tester.widgetList<AnimatedSlide>(find.byType(AnimatedSlide))) {
      expect(s.offset, Offset.zero);
    }
  });

  testWidgets('reduced motion stops a pulse rather than freezing it',
      (WidgetTester tester) async {
    await tester.pumpWidget(const _Harness(
      child: Center(
        child: ContentPlaceholder(width: 100, height: 100),
      ),
    ));
    await tester.pump();
    expect(
      find.descendant(
        of: find.byType(ContentPlaceholder),
        matching: find.byType(FadeTransition),
      ),
      findsOneWidget,
    );

    final _HarnessState state =
        tester.state<_HarnessState>(find.byType(_Harness));
    state.switchTo(reduced: true);
    await tester.pumpAndSettle();

    expect(find.byType(ContentPlaceholder), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(ContentPlaceholder),
        matching: find.byType(FadeTransition),
      ),
      findsNothing,
      reason: 'A pulse left mid-fade is a placeholder stuck at 60%.',
    );
  });

  testWidgets('turning motion back on does not leave the app still',
      (WidgetTester tester) async {
    // The other direction, which is easy to forget: the factory has to
    // re-read the setting, not latch it at first build.
    await tester.pumpWidget(const _Harness(
      child: Center(
        child: ContentPlaceholder(width: 100, height: 100),
      ),
    ));
    final _HarnessState state =
        tester.state<_HarnessState>(find.byType(_Harness));

    state.switchTo(reduced: true);
    await tester.pumpAndSettle();
    state.switchTo(reduced: false);
    await tester.pump();

    expect(
      find.descendant(
        of: find.byType(ContentPlaceholder),
        matching: find.byType(FadeTransition),
      ),
      findsOneWidget,
    );
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets('a spec resolved under reduced motion is instant',
      (WidgetTester tester) async {
    late BuildContext captured;
    await tester.pumpWidget(_Harness(
      child: Builder(builder: (BuildContext context) {
        captured = context;
        return const SizedBox.shrink();
      }),
    ));

    expect(MotionSpec.of(captured, MotionRole.progress).isInstant, isFalse);

    final _HarnessState state =
        tester.state<_HarnessState>(find.byType(_Harness));
    state.switchTo(reduced: true);
    await tester.pump();

    expect(MotionSpec.of(captured, MotionRole.progress).isInstant, isTrue);
  });
}
