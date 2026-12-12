/// FR-015: with motion off, the app is still, not broken.
///
/// The failure this guards against is specific and common. Arrival
/// animations usually start at opacity zero. Collapse the duration to
/// nothing but keep the starting state, and every animated element is now
/// permanently invisible — the app has not become still, it has become
/// empty. So these tests do not check that nothing moves; they check that
/// everything is *there*, and that every flow still completes.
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
import 'package:manga_reader/design/motion/motion.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/paged_result.dart';
import 'package:manga_reader/domain/model/source_result.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/ui/browse/browse_screen.dart';
import 'package:manga_reader/ui/browse/cover_tile.dart';
import 'package:manga_reader/ui/browse/highlights_block.dart';
import 'package:manga_reader/ui/browse/providers.dart';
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

void main() {
  late AppComponents app;

  Widget host({
    required bool reduced,
    bool loading = false,
    void Function(Title, String)? onOpen,
  }) =>
      ProviderScope(
        overrides: [
          appComponentsProvider.overrideWithValue(app),
          // The chapter line is its own test's subject
          // (highlight_enrichment_test); here it would reach the source.
          newestChapterProvider.overrideWith((Ref ref, TitleId id) async => null),
          popularProvider.overrideWith((Ref ref) async {
            if (loading) {
              return Completer<SourceResult<PagedResult<Title>>>().future;
            }
            return Ok<PagedResult<Title>>(page(6));
          }),
          latestProvider.overrideWith((Ref ref) async =>
              Ok<PagedResult<Title>>(page(6))),
        ],
        child: MaterialApp(
          theme: AppTheme.build(brightness: Brightness.dark),
          home: Builder(
            builder: (BuildContext context) => MediaQuery(
              // Copied, not constructed: a MediaQueryData built from
              // scratch has no size, so the screen lays out at zero and
              // every finder comes back empty for the wrong reason.
              data: MediaQuery.of(context)
                  .copyWith(disableAnimations: reduced),
              child: BrowseScreen(
                onOpenTitle: onOpen,
                imageOverride: MemoryImage(onePixelPng),
              ),
            ),
          ),
        ),
      );

  Future<void> tall(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  setUp(() {
    RateLimiter.resetAll();
    app = AppComponents.build(
      executor: NativeDatabase.memory(),
      transport: Dio()..httpClientAdapter = _SilentAdapter(),
    );
  });
  tearDown(() => app.dispose());

  testWidgets('with motion off, content is fully visible on the first frame',
      (WidgetTester tester) async {
    // The trap: an arrival animation that starts at zero opacity and has
    // its duration collapsed to zero still starts at zero opacity. This
    // asserts the end state is reached, which is the whole of FR-015.
    await tall(tester);
    await tester.pumpWidget(host(reduced: true));
    await tester.pump();

    expect(find.byType(CoverTile), findsAtLeastNWidgets(1));
    for (final AnimatedOpacity o
        in tester.widgetList<AnimatedOpacity>(find.byType(AnimatedOpacity))) {
      expect(o.opacity, 1, reason: 'Something is permanently invisible.');
    }
    for (final AnimatedSlide s
        in tester.widgetList<AnimatedSlide>(find.byType(AnimatedSlide))) {
      expect(s.offset, Offset.zero, reason: 'Something is parked off-place.');
    }
  });

  testWidgets('with motion on, content still ends up fully visible',
      (WidgetTester tester) async {
    await tall(tester);
    await tester.pumpWidget(host(reduced: false));
    await tester.pumpAndSettle();

    for (final AnimatedOpacity o
        in tester.widgetList<AnimatedOpacity>(find.byType(AnimatedOpacity))) {
      expect(o.opacity, 1);
    }
    expect(find.byType(HighlightsBlock), findsOneWidget);
  });

  testWidgets('a loading placeholder with motion off does not animate',
      (WidgetTester tester) async {
    // A still placeholder of the right size is a perfectly good loading
    // state. What it must not be is absent.
    await tall(tester);
    await tester.pumpWidget(host(reduced: true, loading: true));
    await tester.pump();

    expect(find.byType(ContentPlaceholder), findsAtLeastNWidgets(1));
    // Scoped to the placeholder: the route itself owns a FadeTransition
    // and a bare finder would be measuring Flutter, not us.
    expect(
      find.descendant(
        of: find.byType(ContentPlaceholder).first,
        matching: find.byType(FadeTransition),
      ),
      findsNothing,
    );
  });

  testWidgets('a loading placeholder with motion on breathes',
      (WidgetTester tester) async {
    await tall(tester);
    await tester.pumpWidget(host(reduced: false, loading: true));
    await tester.pump();

    expect(find.byType(ContentPlaceholder), findsAtLeastNWidgets(1));
    expect(
      find.descendant(
        of: find.byType(ContentPlaceholder).first,
        matching: find.byType(FadeTransition),
      ),
      findsOneWidget,
    );
    // Left mid-pulse on purpose: a repeating animation must not keep the
    // test binding waiting, and pumpAndSettle on one would hang forever.
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets('a tile still answers focus when travel is off',
      (WidgetTester tester) async {
    // Reduced motion removes the scale. The focus ring is not motion, so
    // it stays — otherwise turning motion off would take the only signal
    // that a tile is interactive with it.
    await tall(tester);
    // With no open callback a tile is correctly not focusable, so this
    // case has to give it something to do.
    await tester.pumpWidget(host(
      reduced: true,
      onOpen: (Title title, String placement) {},
    ));
    await tester.pump();

    // FocusableActionDetector only raises the focus highlight when the
    // highlight mode is the keyboard one, which is exactly the case this
    // requirement is about.
    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;
    addTearDown(() => FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.automatic);

    final Finder tile = find.byType(CoverTile).first;
    expect(
      tester
          .widget<Respond>(
              find.descendant(of: tile, matching: find.byType(Respond)))
          .active,
      isFalse,
    );

    // The detector's Focus is the only one in the tile that takes focus;
    // the InkWell's is declined so the tile is a single Tab stop. Its
    // node is reached from a context just inside it — the InkWell's —
    // because a Focus widget builds its own node rather than holding one.
    Focus.of(tester.element(
      find.descendant(of: tile, matching: find.byType(InkWell)),
    )).requestFocus();
    await tester.pump();

    final Respond after = tester.widget<Respond>(
      find.descendant(of: tile, matching: find.byType(Respond)),
    );
    expect(after.active, isTrue, reason: 'Focus produced no response.');

    // The response with travel off is the ring, not the scale.
    expect(after.lift * MotionSpec.of(
      tester.element(find.byType(CoverTile).first),
      MotionRole.continuity,
    ).amplitude, 0);

    // The featured title's tint is derived from its cover, fetched through
    // the silent transport on a zero-length timer. Let it land rather than
    // leave it pending when the tree goes away.
    await tester.pump(const Duration(milliseconds: 1));
  });
}
