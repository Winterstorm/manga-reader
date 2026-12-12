/// FR-008 and FR-009: one written screen, correct at both built
/// distances and at whatever text size the reader has chosen.
///
/// The density profile is decided from the *input device*, not from the
/// operating system. "It is macOS, therefore a pointer" is wrong in both
/// directions — an iPad with a trackpad is a pointer, a Windows
/// convertible folded flat is not — and the cost of getting it wrong is
/// not cosmetic: the profile sets the minimum size of everything a
/// person acts on.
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
import 'package:manga_reader/design/tokens/density_tokens.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/paged_result.dart';
import 'package:manga_reader/domain/model/source_result.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/ui/browse/browse_screen.dart';
import 'package:manga_reader/ui/browse/cover_tile.dart';
import 'package:manga_reader/ui/browse/providers.dart';
import 'package:manga_reader/ui/shell/density.dart';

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

PagedResult<Title> page(int count) => PagedResult<Title>.last(<Title>[
      for (int i = 0; i < count; i++)
        Title(
          id: TitleId(source, 't$i'),
          name: 'A title whose name is long enough to need both of the '
              'two lines the tile reserves for it',
          coverRef: 'https://covers.test/$i.png',
          description: 'A description.',
          tags: const <String>['Drama'],
        ),
    ]);

void main() {
  group('choosing the profile', () {
    const Size phone = Size(390, 844);
    const Size desktop = Size(1440, 900);

    test('a mouse means a pointer, whatever the platform says', () {
      // The iPad-with-a-trackpad case the operating system gets wrong.
      expect(
        resolveDensityProfile(
          window: phone,
          mouseConnected: true,
          platform: TargetPlatform.iOS,
        ),
        DensityProfile.pointer,
      );
    });

    test('no mouse on a phone means touch', () {
      expect(
        resolveDensityProfile(
          window: phone,
          mouseConnected: false,
          platform: TargetPlatform.android,
        ),
        DensityProfile.touch,
      );
    });

    test('a desktop window at desk size is a pointer without a mouse', () {
      expect(
        resolveDensityProfile(
          window: desktop,
          mouseConnected: false,
          platform: TargetPlatform.macOS,
        ),
        DensityProfile.pointer,
      );
    });

    test('a desktop window shrunk to phone size is being used like one', () {
      // The convertible folded flat. With no pointer attached and a
      // window this small, finger-sized targets are the right answer.
      expect(
        resolveDensityProfile(
          window: phone,
          mouseConnected: false,
          platform: TargetPlatform.windows,
        ),
        DensityProfile.touch,
      );
    });

    test('each profile keeps the floor its own distance requires', () {
      // FR-021's 44 is about a thumb at arm's length. A pointer is
      // aimed, and holding it to a thumb's floor would make a desktop
      // window of controls look like a phone held at the wrong
      // distance — so the pointer floor is smaller, but never below the
      // 24 logical pixels a pointer target still needs to be hittable.
      DensityTokens tokensFor(DensityProfile profile) =>
          AppTheme.build(brightness: Brightness.dark, density: profile)
              .extension<DensityTokens>()!;

      expect(tokensFor(DensityProfile.touch).minimumTarget,
          greaterThanOrEqualTo(44));
      expect(tokensFor(DensityProfile.pointer).minimumTarget,
          greaterThanOrEqualTo(24));
      expect(
        tokensFor(DensityProfile.pointer).minimumTarget,
        lessThan(tokensFor(DensityProfile.touch).minimumTarget),
      );
    });
  });

  group('one screen at several sizes', () {
    late AppComponents app;

    setUp(() {
      RateLimiter.resetAll();
      app = AppComponents.build(
        executor: NativeDatabase.memory(),
        transport: Dio()..httpClientAdapter = _SilentAdapter(),
      );
    });
    tearDown(() => app.dispose());

    Widget host({
      DensityProfile profile = DensityProfile.touch,
      double textScale = 1,
    }) =>
        ProviderScope(
          overrides: [
            appComponentsProvider.overrideWithValue(app),
          // The chapter line is its own test's subject
          // (highlight_enrichment_test); here it would reach the source.
          newestChapterProvider.overrideWith((Ref ref, TitleId id) async => null),
            popularProvider.overrideWith(
                (Ref ref) async => Ok<PagedResult<Title>>(page(8))),
            latestProvider.overrideWith(
                (Ref ref) async => Ok<PagedResult<Title>>(page(8))),
          ],
          child: MaterialApp(
            theme: AppTheme.build(
              brightness: Brightness.dark,
              density: profile,
            ),
            home: Builder(
              builder: (BuildContext context) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(textScale)),
                child: BrowseScreen(
                  onOpenTitle: (Title t, String p) {},
                  onOpenSearch: () {},
                  imageOverride: MemoryImage(onePixelPng),
                ),
              ),
            ),
          ),
        );

    Future<void> sized(WidgetTester tester, Size size) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }

    for (final MapEntry<String, Size> window in <String, Size>{
      'a phone': const Size(390, 2000),
      'a desktop window': const Size(1440, 2000),
      // Narrower than any phone: a split-screen pane, or a very old
      // device. It must render rather than overflow.
      'narrower than a phone': const Size(280, 2000),
    }.entries) {
      testWidgets('browse renders with no overflow at ${window.key}',
          (WidgetTester tester) async {
        await sized(tester, window.value);
        await tester.pumpWidget(host());
        await tester.pumpAndSettle();

        expect(find.byType(CoverTile), findsAtLeastNWidgets(1));
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('the tile reservation grows with the reader\'s text size',
        (WidgetTester tester) async {
      // FR-009. The tile reserves two lines for its label; if that
      // reservation is a constant, the largest text setting clips the
      // name or overflows the shelf. It is computed from the scaler,
      // and this is what says so.
      await sized(tester, const Size(390, 2000));
      await tester.pumpWidget(host());
      await tester.pumpAndSettle();
      final double atOne = tester.getSize(find.byType(CoverTile).first).height;

      await tester.pumpWidget(host(textScale: 2));
      await tester.pumpAndSettle();
      final double atTwo = tester.getSize(find.byType(CoverTile).first).height;

      expect(atTwo, greaterThan(atOne));
      expect(tester.takeException(), isNull);
    });

    testWidgets('the pointer profile draws a denser tile than touch',
        (WidgetTester tester) async {
      // One written screen, two distances: the difference has to come
      // from the tokens rather than from a second layout.
      await sized(tester, const Size(1440, 2000));
      await tester.pumpWidget(host());
      await tester.pumpAndSettle();
      final Size touch = tester.getSize(find.byType(CoverTile).first);

      await tester.pumpWidget(host(profile: DensityProfile.pointer));
      await tester.pumpAndSettle();
      final Size pointer = tester.getSize(find.byType(CoverTile).first);

      expect(pointer.width, isNot(equals(touch.width)));
    });
  });
}
