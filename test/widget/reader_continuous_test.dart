/// Continuous reading: a webtoon is one strip, not a stack of pages.
///
/// The three things that make it a reading surface rather than a list:
/// pages follow without a turn gesture, the position still tracks, and
/// the chapter costs what is on screen rather than what is in it.
library;

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/app/di.dart';
import 'package:manga_reader/data/http/rate_limiter.dart';
import 'package:manga_reader/domain/model/reading.dart';
import 'package:manga_reader/ui/reader/continuous_reader.dart';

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

  Widget continuous(int pageCount) => readerHost(
        app: app,
        pages: pagesOf(pageCount),
        mode: ReadingMode.continuous,
      );

  testWidgets('pages follow one another with no turn gesture',
      (WidgetTester tester) => inTestTime(tester, () async {
            await openReader(tester, continuous(5));

            expect(find.byType(ContinuousReader), findsOneWidget);
            // No page view, and therefore no page turn: the mode is the
            // surface, not a setting the same surface reads.
            expect(find.byType(PageView), findsNothing);

            // The next page arrives by scrolling and by nothing else:
            // no band, no key, no turn.
            expect(builtPages(tester), <String>['https://pages.test/p0.png']);
            await tester.drag(find.byType(ListView), const Offset(0, -700),
                warnIfMissed: false);
            await tester.pump();
            expect(builtPages(tester), contains('https://pages.test/p1.png'));

            await drainPreload(tester);
          }));

  testWidgets('the position tracks the scroll',
      (WidgetTester tester) => inTestTime(tester, () async {
            await openReader(tester, continuous(5));

            final double reserved = ContinuousReader.reservedHeight(
              tester.element(find.byType(ContinuousReader)),
            );
            expect(await positionIndicator(tester, 5), '1 / 5');

            // Past one page's reserved height, and then some: a drag
            // spends its first few pixels on the touch slop, and a test
            // that ignores that measures the slop instead of the scroll.
            await tester.drag(find.byType(ListView), Offset(0, -reserved - 100),
                warnIfMissed: false);
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 50));

            expect(await positionIndicator(tester, 5), '2 / 5');

            await drainPreload(tester);
          }));

  testWidgets('a chapter of two hundred pages is built lazily',
      (WidgetTester tester) => inTestTime(tester, () async {
            await openReader(tester, continuous(200));

            expect(builtPages(tester).length, lessThan(6),
                reason: 'a strip must cost what is on screen, not what is '
                    'in the chapter');

            await drainPreload(tester);
          }));
}
