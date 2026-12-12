/// FR-023: a failure replaces the region that failed, and nothing else.
///
/// Two shapes of the same rule, and the second is the one usually got
/// wrong. A *region* failing must not take the screen — that is easy to
/// believe and easy to test. A *later page* failing must not discard the
/// pages already on screen — and the natural implementation does exactly
/// that, because the obvious thing to do with a failed request is to put
/// the whole list into a failed state.
///
/// Which means the reader who scrolled through two hundred covers loses
/// all of them because the two hundred and first page timed out.
library;

import 'dart:typed_data';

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
import 'package:manga_reader/ui/browse/cover_tile.dart';
import 'package:manga_reader/ui/browse/providers.dart';
import 'package:manga_reader/ui/detail/detail_screen.dart';
import 'package:manga_reader/ui/detail/providers.dart';
import 'package:manga_reader/ui/states/failure_region.dart';

const SourceId source = SourceId('io.example');
final TitleId titleId = TitleId(source, 't0');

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

Title titled(String id, String name) => Title(
      id: TitleId(source, id),
      name: name,
      coverRef: 'https://covers.test/$id.png',
      tags: const <String>['Drama'],
    );

PagedResult<Title> page(int count, {String prefix = 'Title'}) =>
    PagedResult<Title>.last(<Title>[
      for (int i = 0; i < count; i++) titled('$prefix$i', '$prefix $i'),
    ]);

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

  Future<void> tall(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('one shelf failing leaves the other one browsable',
      (WidgetTester tester) async {
    await tall(tester);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        appComponentsProvider.overrideWithValue(app),
          // The chapter line is its own test's subject
          // (highlight_enrichment_test); here it would reach the source.
          newestChapterProvider.overrideWith((Ref ref, TitleId id) async => null),
        popularProvider.overrideWith((Ref ref) async =>
            const Failed<PagedResult<Title>>(NoConnectivity())),
        latestProvider.overrideWith((Ref ref) async =>
            Ok<PagedResult<Title>>(page(6, prefix: 'Survivor'))),
      ],
      child: MaterialApp(
        theme: AppTheme.build(brightness: Brightness.dark),
        home: BrowseScreen(imageOverride: MemoryImage(onePixelPng)),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.byType(FailureRegion), findsAtLeastNWidgets(1));
    expect(find.byType(CoverTile), findsAtLeastNWidgets(1),
        reason: 'The surviving shelf was taken down with the failed one.');
    expect(find.textContaining('Survivor'), findsAtLeastNWidgets(1));
  });

  testWidgets('a failed shelf still says which shelf it was',
      (WidgetTester tester) async {
    // A bare message in a column of shelves belongs to no shelf in
    // particular, and the reader cannot tell what they lost.
    await tall(tester);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        appComponentsProvider.overrideWithValue(app),
          // The chapter line is its own test's subject
          // (highlight_enrichment_test); here it would reach the source.
          newestChapterProvider.overrideWith((Ref ref, TitleId id) async => null),
        popularProvider.overrideWith(
            (Ref ref) async => Ok<PagedResult<Title>>(page(4))),
        latestProvider.overrideWith((Ref ref) async =>
            const Failed<PagedResult<Title>>(NoConnectivity())),
      ],
      child: MaterialApp(
        theme: AppTheme.build(brightness: Brightness.dark),
        home: BrowseScreen(imageOverride: MemoryImage(onePixelPng)),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Recently updated'), findsOneWidget);
  });

  testWidgets('a failed shelf occupies the space its content would have',
      (WidgetTester tester) async {
    // FR-013 applied to failure: the shelves below a broken one must not
    // shift up, or the reader's thumb lands on the wrong thing.
    await tall(tester);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        appComponentsProvider.overrideWithValue(app),
          // The chapter line is its own test's subject
          // (highlight_enrichment_test); here it would reach the source.
          newestChapterProvider.overrideWith((Ref ref, TitleId id) async => null),
        popularProvider.overrideWith(
            (Ref ref) async => Ok<PagedResult<Title>>(page(4))),
        latestProvider.overrideWith((Ref ref) async =>
            const Failed<PagedResult<Title>>(NoConnectivity())),
      ],
      child: MaterialApp(
        theme: AppTheme.build(brightness: Brightness.dark),
        home: BrowseScreen(imageOverride: MemoryImage(onePixelPng)),
      ),
    ));
    await tester.pumpAndSettle();

    final double shelfHeight =
        tester.getSize(find.byType(CoverTile).first).height;
    final double failedHeight =
        tester.getSize(find.byType(FailureRegion)).height;
    expect(failedHeight, closeTo(shelfHeight, 1),
        reason: 'The failed shelf is a different height from a working '
            'one, so everything below it moved.');
  });

  testWidgets('a failed chapter list leaves the title on screen',
      (WidgetTester tester) async {
    // The detail screen's version. A reader who can still see what they
    // opened has somewhere to go back from; a reader looking at a bare
    // error does not even know what failed.
    await tall(tester);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        appComponentsProvider.overrideWithValue(app),
          // The chapter line is its own test's subject
          // (highlight_enrichment_test); here it would reach the source.
          newestChapterProvider.overrideWith((Ref ref, TitleId id) async => null),
        titleDetailProvider(titleId).overrideWith(
            (Ref ref) async => Ok<Title>(titled('t0', 'Silent Harbor'))),
        chaptersProvider(titleId).overrideWith((Ref ref) async =>
            const Failed<List<Chapter>>(SourceUnreachable(cause: 'HTTP 503'))),
      ],
      child: MaterialApp(
        theme: AppTheme.build(brightness: Brightness.dark),
        home: DetailScreen(
          titleId: titleId,
          imageOverride: MemoryImage(onePixelPng),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Silent Harbor'), findsAtLeastNWidgets(1));
    expect(find.textContaining("isn't responding"), findsOneWidget);
    // FR-025 at the point that matters: the cause carried a status code
    // and the reader must not see it.
    expect(find.textContaining('503'), findsNothing);
  });

  testWidgets('a failed title leaves the chapter list alone',
      (WidgetTester tester) async {
    await tall(tester);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        appComponentsProvider.overrideWithValue(app),
          // The chapter line is its own test's subject
          // (highlight_enrichment_test); here it would reach the source.
          newestChapterProvider.overrideWith((Ref ref, TitleId id) async => null),
        titleDetailProvider(titleId).overrideWith(
            (Ref ref) async => const Failed<Title>(NoConnectivity())),
        chaptersProvider(titleId).overrideWith((Ref ref) async =>
            Ok<List<Chapter>>(<Chapter>[
              Chapter(id: ChapterId(titleId, 'c1'), number: 1, name: 'One'),
            ])),
      ],
      child: MaterialApp(
        theme: AppTheme.build(brightness: Brightness.dark),
        home: DetailScreen(
          titleId: titleId,
          imageOverride: MemoryImage(onePixelPng),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.textContaining('offline'), findsOneWidget);
    expect(find.textContaining('One'), findsAtLeastNWidgets(1),
        reason: 'The chapters loaded fine and were thrown away anyway.');
  });
}
