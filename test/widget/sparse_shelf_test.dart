/// Shelves with almost nothing on them (spec Edge Cases, T058b).
///
/// Two cases that a shelf built for six covers gets wrong by accident.
/// A shelf holding exactly one item must look like a shelf with one
/// thing on it, not like a shelf that failed to load five — the tile
/// keeps its size, the row keeps its height, and nothing stretches to
/// fill space it was not given. And a shelf still loading when the
/// reader scrolls to it must already occupy its final height, or every
/// shelf below it jumps when it lands.
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart' hide Title;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/app/di.dart';
import 'package:manga_reader/data/http/rate_limiter.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/paged_result.dart';
import 'package:manga_reader/domain/model/source_result.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/ui/browse/cover_tile.dart';
import 'package:manga_reader/ui/browse/providers.dart';
import 'package:manga_reader/ui/browse/shelf.dart';
import 'package:manga_reader/ui/states/state_renderers.dart';

const SourceId source = SourceId('io.example');

final Uint8List onePixelPng = Uint8List.fromList(<int>[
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

List<Title> titles(int count) => <Title>[
      for (int i = 0; i < count; i++)
        Title(
          id: TitleId(source, 't$i'),
          name: 'Title $i',
          coverRef: 'https://covers.test/$i.png',
        ),
    ];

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

  Widget host(Widget child) => ProviderScope(
        overrides: [appComponentsProvider.overrideWithValue(app)],
        child: MaterialApp(
          theme: AppTheme.build(brightness: Brightness.dark),
          home: Scaffold(body: child),
        ),
      );

  Future<void> wide(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('a shelf of one is a shelf, not a stretched tile',
      (WidgetTester tester) async {
    await wide(tester);
    await tester.pumpWidget(host(Shelf(
      heading: 'Popular this week',
      client: app.httpClient,
      placement: 'popular',
      titles: titles(1),
      imageOverride: MemoryImage(onePixelPng),
    )));
    await tester.pumpAndSettle();

    expect(find.byType(CoverTile), findsOneWidget);
    final Size tile = tester.getSize(find.byType(CoverTile));
    final BuildContext context = tester.element(find.byType(Shelf));
    expect(tile.width, context.tokens.density.tileWidth,
        reason: 'The only tile grew to fill the row.');
  });

  testWidgets('a shelf of one is as tall as a shelf of six',
      (WidgetTester tester) async {
    await wide(tester);
    Future<double> heightWith(int count) async {
      await tester.pumpWidget(host(Shelf(
        heading: 'Popular this week',
        client: app.httpClient,
        placement: 'popular',
        titles: titles(count),
        imageOverride: MemoryImage(onePixelPng),
      )));
      await tester.pumpAndSettle();
      return tester.getSize(find.byType(Shelf)).height;
    }

    expect(await heightWith(1), await heightWith(6));
  });

  testWidgets('a loading shelf already occupies its final height',
      (WidgetTester tester) async {
    // FR-013. If the loading shelf is shorter than the loaded one, every
    // shelf below it moves when this one lands — and a reader mid-tap
    // hits whatever slid under their thumb.
    await wide(tester);
    await tester.pumpWidget(host(Shelf(
      heading: 'Popular this week',
      client: app.httpClient,
      placement: 'popular',
      titles: const <Title>[],
      isLoading: true,
      imageOverride: MemoryImage(onePixelPng),
    )));
    await tester.pump();
    final double loading = tester.getSize(find.byType(Shelf)).height;
    expect(find.byType(ContentPlaceholder), findsAtLeastNWidgets(1));

    await tester.pumpWidget(host(Shelf(
      heading: 'Popular this week',
      client: app.httpClient,
      placement: 'popular',
      titles: titles(6),
      imageOverride: MemoryImage(onePixelPng),
    )));
    await tester.pumpAndSettle();

    expect(tester.getSize(find.byType(Shelf)).height, loading);
  });

  testWidgets('a shelf that never resolves keeps its placeholders',
      (WidgetTester tester) async {
    // The shelf the reader reaches before it has answered. It must not
    // collapse to nothing and it must not show an error: nothing has
    // gone wrong yet.
    await wide(tester);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        appComponentsProvider.overrideWithValue(app),
          // The chapter line is its own test's subject
          // (highlight_enrichment_test); here it would reach the source.
          newestChapterProvider.overrideWith((Ref ref, TitleId id) async => null),
        popularProvider.overrideWith((Ref ref) =>
            Completer<SourceResult<PagedResult<Title>>>().future),
        latestProvider.overrideWith((Ref ref) =>
            Completer<SourceResult<PagedResult<Title>>>().future),
      ],
      child: MaterialApp(
        theme: AppTheme.build(brightness: Brightness.dark),
        home: Scaffold(
          body: Shelf(
            heading: 'Recently updated',
            client: app.httpClient,
            placement: 'latest',
            titles: const <Title>[],
            isLoading: true,
            imageOverride: MemoryImage(onePixelPng),
          ),
        ),
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));

    expect(find.byType(ContentPlaceholder), findsAtLeastNWidgets(1));
    expect(find.textContaining('offline'), findsNothing);
    expect(find.textContaining('No titles'), findsNothing);
  });
}
