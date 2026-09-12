/// A page's space is reserved before it loads (FR-006).
///
/// On a slow connection this is the difference between reading and
/// chasing: if a page takes its size only once its image arrives, every
/// arrival moves whatever is already under the reader's eyes. The rule
/// is that a page occupies the same space in all four of its states.
library;

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/app/di.dart';
import 'package:manga_reader/data/http/rate_limiter.dart';
import 'package:manga_reader/domain/model/reading.dart';
import 'package:manga_reader/ui/reader/continuous_reader.dart';
import 'package:manga_reader/ui/reader/page_view_model.dart';
import 'package:manga_reader/ui/reader/reader_image.dart';

import 'reader_harness.dart';
import 'silent_transport.dart';

void main() {
  late AppComponents app;

  setUp(() {
    RateLimiter.resetAll();
    // The image cache outlives a test. Without this the second test in
    // the file gets its pages synchronously out of the first test's
    // cache, never renders a placeholder, and would report that the
    // loading state does not exist rather than that it is stable.
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
    app = AppComponents.build(
      executor: NativeDatabase.memory(),
      transport: Dio()..httpClientAdapter = SilentAdapter(),
    );
  });
  tearDown(() => app.dispose());

  /// Tall enough that more than one page is on screen at once, which is
  /// the only arrangement in which "moves nothing" means anything.
  void tallView(WidgetTester tester) {
    tester.view.physicalSize = const Size(1200, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('a page arriving moves nothing already on screen',
      (WidgetTester tester) async {
    tallView(tester);
    late Rect secondPage;
    late Rect thirdPage;

    // Real time, because an image decode is real asynchronous work that
    // a pumped fake clock never performs.
    await tester.runAsync(() async {
      await tester.pumpWidget(readerHost(
        app: app,
        pages: pagesOf(5),
        mode: ReadingMode.continuous,
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      // Before: nothing has decoded, so every page on screen is holding
      // space it does not yet have anything to put in.
      expect(find.byType(PagePlaceholder), findsWidgets);
      secondPage = tester.getRect(find.byType(ReaderImage).at(1));
      thirdPage = tester.getRect(find.byType(ReaderImage).at(2));

      await Future<void>.delayed(const Duration(milliseconds: 400));
      await tester.pump();
    });

    expect(find.byType(PagePlaceholder), findsNothing,
        reason: 'the pages should have arrived by now');
    expect(tester.getRect(find.byType(ReaderImage).at(1)), secondPage);
    expect(tester.getRect(find.byType(ReaderImage).at(2)), thirdPage);
  });

  testWidgets('the space a page holds is the space it will fill',
      (WidgetTester tester) async {
    tallView(tester);
    late Rect whileLoading;

    await tester.runAsync(() async {
      await tester.pumpWidget(readerHost(
        app: app,
        pages: pagesOf(5),
        mode: ReadingMode.continuous,
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      whileLoading = tester.getRect(find.byType(PagePlaceholder).first);
      expect(
        whileLoading.height,
        ContinuousReader.reservedHeight(
          tester.element(find.byType(ContinuousReader)),
        ),
      );

      await Future<void>.delayed(const Duration(milliseconds: 400));
      await tester.pump();
    });

    expect(tester.getRect(find.byType(ReaderImage).first), whileLoading);
  });

  testWidgets('a paged page holds the whole surface before it loads',
      (WidgetTester tester) async {
    tallView(tester);
    late Rect whileLoading;

    await tester.runAsync(() async {
      await tester.pumpWidget(readerHost(app: app, pages: pagesOf(5)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      whileLoading = tester.getRect(find.byType(PagePlaceholder).first);
      await Future<void>.delayed(const Duration(milliseconds: 400));
      await tester.pump();
    });

    expect(find.byType(PagePlaceholder), findsNothing);
    expect(tester.getRect(find.byType(ReaderImage).first), whileLoading);
  });
}
