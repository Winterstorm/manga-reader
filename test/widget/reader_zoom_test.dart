/// Zoom decides who owns a horizontal drag (research R4).
///
/// At fit scale a drag can only mean "turn the page"; zoomed in it can
/// only mean "pan". Deciding by zoom *state* rather than by arbitrating
/// between two gesture recognisers is what makes the rule explainable in
/// one sentence — and it is why this reader should not produce the
/// "sometimes it turns the page when I meant to pan" that every comic
/// reader eventually does.
library;

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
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

  /// The page currently under the reader's thumb, through the controller
  /// the pinch itself drives — so setting it here exercises the same
  /// path a pinch does rather than a test-only hook.
  TransformationController zoomOf(WidgetTester tester) =>
      tester.widget<InteractiveViewer>(find.byType(InteractiveViewer).first)
          .transformationController!;

  Future<void> dragAcross(WidgetTester tester) async {
    await tester.drag(find.byType(PageView), const Offset(-500, 0),
        warnIfMissed: false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  ScrollPhysics? physics(WidgetTester tester) =>
      tester.widget<PageView>(find.byType(PageView)).physics;

  testWidgets('at fit scale a horizontal drag turns the page',
      (WidgetTester tester) => inTestTime(tester, () async {
            await openReader(
              tester,
              readerHost(
                app: app,
                pages: pagesOf(5),
                direction: ReadingDirection.leftToRight,
              ),
            );

            expect(physics(tester), isA<PageScrollPhysics>());
            await dragAcross(tester);
            expect(await positionIndicator(tester, 5), '2 / 5');

            await drainPreload(tester);
          }));

  testWidgets('zoomed past fit the same drag pans and the page stays',
      (WidgetTester tester) => inTestTime(tester, () async {
            await openReader(
              tester,
              readerHost(
                app: app,
                pages: pagesOf(5),
                direction: ReadingDirection.leftToRight,
              ),
            );

            zoomOf(tester).value = Matrix4.diagonal3Values(2, 2, 1);
            await tester.pump();

            expect(physics(tester), isA<NeverScrollableScrollPhysics>());
            await dragAcross(tester);
            expect(await positionIndicator(tester, 5), '1 / 5',
                reason: 'a drag inside a zoomed page is a pan');

            await drainPreload(tester);
          }));

  testWidgets('returning to fit restores turning',
      (WidgetTester tester) => inTestTime(tester, () async {
            // The half of the rule that is easy to get wrong: a reader
            // who pinches out and back must be able to turn the page
            // again, and whether they can must not depend on
            // floating-point equality.
            await openReader(
              tester,
              readerHost(
                app: app,
                pages: pagesOf(5),
                direction: ReadingDirection.leftToRight,
              ),
            );

            zoomOf(tester).value = Matrix4.diagonal3Values(2, 2, 1);
            await tester.pump();
            zoomOf(tester).value = Matrix4.identity();
            await tester.pump();

            expect(physics(tester), isA<PageScrollPhysics>());
            await dragAcross(tester);
            expect(await positionIndicator(tester, 5), '2 / 5');

            await drainPreload(tester);
          }));

  testWidgets('a pinch is what moves the zoom',
      (WidgetTester tester) => inTestTime(tester, () async {
            // The tests above drive the transformation controller
            // directly. This one shows that a real two-finger gesture
            // reaches that same controller, so they are testing the
            // path a reader uses.
            await openReader(tester, readerHost(app: app, pages: pagesOf(5)));

            final Offset centre = tester.getCenter(find.byType(PageView));
            final TestGesture first =
                await tester.startGesture(centre - const Offset(20, 0));
            final TestGesture second =
                await tester.startGesture(centre + const Offset(20, 0));
            await tester.pump();
            await first.moveBy(const Offset(-120, 0));
            await second.moveBy(const Offset(120, 0));
            await tester.pump();

            expect(zoomOf(tester).value.getMaxScaleOnAxis(), greaterThan(1));

            await first.up();
            await second.up();
            await tester.pump();
            await drainPreload(tester);
          }));
}
