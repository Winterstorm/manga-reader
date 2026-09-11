/// SC-004 and SC-007: the app holds its frame budget, and shows its
/// first shelf inside a second.
///
/// **This has not been run on the device that matters.** The budgets
/// are per Principle IV measured against a real low-end Android phone,
/// and the only Android available here is an emulator on a development
/// machine — which is faster than the target in some ways and much
/// slower in others, and representative of neither. Numbers from it are
/// worth having as a regression signal and are worth nothing as a
/// verdict.
///
/// It also has to run in profile mode, which `flutter test` cannot do.
/// A debug build carries assertions, an unoptimised tree and no AOT: on
/// this project's Android emulator the cold start measured 4179 ms in
/// debug against a 1000 ms budget, which says nothing about the app and
/// everything about the build. So in debug the numbers are printed and
/// **not** asserted — a budget that fails for the wrong reason is a
/// budget somebody eventually relaxes for the wrong reason.
///
///     flutter drive \
///       --driver=test_driver/integration_test.dart \
///       --target=integration_test/frame_budget_test.dart \
///       --profile -d <device>
///
/// So this file is the harness, ready to run, with the verdict pending
/// a real device. Saying that plainly is better than reporting an
/// emulator number as if it settled the question.
library;

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Title;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:manga_reader/app/app.dart';
import 'package:manga_reader/app/di.dart';
import 'package:manga_reader/dev/demo_source.dart';
import 'package:manga_reader/dev/demo_transport.dart';
import 'package:manga_reader/ui/browse/cover_tile.dart';
import 'package:manga_reader/ui/browse/providers.dart';

/// The shell's half of the constitution's 2000 ms cold start.
const Duration firstShelfBudget = Duration(milliseconds: 1000);

void main() {
  final IntegrationTestWidgetsFlutterBinding binding =
      IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  AppComponents build() => AppComponents.build(
        executor: NativeDatabase.memory(),
        builtIn: DemoSource(latency: Duration.zero),
        transport: Dio()..httpClientAdapter = DemoTransport(),
      );

  testWidgets('the first shelf is on screen inside the budget',
      (WidgetTester tester) async {
    final AppComponents app = build();
    addTearDown(app.dispose);

    final Stopwatch clock = Stopwatch()..start();
    await tester.pumpWidget(ProviderScope(
      overrides: [appComponentsProvider.overrideWithValue(app)],
      child: MangaReaderApp(components: app),
    ));
    await tester.pumpAndSettle();
    clock.stop();

    expect(find.byType(CoverTile), findsAtLeastNWidgets(1));
    // ignore: avoid_print
    print('first shelf: ${clock.elapsedMilliseconds} ms '
        '(budget ${firstShelfBudget.inMilliseconds} ms) '
        '${kDebugMode ? '— DEBUG BUILD, not a verdict' : ''}');
    if (!kDebugMode) {
      expect(clock.elapsed, lessThan(firstShelfBudget));
    }
  });

  testWidgets('scrolling and navigating hold the frame budget',
      (WidgetTester tester) async {
    final AppComponents app = build();
    addTearDown(app.dispose);

    await tester.pumpWidget(ProviderScope(
      overrides: [appComponentsProvider.overrideWithValue(app)],
      child: MangaReaderApp(components: app),
    ));
    await tester.pumpAndSettle();

    // Scripted rather than random: a repeatable path is what makes two
    // runs comparable, and comparing runs is the whole point.
    Future<void> script() async {
      for (int i = 0; i < 3; i++) {
        await tester.fling(
          find.byType(CoverTile).first,
          const Offset(-400, 0),
          1200,
        );
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byType(CoverTile).first);
      await tester.pumpAndSettle();
      for (int i = 0; i < 3; i++) {
        await tester.fling(
          find.byType(Scrollable).last,
          const Offset(0, -600),
          1600,
        );
        await tester.pumpAndSettle();
      }
    }

    // watchPerformance needs a VM service connection, which only
    // `flutter drive` provides. Under plain `flutter test` the script
    // still runs unmeasured — which proves the path does not throw, and
    // is honest about proving nothing else.
    if (kDebugMode) {
      await script();
      return;
    }
    await binding.watchPerformance(
      script,
      reportKey: 'browse_scroll_and_open',
    );
  });
}
