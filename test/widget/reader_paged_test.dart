/// Paged reading: the pages, in order, and only the ones being looked at.
///
/// The laziness assertion is not a micro-optimisation. A chapter is two
/// hundred images; a surface that builds all of them builds two hundred
/// image providers and asks the cache for two hundred decodes, which is
/// how a reader runs out of memory on the device it was written for.
library;

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/app/di.dart';
import 'package:manga_reader/data/http/rate_limiter.dart';
import 'package:manga_reader/ui/reader/paged_reader.dart';

import 'reader_harness.dart';
import 'silent_transport.dart';

void main() {
  late AppComponents app;

  setUp(() {
    RateLimiter.resetAll();
    app = AppComponents.build(
      executor: NativeDatabase.memory(),
      transport: Dio()..httpClientAdapter = SilentAdapter(),
    );
  });
  tearDown(() => app.dispose());

  testWidgets('pages are drawn in the order the source returned them',
      (WidgetTester tester) => inTestTime(tester, () async {
    await openReader(tester, readerHost(app: app, pages: pagesOf(5)));

    expect(find.byType(PagedReader), findsOneWidget);
    expect(builtPages(tester), contains('https://pages.test/p0.png'));
    expect(builtPages(tester), isNot(contains('https://pages.test/p4.png')));

    // Forward is forward whichever way the pages go: the down key is the
    // one binding that does not depend on direction, so this test can
    // assert order without also asserting orientation.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(builtPages(tester), contains('https://pages.test/p1.png'));
    await drainPreload(tester);
  }));

  testWidgets('the position says which page and how many',
      (WidgetTester tester) => inTestTime(tester, () async {
    await openReader(tester, readerHost(app: app, pages: pagesOf(3)));

    expect(await positionIndicator(tester, 3), '1 / 3');

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(await positionIndicator(tester, 3), '2 / 3');
    await drainPreload(tester);
  }));

  testWidgets('a chapter of two hundred pages builds a handful',
      (WidgetTester tester) => inTestTime(tester, () async {
    await openReader(tester, readerHost(app: app, pages: pagesOf(200)));

    // A handful, named as a number so the failure message says what went
    // wrong rather than that a list was long.
    expect(builtPages(tester).length, lessThan(6),
        reason: 'a paged surface must build the pages in view, not the '
            'chapter');
    expect(await positionIndicator(tester, 200), '1 / 200');
    await drainPreload(tester);
  }));
}
