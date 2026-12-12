/// The five controls feature 001 owns, finally reachable (T062).
///
/// All five existed, worked and were tested months before this screen.
/// They were also unreachable, which meant the app had a sandbox nobody
/// could inspect, a cache nobody could clear and a content setting
/// nobody could find. A capability that cannot be reached is a
/// capability that does not exist from where the reader stands.
library;

import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/app/di.dart';
import 'package:manga_reader/data/http/rate_limiter.dart';
import 'package:manga_reader/data/settings/appearance_store.dart';
import 'package:manga_reader/data/settings/aurora_store.dart';
import 'package:manga_reader/data/source/registry/content_visibility.dart';
import 'package:manga_reader/data/source/registry/source_registry.dart';
import 'package:manga_reader/data/source/registry/source_settings.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/engine/runtime/capability_log.dart';
import 'package:manga_reader/ui/browse/providers.dart';
import 'package:manga_reader/ui/settings/appearance_settings.dart';
import 'package:manga_reader/ui/settings/cache_settings.dart';
import 'package:manga_reader/ui/settings/capability_log.dart';
import 'package:manga_reader/ui/settings/content_settings.dart';
import 'package:manga_reader/ui/settings/source_settings.dart';
import 'package:manga_reader/ui/settings/sources_screen.dart';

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
const SourceId extra = SourceId('io.example.extra');

void main() {
  late AppComponents app;

  setUp(() {
    RateLimiter.resetAll();
    app = AppComponents.build(
      executor: NativeDatabase.memory(),
      builtIn: FakeSource(id: builtIn),
      transport: Dio()..httpClientAdapter = _SilentAdapter(),
    );
  });
  tearDown(() => app.dispose());

  Widget host(Widget child) => ProviderScope(
        overrides: [appComponentsProvider.overrideWithValue(app)],
        child: MaterialApp(
          theme: AppTheme.build(brightness: Brightness.dark),
          home: child,
        ),
      );

  Future<void> tall(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1000, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  group('the adult-content switch', () {
    testWidgets('starts off and survives being turned on',
        (WidgetTester tester) async {
      await tall(tester);
      await tester.pumpWidget(host(const ContentSettingsScreen()));
      await tester.pumpAndSettle();

      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse,
          reason: 'A default that reveals and then apologises is the wrong '
              'way round.');

      await tester.tap(find.text('Show adult sources'));
      await tester.pumpAndSettle();

      expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
      // Written through, not held in the widget: reopening the screen
      // must show what was chosen.
      expect(
        await ContentVisibility(app.database).showAdultSources(),
        isTrue,
      );
    });

    testWidgets('states what it does and does not do',
        (WidgetTester tester) async {
      // A switch whose scope the reader guesses wrongly is worse than no
      // switch: this one hides sources and does not filter titles.
      await tall(tester);
      await tester.pumpWidget(host(const ContentSettingsScreen()));
      await tester.pumpAndSettle();

      expect(find.textContaining('does not filter individual'),
          findsOneWidget);
    });
  });

  group('per-source enable and disable', () {
    testWidgets('the built-in source cannot be turned off',
        (WidgetTester tester) async {
      // The guarantee that the app always has something to show, which
      // is what makes managing extensions optional rather than a chore.
      await tall(tester);
      await tester.pumpWidget(host(const SourcesScreen()));
      await tester.pumpAndSettle();

      expect(find.textContaining('always available'), findsOneWidget);
      expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull);
    });

    testWidgets('another source can be turned off and back on',
        (WidgetTester tester) async {
      app.registry.register(RegisteredSource(
        repository: FakeSource(id: extra),
        isBuiltIn: false,
        isEnabled: true,
        isAdult: false,
        packageId: 'io.example.package',
      ));

      await tall(tester);
      await tester.pumpWidget(host(const SourcesScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.text(extra.value));
      await tester.pumpAndSettle();
      expect(app.registry.byId(extra)!.isEnabled, isFalse);

      await tester.tap(find.text(extra.value));
      await tester.pumpAndSettle();
      expect(app.registry.byId(extra)!.isEnabled, isTrue);
    });

    testWidgets('sources are grouped by the package they came from',
        (WidgetTester tester) async {
      // One package can bring five language variants of one site, and
      // the reader wants one of them. Grouping is what makes that
      // legible; the control stays on the source.
      app.registry.register(RegisteredSource(
        repository: FakeSource(id: extra),
        isBuiltIn: false,
        isEnabled: true,
        isAdult: false,
        packageId: 'io.example.package',
      ));

      await tall(tester);
      await tester.pumpWidget(host(const SourcesScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Built in'), findsOneWidget);
      expect(find.text('io.example.package'), findsOneWidget);
    });
  });

  group('source-declared settings', () {
    testWidgets('a source with no settings says so rather than looking broken',
        (WidgetTester tester) async {
      await tall(tester);
      await tester
          .pumpWidget(host(const SourceSettingsScreen(sourceId: builtIn)));
      await tester.pumpAndSettle();

      expect(find.textContaining('no settings of its own'), findsOneWidget);
    });

    testWidgets('only what the source declares is drawn',
        (WidgetTester tester) async {
      // FR-028: the app renders declarations and knows nothing of any
      // extension's internals.
      app.registry.register(RegisteredSource(
        repository: FakeSource(id: extra),
        isBuiltIn: false,
        isEnabled: true,
        isAdult: false,
        packageId: 'io.example.package',
        declaredSettings: const <SettingDeclaration>[
          SettingDeclaration(
            key: 'language',
            kind: SettingKind.select,
            label: 'Language',
            defaultValue: 'en',
            options: <String>['en', 'es'],
          ),
          SettingDeclaration(
            key: 'dataSaver',
            kind: SettingKind.toggle,
            label: 'Data saver',
            defaultValue: false,
          ),
        ],
      ));

      await tall(tester);
      await tester
          .pumpWidget(host(const SourceSettingsScreen(sourceId: extra)));
      await tester.pumpAndSettle();

      expect(find.text('Language'), findsOneWidget);
      expect(find.text('Data saver'), findsOneWidget);
      expect(find.text('en'), findsOneWidget);
      expect(find.text('es'), findsOneWidget);
      // Nothing the source did not declare.
      expect(find.text('Region'), findsNothing);
    });

    testWidgets('changing one writes it through, scoped to that source',
        (WidgetTester tester) async {
      app.registry.register(RegisteredSource(
        repository: FakeSource(id: extra),
        isBuiltIn: false,
        isEnabled: true,
        isAdult: false,
        packageId: 'io.example.package',
        declaredSettings: const <SettingDeclaration>[
          SettingDeclaration(
            key: 'dataSaver',
            kind: SettingKind.toggle,
            label: 'Data saver',
            defaultValue: false,
          ),
        ],
      ));

      await tall(tester);
      await tester
          .pumpWidget(host(const SourceSettingsScreen(sourceId: extra)));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Data saver'));
      await tester.pumpAndSettle();

      expect(await app.preferences.get(extra, 'dataSaver'), isTrue);
      expect(await app.preferences.get(builtIn, 'dataSaver'), isNull,
          reason: 'A setting leaked from one source to another.');
    });
  });

  group('cache usage and clearing', () {
    testWidgets('it says plainly that saved content is unaffected',
        (WidgetTester tester) async {
      // FR-029, and the sentence this whole screen turns on. Without it
      // "Clear everything · 184 MB" reads as "delete my downloads".
      await tall(tester);
      await tester.pumpWidget(host(const CacheSettingsScreen()));
      await tester.pumpAndSettle();

      expect(find.text(CacheSettingsScreen.safetyNote), findsOneWidget);
    });

    testWidgets('the note comes before the buttons, not after',
        (WidgetTester tester) async {
      // A warning that arrives after the decision arrives too late.
      await tall(tester);
      await tester.pumpWidget(host(const CacheSettingsScreen()));
      await tester.pumpAndSettle();

      expect(
        tester.getRect(find.text(CacheSettingsScreen.safetyNote)).top,
        lessThan(tester.getRect(find.text('Clear everything')).top),
      );
    });

    testWidgets('an empty cache says so rather than showing nothing',
        (WidgetTester tester) async {
      await tall(tester);
      await tester.pumpWidget(host(const CacheSettingsScreen()));
      await tester.pumpAndSettle();

      expect(find.textContaining('Nothing is cached'), findsOneWidget);
    });

    test('sizes are stated in units a person reads', () {
      expect(formatBytes(512), '512 B');
      expect(formatBytes(2048), '2 KB');
      expect(formatBytes(5 * 1024 * 1024), '5.0 MB');
    });
  });

  group('the blocked-attempts log', () {
    testWidgets('an empty log says nothing has been blocked',
        (WidgetTester tester) async {
      // "Nothing to report" is information. A blank screen is a bug.
      await tall(tester);
      await tester.pumpWidget(host(const CapabilityLogScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Nothing has been blocked.'), findsOneWidget);
    });

    testWidgets('an entry names the source, the attempt and when',
        (WidgetTester tester) async {
      await CapabilityLog(app.database).record(
        'io.example.package',
        DeniedKind.forbiddenCapability,
        detail: 'the file system',
      );

      await tall(tester);
      await tester.pumpWidget(host(const CapabilityLogScreen()));
      await tester.pumpAndSettle();

      expect(find.textContaining('io.example.package'), findsOneWidget);
      expect(find.textContaining('just now'), findsOneWidget);
    });

    testWidgets('it says that sources cannot write to it',
        (WidgetTester tester) async {
      // Containment that is silent is unfalsifiable, and a log an
      // attacker could write is worse than none.
      await tall(tester);
      await tester.pumpWidget(host(const CapabilityLogScreen()));
      await tester.pumpAndSettle();

      expect(find.textContaining('Sources cannot write'), findsOneWidget);
    });

    test('times are stated in units a person reads', () {
      final DateTime now = DateTime(2026, 9, 11, 12);
      expect(formatWhen(now.subtract(const Duration(seconds: 5)), now: now),
          'just now');
      expect(formatWhen(now.subtract(const Duration(hours: 3)), now: now),
          '3 hours ago');
      expect(formatWhen(now.subtract(const Duration(days: 2)), now: now),
          '2 days ago');
    });
  });

  group('appearance', () {
    testWidgets('it follows the platform until told otherwise',
        (WidgetTester tester) async {
      await tall(tester);
      await tester.pumpWidget(host(const AppearanceSettingsScreen()));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.check), findsOneWidget);
      expect(
        tester
            .getRect(find.byIcon(Icons.check))
            .overlaps(tester.getRect(find.text('Follow the system'))),
        isFalse,
      );

      await tester.tap(find.text('Always dark'));
      await tester.pumpAndSettle();

      expect(await AppearanceStore(app.database).choice(),
          AppearanceChoice.alwaysDark);
    });

    testWidgets('Aurora is on until turned off, and stays off',
        (WidgetTester tester) async {
      await tall(tester);
      await tester.pumpWidget(host(const AppearanceSettingsScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Aurora'), findsOneWidget);
      expect(
        find.text('Soft colour from the featured cover behind the screen'),
        findsOneWidget,
      );
      expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);

      await tester.tap(find.text('Aurora'));
      await tester.pumpAndSettle();
      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);

      // A restart: a new screen, a new scope, the same database.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(host(const AppearanceSettingsScreen()));
      await tester.pumpAndSettle();
      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
      expect(await AuroraStore(app.database).enabled(), isFalse);
    });
  });
}
