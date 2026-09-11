/// SC-009: from a fresh install to reading, without being taught
/// anything.
///
/// The claim being tested is a usability one and it is easy to lose by
/// degrees. Every individual settings screen, every "install an
/// extension first", every word like *repository* is defensible on its
/// own; together they are the reason someone's friend gave up on
/// Tachiyomi. So this walks the journey on an empty install and fails
/// on three things: taking too long, requiring a settings screen, and
/// saying any word that assumes the reader already knows how the app is
/// built.
///
/// It runs against a source that answers from memory. That is the point
/// rather than a limitation: the journey being measured is the app's,
/// and a network timeout in the middle of it would be measuring
/// somebody's wifi.
library;

import 'package:flutter/material.dart' hide Title;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:integration_test/integration_test.dart';
import 'package:manga_reader/app/app.dart';
import 'package:manga_reader/app/di.dart';
import 'package:manga_reader/dev/demo_source.dart';
import 'package:manga_reader/dev/demo_transport.dart';
import 'package:manga_reader/ui/browse/cover_tile.dart';
import 'package:manga_reader/ui/browse/providers.dart';
import 'package:manga_reader/ui/detail/chapter_list.dart';
import 'package:dio/dio.dart';

/// Words that assume the reader already knows how the app is built.
/// None of them may appear on any screen this journey passes through.
const List<String> jargon = <String>[
  'extension',
  'Extension',
  'repository',
  'Repository',
  'plugin',
  'Plugin',
];

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a fresh install reaches a chapter list in under 60 seconds',
      (WidgetTester tester) async {
    final Stopwatch clock = Stopwatch()..start();

    // A fresh install: an empty database, and the source that ships in
    // the binary. Nothing installed, nothing configured.
    final AppComponents app = AppComponents.build(
      executor: NativeDatabase.memory(),
      builtIn: DemoSource(),
      transport: Dio()..httpClientAdapter = DemoTransport(),
    );
    addTearDown(app.dispose);

    await tester.pumpWidget(ProviderScope(
      overrides: [appComponentsProvider.overrideWithValue(app)],
      child: MangaReaderApp(components: app),
    ));
    await tester.pumpAndSettle();

    // Something to browse, without having been asked anything.
    expect(find.byType(CoverTile), findsAtLeastNWidgets(1),
        reason: 'A first launch showed nothing to read.');
    expectNoJargon(tester, 'browse');

    await tester.tap(find.byType(CoverTile).first);
    await tester.pumpAndSettle();

    expect(find.byType(ChapterList), findsOneWidget,
        reason: 'Opening a title did not reach its chapters.');
    expectNoJargon(tester, 'the detail screen');

    clock.stop();
    expect(clock.elapsed, lessThan(const Duration(seconds: 60)),
        reason: 'The journey took ${clock.elapsed.inSeconds} seconds.');
  });
}

void expectNoJargon(WidgetTester tester, String where) {
  final Iterable<String> visible = tester
      .widgetList<Text>(find.byType(Text))
      .map((Text t) => t.data ?? '')
      .where((String s) => s.isNotEmpty);
  for (final String line in visible) {
    for (final String word in jargon) {
      expect(line.contains(word), isFalse,
          reason: '"$word" appeared on $where: "$line"');
    }
  }
}
