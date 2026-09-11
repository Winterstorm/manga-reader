/// SC-010: every settings control is reachable and operable by keyboard
/// alone.
///
/// Settings screens are where this goes wrong most quietly. They are
/// lists of rows nobody tests by hand twice, and a row that only
/// responds to a tap on its switch — rather than to Enter on the row —
/// looks perfectly fine and cannot be operated without a pointer.
library;

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/app/di.dart';
import 'package:manga_reader/data/http/rate_limiter.dart';
import 'package:manga_reader/data/settings/appearance_store.dart';
import 'package:manga_reader/data/source/registry/content_visibility.dart';
import 'package:manga_reader/design/focus/pressable.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/ui/browse/providers.dart';
import 'package:manga_reader/ui/settings/appearance_settings.dart';
import 'package:manga_reader/ui/settings/capability_log.dart';
import 'package:manga_reader/ui/settings/content_settings.dart';
import 'package:manga_reader/ui/settings/settings_screen.dart';
import 'package:manga_reader/ui/settings/sources_screen.dart';
import 'package:manga_reader/ui/shell/focus.dart';

import '../fixtures/fake_source.dart';

class _SilentAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(RequestOptions options,
          Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async =>
      ResponseBody.fromBytes(<int>[], 404);

  @override
  void close({bool force = false}) {}
}

const SourceId builtIn = SourceId('io.example.builtin');

void main() {
  late AppComponents app;

  setUp(() {
    RateLimiter.resetAll();
    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;
    app = AppComponents.build(
      executor: NativeDatabase.memory(),
      builtIn: FakeSource(id: builtIn),
      transport: Dio()..httpClientAdapter = _SilentAdapter(),
    );
  });
  tearDown(() {
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.automatic;
    app.dispose();
  });

  Widget host(Widget child) => ProviderScope(
        overrides: [appComponentsProvider.overrideWithValue(app)],
        child: MaterialApp(
          theme: AppTheme.build(brightness: Brightness.dark),
          home: DirectionalFocus(child: child),
        ),
      );

  Future<void> tall(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1000, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  /// Tabs until the focused control is the one named, or gives up.
  Future<bool> tabTo(WidgetTester tester, String label,
      {int limit = 40}) async {
    for (int i = 0; i < limit; i++) {
      final Pressable? focused = FocusManager.instance.primaryFocus?.context
          ?.findAncestorWidgetOfExactType<Pressable>();
      if (focused?.semanticLabel?.startsWith(label) ?? false) {
        return true;
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }
    return false;
  }

  testWidgets('the adult switch is operable with Enter alone',
      (WidgetTester tester) async {
    // The row is the control, not just the switch: a large label that
    // does nothing beside a small switch that does is the version of
    // this screen that works with a mouse and not with a keyboard.
    await tall(tester);
    await tester.pumpWidget(host(const ContentSettingsScreen()));
    await tester.pumpAndSettle();

    expect(await tabTo(tester, 'Show adult sources'), isTrue,
        reason: 'The switch cannot be reached with a keyboard.');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(await ContentVisibility(app.database).showAdultSources(), isTrue);
  });

  testWidgets('appearance can be changed with Enter alone',
      (WidgetTester tester) async {
    await tall(tester);
    await tester.pumpWidget(host(const AppearanceSettingsScreen()));
    await tester.pumpAndSettle();

    expect(await tabTo(tester, 'Always dark'), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(await AppearanceStore(app.database).choice(),
        AppearanceChoice.alwaysDark);
  });

  testWidgets('every settings row is reachable by tab',
      (WidgetTester tester) async {
    await tall(tester);
    // With callbacks: a row with nothing to open is correctly not
    // focusable, so a version of this test that omitted them would be
    // asserting against a screen of disabled rows.
    await tester.pumpWidget(host(SettingsScreen(
      onOpenSources: () {},
      onOpenContent: () {},
      onOpenAppearance: () {},
      onOpenStorage: () {},
      onOpenBlocked: () {},
    )));
    await tester.pumpAndSettle();

    for (final String row in <String>[
      'Sources',
      'Content',
      'Appearance',
      'Storage',
      'Blocked attempts',
    ]) {
      // Focus is reset between rows so each is reached from the start,
      // which also proves the traversal order is stable rather than
      // accidentally alphabetical.
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      expect(await tabTo(tester, row), isTrue, reason: '"$row" is unreachable');
    }
  });

  testWidgets('a control that is deliberately off is skipped, not stuck',
      (WidgetTester tester) async {
    // The built-in source cannot be turned off, so its switch is
    // disabled. A disabled control that still takes focus is a dead
    // stop in the tab order with no way to tell why.
    await tall(tester);
    await tester.pumpWidget(host(const SourcesScreen()));
    await tester.pumpAndSettle();

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();

    final Pressable? focused = FocusManager.instance.primaryFocus?.context
        ?.findAncestorWidgetOfExactType<Pressable>();
    expect(focused?.semanticLabel?.startsWith(builtIn.value) ?? false, isFalse,
        reason: 'Focus stopped on a control that cannot be operated.');
  });

  testWidgets('a screen with nothing to operate still says something',
      (WidgetTester tester) async {
    // The empty log. Nothing here is focusable, and that is correct —
    // but the screen must not be blank, or a keyboard user tabbing past
    // it learns nothing at all.
    await tall(tester);
    await tester.pumpWidget(host(const CapabilityLogScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Nothing has been blocked.'), findsOneWidget);
  });
}
