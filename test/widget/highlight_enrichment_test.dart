/// The chapter line of a highlight cell (spec FR-003a).
///
/// The listings carry no chapters, so the two cells whose reason is a new
/// chapter learn which one after the block is drawn. These tests pin the
/// promises around that: the line arrives, its absence is never an error,
/// it costs at most two requests, and none of them delays the block.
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
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/domain/model/chapter.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/paged_result.dart';
import 'package:manga_reader/domain/model/source_failure.dart';
import 'package:manga_reader/domain/model/source_result.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/ui/browse/browse_screen.dart';
import 'package:manga_reader/ui/browse/highlight_cell.dart';
import 'package:manga_reader/ui/browse/providers.dart';
import 'package:manga_reader/ui/detail/providers.dart';
import 'package:manga_reader/ui/states/state_renderers.dart';

const SourceId _source = SourceId('io.example');
final DateTime _now = DateTime.utc(2026, 12, 11, 12);

Title _t(String id) => Title(id: TitleId(_source, id), name: 'Title $id');

SourceResult<PagedResult<Title>> _ok(String ids) =>
    Ok<PagedResult<Title>>(PagedResult<Title>.last(<Title>[
      for (final String id in ids.split(' ')) _t(id),
    ]));

List<Chapter> _chapters(TitleId title) => <Chapter>[
      Chapter(
        id: ChapterId(title, 'c141'),
        number: 141,
        publishedAt: _now.subtract(const Duration(days: 8)),
      ),
      Chapter(
        id: ChapterId(title, 'c142'),
        number: 142,
        publishedAt: _now.subtract(const Duration(hours: 2)),
      ),
    ];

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

void main() {
  late AppComponents app;

  setUp(() {
    RateLimiter.resetAll();
    app = AppComponents.build(
      executor: NativeDatabase.memory(),
      transport: Dio()..httpClientAdapter = _SilentAdapter(),
    );
  });
  tearDown(() => app.dispose());

  /// Shows Browse with featured = b (trending), number one = a, just
  /// updated = x, answering every chapter request with [answer] and
  /// recording which titles were asked about and when.
  Future<List<String>> show(
    WidgetTester tester,
    SourceResult<List<Chapter>>? Function(TitleId id) answer,
  ) async {
    final List<String> asked = <String>[];
    tester.view.physicalSize = const Size(400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        appComponentsProvider.overrideWithValue(app),
        popularProvider.overrideWith((Ref ref) async => _ok('a b c')),
        latestProvider.overrideWith((Ref ref) async => _ok('x b y')),
        continueReadingProvider.overrideWith((Ref ref) async => null),
        chaptersProvider.overrideWith((Ref ref, TitleId id) async {
          asked.add(id.value);
          return answer(id);
        }),
      ],
      child: MaterialApp(
        theme: AppTheme.build(brightness: Brightness.dark),
        home: BrowseScreen(
          onOpenTitle: (Title t, String p) {},
          imageOverride: MemoryImage(_onePixelPng),
        ),
      ),
    ));
    // The listings resolve; the block is laid out in this frame.
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump(const Duration(milliseconds: 1));
    return asked;
  }

  String? detailOf(WidgetTester tester, String reason) => tester
      .widget<HighlightCellView>(find.byWidgetPredicate(
          (Widget w) => w is HighlightCellView && w.reason == reason))
      .detail;

  testWidgets('the featured and Just updated cells gain a chapter line',
      (WidgetTester tester) async {
    await withClock(Clock.fixed(_now), () async {
      final List<String> asked = await show(
        tester,
        (TitleId id) => Ok<List<Chapter>>(_chapters(id)),
      );
      expect(detailOf(tester, 'Trending · new chapter'),
          'Chapter 142 · 2 hours ago');
      expect(detailOf(tester, 'Just updated'), 'Chapter 142 · 2 hours ago');
      // The number one's reason is not a chapter, so it asks for none.
      expect(detailOf(tester, '#1 Popular this week'), isNull);
      expect(asked.toSet(), <String>{'b', 'x'});
      expect(asked.length, lessThanOrEqualTo(2));
    });
  });

  testWidgets('a failed request leaves the cell complete, with no error',
      (WidgetTester tester) async {
    await show(
      tester,
      (TitleId id) => const Failed<List<Chapter>>(NoConnectivity()),
    );
    expect(detailOf(tester, 'Trending · new chapter'), isNull);
    expect(detailOf(tester, 'Just updated'), isNull);
    expect(find.byType(StateMessageView), findsNothing);
  });

  testWidgets('no source to ask leaves the cell complete, with no error',
      (WidgetTester tester) async {
    await show(tester, (TitleId id) => null);
    expect(detailOf(tester, 'Trending · new chapter'), isNull);
    expect(find.byType(StateMessageView), findsNothing);
  });

  testWidgets('no request is made before the block is drawn',
      (WidgetTester tester) async {
    // Checked at the moment of each request: the cell asking is already
    // laid out, so the request cannot be what the block waits for.
    final List<bool> drawnWhenAsked = <bool>[];
    await show(tester, (TitleId id) {
      final Iterable<Element> cells =
          find.byType(HighlightCellView).evaluate();
      drawnWhenAsked.add(cells.isNotEmpty &&
          cells.every((Element e) =>
              (e.renderObject as RenderBox?)?.hasSize ?? false));
      return Ok<List<Chapter>>(_chapters(id));
    });
    expect(drawnWhenAsked, isNotEmpty);
    expect(drawnWhenAsked, everyElement(isTrue));
  });

  test('the newest chapter is the most recently published', () {
    final TitleId id = const TitleId(_source, 'z');
    final ChapterLine line = newestOf(<Chapter>[
      Chapter(id: ChapterId(id, '3'), number: 3, publishedAt: _now),
      Chapter(
        id: ChapterId(id, '9'),
        number: 9,
        publishedAt: _now.subtract(const Duration(days: 1)),
      ),
    ]);
    expect(line.label, contains('3'));
  });

  test('with no dates, the highest number', () {
    final TitleId id = const TitleId(_source, 'z');
    final ChapterLine line = newestOf(<Chapter>[
      Chapter(id: ChapterId(id, '1'), number: 1),
      Chapter(id: ChapterId(id, '12'), number: 12),
      Chapter(id: ChapterId(id, '4'), number: 4),
    ]);
    expect(line.label, contains('12'));
    expect(line.describe(), line.label);
  });
}
