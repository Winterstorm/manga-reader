/// One value drives the scroll, the tap zones and the keys.
///
/// The classic way to get a manga reader wrong is to reverse the scroll
/// and forget the taps: the surface then turns the page backwards when
/// the reader taps forwards, and nobody testing with a Western comic
/// ever sees it. So every assertion here is made twice, once per
/// direction, against the same screen — reversing one of the three
/// without the other two fails this file.
library;

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/app/di.dart';
import 'package:manga_reader/data/http/rate_limiter.dart';
import 'package:manga_reader/domain/model/reading.dart';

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

  Future<void> tap(WidgetTester tester, Offset where) async {
    await tester.tapAt(where);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }

  Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyEvent(key);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }

  testWidgets('right to left: the scroll, the bands and the keys agree',
      (WidgetTester tester) => inTestTime(tester, () async {
            await openReader(
              tester,
              readerHost(
                app: app,
                pages: pagesOf(5),
                direction: ReadingDirection.rightToLeft,
              ),
            );

            // The scroll.
            expect(tester.widget<PageView>(find.byType(PageView)).reverse,
                isTrue);

            // The bands. Reading right to left, the next page is the one
            // to the left — so the left band advances and the right one
            // goes back.
            await tap(tester, leftBand(tester));
            expect(await positionIndicator(tester, 5), '2 / 5');
            await tap(tester, rightBand(tester));
            expect(await positionIndicator(tester, 5), '1 / 5');

            // The keys, pointing the same way as the bands.
            await press(tester, LogicalKeyboardKey.arrowLeft);
            expect(await positionIndicator(tester, 5), '2 / 5');
            await press(tester, LogicalKeyboardKey.arrowRight);
            expect(await positionIndicator(tester, 5), '1 / 5');

            await drainPreload(tester);
          }));

  testWidgets('left to right: all three reverse together',
      (WidgetTester tester) => inTestTime(tester, () async {
            await openReader(
              tester,
              readerHost(
                app: app,
                pages: pagesOf(5),
                direction: ReadingDirection.leftToRight,
              ),
            );

            expect(tester.widget<PageView>(find.byType(PageView)).reverse,
                isFalse);

            await tap(tester, rightBand(tester));
            expect(await positionIndicator(tester, 5), '2 / 5');
            await tap(tester, leftBand(tester));
            expect(await positionIndicator(tester, 5), '1 / 5');

            await press(tester, LogicalKeyboardKey.arrowRight);
            expect(await positionIndicator(tester, 5), '2 / 5');
            await press(tester, LogicalKeyboardKey.arrowLeft);
            expect(await positionIndicator(tester, 5), '1 / 5');

            await drainPreload(tester);
          }));

  testWidgets('the centre band is for the interface, not for turning',
      (WidgetTester tester) => inTestTime(tester, () async {
            // The reason the three zones exist: a tap already means
            // "turn the page", so the gesture for the interface has to
            // live where it does not compete.
            await openReader(tester, readerHost(app: app, pages: pagesOf(5)));

            await tester.tapAt(centreBand(tester));
            await tester.pump();
            expect(find.text('1 / 5'), findsOneWidget);
            expect(find.text('Chapter 12  The Letter'), findsOneWidget);

            await tester.tapAt(centreBand(tester));
            await tester.pump();
            expect(find.text('1 / 5'), findsNothing);

            await drainPreload(tester);
          }));
}
