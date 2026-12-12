/// FR-016: an animation never makes the app wait.
///
/// This is the requirement that separates motion from latency. An
/// animation the app must finish before it responds is a delay wearing an
/// animation's clothes, and it is invisible in review because it looks
/// exactly like the animation working. It shows up only when someone taps
/// twice quickly and the second tap is eaten.
///
/// So these tests act *during* an animation and assert the act takes
/// effect on the next frame, not after the animation's duration.
library;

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
import 'package:manga_reader/design/tokens/motion_tokens.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/paged_result.dart';
import 'package:manga_reader/domain/model/source_result.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/ui/browse/browse_screen.dart';
import 'package:manga_reader/ui/browse/cover_tile.dart';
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
          tags: const <String>['Drama'],
        ),
    ]);

void main() {
  late AppComponents app;
  late List<Title> opened;

  Widget host() => ProviderScope(
        overrides: [
          appComponentsProvider.overrideWithValue(app),
          // The chapter line is its own test's subject
          // (highlight_enrichment_test); here it would reach the source.
          newestChapterProvider.overrideWith((Ref ref, TitleId id) async => null),
          popularProvider.overrideWith(
              (Ref ref) async => Ok<PagedResult<Title>>(page(16))),
          latestProvider.overrideWith(
              (Ref ref) async => Ok<PagedResult<Title>>(page(16))),
        ],
        child: MaterialApp(
          theme: AppTheme.build(brightness: Brightness.dark),
          home: BrowseScreen(
            onOpenTitle: (Title title, String placement) => opened.add(title),
            imageOverride: MemoryImage(onePixelPng),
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
    opened = <Title>[];
    app = AppComponents.build(
      executor: NativeDatabase.memory(),
      transport: Dio()..httpClientAdapter = _SilentAdapter(),
    );
  });
  tearDown(() => app.dispose());

  testWidgets('a tap during the arrival stagger is acted on at once',
      (WidgetTester tester) async {
    await tall(tester);
    await tester.pumpWidget(host());
    await tester.pump();
    // One frame into the shelf filling: later entries are still waiting
    // on their stagger timers.
    await tester.pump(const Duration(milliseconds: 1));

    await tester.tap(find.byType(CoverTile).first, warnIfMissed: false);
    await tester.pump();

    expect(opened, hasLength(1),
        reason: 'The tap waited for an animation to finish.');
    await tester.pumpAndSettle();
  });

  testWidgets('a second tap during the response is not eaten',
      (WidgetTester tester) async {
    await tall(tester);
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();

    await tester.tap(find.byType(CoverTile).first, warnIfMissed: false);
    // Mid-response: the press animation is running.
    await tester.pump(const Duration(milliseconds: 40));
    await tester.tap(find.byType(CoverTile).first, warnIfMissed: false);
    await tester.pump();

    expect(opened, hasLength(2));
    await tester.pumpAndSettle();
  });

  testWidgets('leaving mid-stagger leaves no timer behind',
      (WidgetTester tester) async {
    // The other half of interruptibility, and the one that does not show
    // on screen: a hundred staggered entries scrolled away from must not
    // leave a hundred timers firing into a dead tree. The binding fails
    // the test if any survive, which is why this test's body is short
    // and its value is not.
    await tall(tester);
    await tester.pumpWidget(host());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(brightness: Brightness.dark),
        home: const SizedBox.shrink(),
      ),
    );
    await tester.pump();
  });

  testWidgets('a tile scrolled into view does not animate in',
      (WidgetTester tester) async {
    // T076's finding, kept as a test. A shelf builds lazily, so
    // wrapping every tile in an arrival meant a tile animated when the
    // *reader* moved rather than when content arrived — the shelf
    // dealing cards at whoever scrolled it. Past the staggered window
    // there is no animation at all.
    await tall(tester);
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();

    // Scroll the first shelf sideways, which builds tiles that were
    // never on screen.
    await tester.drag(find.byType(CoverTile).first, const Offset(-600, 0));
    await tester.pumpAndSettle();

    expect(
      find.byWidgetPredicate((Widget w) =>
          w is ContentArrival && w.position > ContentArrival.maxStaggered),
      findsAtLeastNWidgets(1),
      reason: 'Nothing past the staggered window was built, so this test '
          'would pass without proving anything.',
    );

    for (final ContentArrival arrival in tester
        .widgetList<ContentArrival>(find.byType(ContentArrival))) {
      if (arrival.position > ContentArrival.maxStaggered) {
        expect(
          find.descendant(
            of: find.byWidget(arrival),
            matching: find.byType(AnimatedSlide),
          ),
          findsNothing,
          reason: 'Tile ${arrival.position} animated on scroll.',
        );
      }
    }
  });

  testWidgets('the arrival never outlasts the micro-interaction ceiling',
      (WidgetTester tester) async {
    // A stagger is a delay plus a duration, and only the sum is what the
    // reader waits. The cap on staggered entries exists so the sum stays
    // inside the budget however long the shelf is.
    await tall(tester);
    await tester.pumpWidget(host());
    late BuildContext captured;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.build(brightness: Brightness.dark),
      home: Builder(builder: (BuildContext context) {
        captured = context;
        return const SizedBox.shrink();
      }),
    ));

    final MotionTokens m = Theme.of(captured).extension<MotionTokens>()!;
    final MotionSpec spec = MotionSpec.of(captured, MotionRole.progress);
    expect(
      m.stagger * ContentArrival.maxStaggered + spec.duration,
      lessThanOrEqualTo(MotionTokens.microInteractionCeiling),
      reason: 'The last entry of a full stagger arrives too late.',
    );
  });
}
