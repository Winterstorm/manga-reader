/// The Continue reading cell, from stored data alone (feature 004, spec
/// FR-013 to FR-016, contracts/continue-reading.md, Mapping).
///
/// Nothing here overrides the cell's provider: positions and snapshots
/// are written to a real database, and the cell is whatever Browse makes
/// of them.
library;

import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart' hide Title;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/app/di.dart';
import 'package:manga_reader/data/http/rate_limiter.dart';
import 'package:manga_reader/data/persistence/reading_progress_dao.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/paged_result.dart';
import 'package:manga_reader/domain/model/source_failure.dart';
import 'package:manga_reader/domain/model/source_result.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/ui/browse/browse_screen.dart';
import 'package:manga_reader/ui/browse/highlight_cell.dart';
import 'package:manga_reader/ui/browse/highlights.dart';
import 'package:manga_reader/ui/browse/providers.dart';

const SourceId _source = SourceId('io.example');
const TitleId _harbor = TitleId(_source, 'harbor');

final Uint8List _onePixelPng = Uint8List.fromList(<int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

class _SilentAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(RequestOptions options,
          Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async =>
      ResponseBody.fromBytes(<int>[], 404);

  @override
  void close({bool force = false}) {}
}

SourceResult<PagedResult<Title>> _listing() =>
    Ok<PagedResult<Title>>(PagedResult<Title>.last(<Title>[
      for (final String id in <String>['a', 'b', 'c'])
        Title(id: TitleId(_source, id), name: 'Title $id'),
    ]));

void main() {
  late AppComponents app;
  late ReadingProgressDao dao;

  setUp(() {
    RateLimiter.resetAll();
    app = AppComponents.build(
      executor: NativeDatabase.memory(),
      transport: Dio()..httpClientAdapter = _SilentAdapter(),
    );
    dao = ReadingProgressDao(app.database);
  });
  tearDown(() => app.dispose());

  Future<List<ContinueReadingCell>> show(
    WidgetTester tester, {
    bool offline = false,
  }) async {
    final List<ContinueReadingCell> opened = <ContinueReadingCell>[];
    tester.view.physicalSize = const Size(400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final SourceResult<PagedResult<Title>> listing = offline
        ? const Failed<PagedResult<Title>>(NoConnectivity())
        : _listing();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        appComponentsProvider.overrideWithValue(app),
        newestChapterProvider.overrideWith((Ref ref, TitleId id) async => null),
        popularProvider.overrideWith((Ref ref) async => listing),
        latestProvider.overrideWith((Ref ref) async => listing),
      ],
      child: MaterialApp(
        theme: AppTheme.build(brightness: Brightness.dark),
        home: BrowseScreen(
          onOpenTitle: (Title t, String p) {},
          onContinueReading: opened.add,
          imageOverride: MemoryImage(_onePixelPng),
        ),
      ),
    ));
    // The database answers on its own isolate: real time, not test time.
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
    return opened;
  }

  Finder cell() => find.byWidgetPredicate((Widget w) =>
      w is HighlightCellView && w.reason == 'Continue reading');

  testWidgets('names the title, the chapter and the page, in words and as '
      'a bar', (WidgetTester tester) async {
    await tester.runAsync(() async {
      await dao.recordTitle(_harbor, name: 'Silent Harbor');
      await dao.recordPage(const ChapterId(_harbor, 'c7'),
          page: 4, pageCount: 20, chapterLabel: 'Chapter 7');
    });
    await show(tester);

    final HighlightCellView view = tester.widget(cell());
    expect(view.name, 'Silent Harbor');
    expect(view.detail, 'Chapter 7');
    expect(view.progressLabel, 'Page 5 of 20');
    expect(view.progress, closeTo(0.2, 0.001));
    expect(
        find.descendant(
            of: cell(), matching: find.byType(LinearProgressIndicator)),
        findsOneWidget);
    expect(find.descendant(of: cell(), matching: find.text('Page 5 of 20')),
        findsOneWidget);
  });

  testWidgets('one tap opens the stored chapter on the stored page',
      (WidgetTester tester) async {
    await tester.runAsync(() async {
      await dao.recordTitle(_harbor, name: 'Silent Harbor');
      await dao.recordPage(const ChapterId(_harbor, 'c7'),
          page: 4, pageCount: 20, chapterLabel: 'Chapter 7');
    });
    final List<ContinueReadingCell> opened = await show(tester);
    await tester.tap(cell());
    expect(opened.single.chapter, const ChapterId(_harbor, 'c7'));
    expect(opened.single.page, 4);
  });

  testWidgets('a finished chapter with a recorded next offers the next',
      (WidgetTester tester) async {
    await tester.runAsync(() async {
      await dao.recordTitle(_harbor, name: 'Silent Harbor');
      await dao.recordPage(const ChapterId(_harbor, 'c7'),
          page: 19, pageCount: 20, chapterLabel: 'Chapter 7');
      await dao.markFinished(const ChapterId(_harbor, 'c7'));
      await dao.recordNext(const ChapterId(_harbor, 'c8'), label: 'Chapter 8');
    });
    final List<ContinueReadingCell> opened = await show(tester);

    final HighlightCellView view = tester.widget(cell());
    expect(view.detail, 'Next: Chapter 8');
    expect(view.progress, isNull);
    await tester.tap(cell());
    expect(opened.single.chapter, const ChapterId(_harbor, 'c8'));
    expect(opened.single.page, 0);
  });

  testWidgets('a finished chapter with nothing after it is no cell',
      (WidgetTester tester) async {
    await tester.runAsync(() async {
      await dao.recordTitle(_harbor, name: 'Silent Harbor');
      await dao.recordPage(const ChapterId(_harbor, 'c7'),
          page: 19, pageCount: 20);
      await dao.markFinished(const ChapterId(_harbor, 'c7'));
    });
    await show(tester);
    expect(cell(), findsNothing);
  });

  testWidgets('nothing read is no cell, and the block closes up',
      (WidgetTester tester) async {
    await show(tester);
    expect(cell(), findsNothing);
    // Featured (the number one, as no title is in both listings with a
    // different rank) and Just updated, with nothing between them.
    expect(find.byType(HighlightCellView), findsNWidgets(2));
  });

  testWidgets('the cell is there with the network unavailable',
      (WidgetTester tester) async {
    await tester.runAsync(() async {
      await dao.recordTitle(_harbor, name: 'Silent Harbor');
      await dao.recordPage(const ChapterId(_harbor, 'c7'),
          page: 4, pageCount: 20, chapterLabel: 'Chapter 7');
    });
    await withClock(Clock.fixed(DateTime.utc(2026, 12, 11)), () async {
      await show(tester, offline: true);
    });
    expect(cell(), findsOneWidget);
  });
}
