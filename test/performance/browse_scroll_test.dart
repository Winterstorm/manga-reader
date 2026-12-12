/// Scrolling Browse with Aurora on (feature 004, Principle IV).
///
/// What a widget test can measure honestly is not frame time on a phone:
/// there is no GPU here and the host is far faster than a low-end device.
/// So the assertion is the property the budget depends on — the backdrop
/// is not repainted while content scrolls over it — and the per-frame
/// build, layout and paint time is reported beside the neutral render as
/// a comparison, not as a budget. The budget is measured on a device
/// (quickstart.md).
library;

import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart' hide Title;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/app/di.dart';
import 'package:manga_reader/data/http/rate_limiter.dart';
import 'package:manga_reader/design/ambient/ambient_palette.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/design/theme/treatments.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/paged_result.dart';
import 'package:manga_reader/domain/model/source_result.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/ui/ambient/aurora_backdrop.dart';
import 'package:manga_reader/ui/ambient/providers.dart';
import 'package:manga_reader/ui/browse/browse_screen.dart';
import 'package:manga_reader/ui/browse/providers.dart';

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

SourceResult<PagedResult<Title>> _listing(String prefix) =>
    Ok<PagedResult<Title>>(PagedResult<Title>.last(<Title>[
      for (int i = 0; i < 30; i++)
        Title(
          id: TitleId(const SourceId('io.example'), '$prefix$i'),
          name: 'Title $prefix$i',
        ),
    ]));

void main() {
  late AppComponents app;

  setUp(RateLimiter.resetAll);
  tearDown(() => app.dispose());

  Future<List<int>> scroll(WidgetTester tester, Treatments treatments) async {
    // The treatments live in the composition root, as in the app: the
    // ambient scope rebuilds the theme from them.
    app = AppComponents.build(
      executor: NativeDatabase.memory(),
      treatments: treatments,
      transport: Dio()..httpClientAdapter = _SilentAdapter(),
    );
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        appComponentsProvider.overrideWithValue(app),
        newestChapterProvider.overrideWith((Ref ref, TitleId id) async => null),
        continueReadingProvider.overrideWith((Ref ref) async => null),
        popularProvider.overrideWith((Ref ref) async => _listing('p')),
        latestProvider.overrideWith((Ref ref) async => _listing('l')),
        ambientPaletteProvider.overrideWith(
          (Ref ref, Brightness b) async => decideFromScheme(
            ColorScheme.fromSeed(
                seedColor: const Color(0xFF3A6EA5), brightness: b),
            AppTheme.neutralColours(b),
            aurora: AuroraGeometry(
              peakOpacity: AppTheme.composition.auroraPeakOpacity,
              translucency: Treatments.ambient.translucency,
            ),
          ),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.build(
            brightness: Brightness.dark, treatments: treatments),
        home: BrowseScreen(
          onOpenTitle: (Title t, String p) {},
          imageOverride: MemoryImage(_onePixelPng),
        ),
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    final List<int> micros = <int>[];
    final TestGesture gesture =
        await tester.startGesture(const Offset(200, 600));
    for (int i = 0; i < 60; i++) {
      final Stopwatch watch = Stopwatch()..start();
      await gesture.moveBy(const Offset(0, -12));
      await tester.pump(const Duration(milliseconds: 16));
      micros.add(watch.elapsedMicroseconds);
    }
    await gesture.up();
    await tester.pump(const Duration(seconds: 2));
    return micros;
  }

  int p99(List<int> values) {
    final List<int> sorted = List<int>.of(values)..sort();
    return sorted[(sorted.length * 0.99).floor().clamp(0, sorted.length - 1)];
  }

  testWidgets('the backdrop is not repainted while Browse scrolls',
      (WidgetTester tester) async {
    final List<int> lit = await scroll(tester, Treatments.ambient);
    expect(
      find.byWidgetPredicate(
          (Widget w) => w is CustomPaint && w.painter is AuroraPainter),
      findsOneWidget,
      reason: 'Aurora is not on, so this test would pass without proving '
          'anything',
    );

    final int before = AuroraPainter.debugPaintCount;
    final TestGesture gesture =
        await tester.startGesture(const Offset(200, 400));
    for (int i = 0; i < 30; i++) {
      await gesture.moveBy(const Offset(0, 12));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await tester.pump(const Duration(seconds: 2));
    expect(AuroraPainter.debugPaintCount, before,
        reason: 'scrolling repainted the light');

    debugPrint('browse scroll, Aurora on: p99 ${p99(lit)} µs per frame '
        '(host CPU, not a device budget)');
  });

  testWidgets('for comparison: the same scroll at neutral',
      (WidgetTester tester) async {
    final List<int> plain = await scroll(tester, Treatments.neutral);
    expect(find.byType(AuroraBackdrop), findsOneWidget);
    expect(
      find.byWidgetPredicate(
          (Widget w) => w is CustomPaint && w.painter is AuroraPainter),
      findsNothing,
    );
    debugPrint('browse scroll, neutral: p99 ${p99(plain)} µs per frame '
        '(host CPU, not a device budget)');
  });
}
