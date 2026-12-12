/// FR-021: nothing a person acts on is smaller than the floor for the
/// distance they are acting from.
///
/// Two halves. A structural half, which says every control in the app is
/// built from the one widget that applies the floor — because a floor
/// applied by each author is a floor applied by most authors. And a
/// rendered half, which walks the real screens and measures, because a
/// minimum constraint can still be defeated by a parent that gives it
/// less room than it asked for.
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart' hide Title;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/app/di.dart';
import 'package:manga_reader/data/http/rate_limiter.dart';
import 'package:manga_reader/design/focus/pressable.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/design/tokens/density_tokens.dart';
import 'package:manga_reader/domain/model/chapter.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/paged_result.dart';
import 'package:manga_reader/domain/model/source_result.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/ui/browse/browse_screen.dart';
import 'package:manga_reader/ui/browse/providers.dart';
import 'package:manga_reader/ui/detail/detail_screen.dart';
import 'package:manga_reader/ui/detail/providers.dart';

import '../support/source_scan.dart';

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

PagedResult<Title> page(int count) => PagedResult<Title>.last(<Title>[
      for (int i = 0; i < count; i++)
        Title(
          id: TitleId(source, 't$i'),
          name: 'Title $i',
          coverRef: 'https://covers.test/$i.png',
          description: 'A description.',
          tags: const <String>['Drama'],
        ),
    ]);

List<Chapter> chapters(int count) => <Chapter>[
      for (int i = 0; i < count; i++)
        Chapter(
          id: ChapterId(titleId, 'c$i'),
          number: i + 1.0,
          name: 'Chapter $i',
          publishedAt: DateTime.utc(2026, 1, 1),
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

  Widget browse() => ProviderScope(
        overrides: [
          appComponentsProvider.overrideWithValue(app),
          // The chapter line is its own test's subject
          // (highlight_enrichment_test); here it would reach the source.
          newestChapterProvider.overrideWith((Ref ref, TitleId id) async => null),
          popularProvider.overrideWith(
              (Ref ref) async => Ok<PagedResult<Title>>(page(6))),
          latestProvider.overrideWith(
              (Ref ref) async => Ok<PagedResult<Title>>(page(6))),
        ],
        child: MaterialApp(
          theme: AppTheme.build(brightness: Brightness.dark),
          home: BrowseScreen(
            onOpenTitle: (Title t, String p) {},
            onOpenSearch: () {},
            imageOverride: MemoryImage(onePixelPng),
          ),
        ),
      );

  Widget detail() => ProviderScope(
        overrides: [
          appComponentsProvider.overrideWithValue(app),
          // The chapter line is its own test's subject
          // (highlight_enrichment_test); here it would reach the source.
          newestChapterProvider.overrideWith((Ref ref, TitleId id) async => null),
          titleDetailProvider(titleId).overrideWith(
              (Ref ref) async => Ok<Title>(page(1).items.first)),
          chaptersProvider(titleId).overrideWith(
              (Ref ref) async => Ok<List<Chapter>>(chapters(8))),
        ],
        child: MaterialApp(
          theme: AppTheme.build(brightness: Brightness.dark),
          home: DetailScreen(
            titleId: titleId,
            onOpenChapter: (Chapter c) {},
            imageOverride: MemoryImage(onePixelPng),
          ),
        ),
      );

  Future<void> tall(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  void measureAll(WidgetTester tester, double floor) {
    final Finder controls = find.byType(Pressable);
    expect(controls, findsAtLeastNWidgets(1),
        reason: 'A screen with no controls is not evidence of anything.');
    for (final Element element in controls.evaluate()) {
      final Size size = tester.getSize(find.byElementPredicate(
        (Element e) => identical(e, element),
      ));
      final String label =
          (element.widget as Pressable).semanticLabel ?? 'unnamed';
      expect(size.height, greaterThanOrEqualTo(floor),
          reason: '"$label" is ${size.height} tall');
      expect(size.width, greaterThanOrEqualTo(floor),
          reason: '"$label" is ${size.width} wide');
    }
  }

  testWidgets('every control on browse meets the touch floor',
      (WidgetTester tester) async {
    await tall(tester);
    await tester.pumpWidget(browse());
    await tester.pumpAndSettle();

    final double floor = AppTheme.build(brightness: Brightness.dark)
        .extension<DensityTokens>()!
        .minimumTarget;
    expect(floor, greaterThanOrEqualTo(44));
    measureAll(tester, floor);
  });

  testWidgets('every control on the detail screen meets it too',
      (WidgetTester tester) async {
    await tall(tester);
    await tester.pumpWidget(detail());
    await tester.pumpAndSettle();

    measureAll(
      tester,
      AppTheme.build(brightness: Brightness.dark)
          .extension<DensityTokens>()!
          .minimumTarget,
    );
  });

  test('controls are built from the one widget that applies the floor', () {
    // The structural half. A bare InkWell or GestureDetector is a
    // control that answers to nobody: no floor, no focus ring, no
    // semantic label unless its author remembered all three.
    final List<String> offenders = scanCode(
      Directory('lib/ui'),
      RegExp(r'\bInkWell\(|\bGestureDetector\(|\bTextButton\(|\bElevatedButton\('),
      skip: <String>{
        // The tile is the other control in the system. It carries its
        // own detector because its highlight also drives the ambient
        // palette, and its size is the density profile's tile size
        // rather than the target floor.
        'lib/ui/browse/cover_tile.dart',
        // The reader's tap zones are thirds of the screen, not controls.
        // They have no visual affordance to give a focus ring to, no
        // size to hold to a floor — they are already vastly above it —
        // and giving them one would draw a ring around a third of a
        // page. They are named and announced for a screen reader, and
        // the same intents are bound to the keyboard, which is what
        // FR-026 and FR-027 actually ask for.
        'lib/ui/reader/reader_screen.dart',
      },
    );
    expect(
      offenders,
      isEmpty,
      reason: 'Build it with Pressable, which applies the minimum target, '
          'the focus indicator and the semantics in one place.',
    );
  });
}
