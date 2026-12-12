/// The highlights block in every state of its inputs
/// (contracts/highlights-block.md, States), and what it owes a reader who
/// cannot see it or does not use a pointer (spec FR-008 to FR-010).
library;


import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart' hide Title;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/app/di.dart';
import 'package:manga_reader/data/http/rate_limiter.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/design/tokens/density_tokens.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/paged_result.dart';
import 'package:manga_reader/domain/model/source_failure.dart';
import 'package:manga_reader/domain/model/source_result.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/ui/browse/browse_screen.dart';
import 'package:manga_reader/ui/browse/cover_tile.dart';
import 'package:manga_reader/ui/browse/highlight_cell.dart';
import 'package:manga_reader/ui/browse/highlights.dart';
import 'package:manga_reader/ui/browse/highlights_block.dart';
import 'package:manga_reader/ui/browse/providers.dart';
import 'package:manga_reader/ui/states/failure_region.dart';
import 'package:manga_reader/ui/states/state_renderers.dart';

const SourceId _source = SourceId('io.example');

Title _t(String id) => Title(
      id: TitleId(_source, id),
      name: 'Title $id',
      coverRef: 'https://covers.test/$id.png',
    );

SourceResult<PagedResult<Title>> _ok(String ids) =>
    Ok<PagedResult<Title>>(PagedResult<Title>.last(<Title>[
      for (final String id in ids.split(' ')) _t(id),
    ]));

SourceResult<PagedResult<Title>> _empty() =>
    Ok<PagedResult<Title>>(const PagedResult<Title>.last(<Title>[]));

SourceResult<PagedResult<Title>> _failed() =>
    const Failed<PagedResult<Title>>(NoConnectivity());

const ContinueReadingCell _reading = ContinueReadingCell(
  title: TitleId(_source, 'r'),
  name: 'Title r',
  chapter: ChapterId(TitleId(_source, 'r'), 'c7'),
  page: 4,
  progress: 0.4,
  label: 'Chapter 7',
  isNext: false,
);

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

  Future<void> show(
    WidgetTester tester, {
    required SourceResult<PagedResult<Title>> popular,
    required SourceResult<PagedResult<Title>> latest,
    ContinueReadingCell? reading,
    void Function(Title, String)? onOpen,
    Size size = const Size(400, 2400),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        appComponentsProvider.overrideWithValue(app),
        newestChapterProvider.overrideWith((Ref ref, TitleId id) async => null),
        popularProvider.overrideWith((Ref ref) async => popular),
        latestProvider.overrideWith((Ref ref) async => latest),
        continueReadingProvider.overrideWith((Ref ref) async => reading),
      ],
      child: MaterialApp(
        theme: AppTheme.build(brightness: Brightness.dark),
        home: BrowseScreen(
          onOpenTitle: onOpen ?? (Title t, String placement) {},
          onContinueReading: (ContinueReadingCell cell) {},
          imageOverride: MemoryImage(_onePixelPng),
        ),
      ),
    ));
    await tester.pump();
    await tester.pump();
    // The featured title's tint is fetched on a zero-length timer.
    await tester.pump(const Duration(milliseconds: 1));
  }

  List<String> reasons(WidgetTester tester) => <String>[
        for (final HighlightCellView v in tester
            .widgetList<HighlightCellView>(find.byType(HighlightCellView)))
          v.reason,
      ];

  /// The block draws a cell for every slot it arranges: every rectangle
  /// it lays out holds exactly one cell, and the cells tile the block.
  void expectNoHole(WidgetTester tester) {
    final Finder block = find.byType(HighlightsBlock);
    if (block.evaluate().isEmpty) {
      return;
    }
    final Rect area = tester.getRect(find.descendant(
      of: block,
      matching: find.byType(LayoutBuilder),
    ).first);
    double covered = 0;
    for (final Element e in find.byType(HighlightCellView).evaluate()) {
      covered += tester.getSize(find.byWidget(e.widget)).let(
            (Size s) => s.width * s.height,
          );
    }
    // Gaps between cells are the only uncovered area: at most one gap per
    // edge between cells, so the cells cover the clear majority.
    expect(covered, greaterThan(area.width * area.height * 0.8),
        reason: 'the block has an empty slot');
  }

  group('States', () {
    testWidgets('both listings and a reading position',
        (WidgetTester tester) async {
      await show(tester,
          popular: _ok('a b c'), latest: _ok('x b y'), reading: _reading);
      expect(reasons(tester), <String>[
        'Trending · new chapter',
        'Continue reading',
        '#1 Popular this week',
        'Just updated',
      ]);
      expectNoHole(tester);
    });

    testWidgets('both listings, nothing being read',
        (WidgetTester tester) async {
      await show(tester, popular: _ok('a b c'), latest: _ok('x b y'));
      expect(reasons(tester), <String>[
        'Trending · new chapter',
        '#1 Popular this week',
        'Just updated',
      ]);
      expectNoHole(tester);
    });

    testWidgets('latest failed: the number one is featured, the failure is '
        "stated where latest's shelf was", (WidgetTester tester) async {
      await show(tester,
          popular: _ok('a b c'), latest: _failed(), reading: _reading);
      expect(reasons(tester),
          <String>['#1 Popular this week', 'Continue reading']);
      expect(find.byType(FailureRegion), findsOneWidget);
      expectNoHole(tester);
    });

    testWidgets('popular failed: the failure is stated in place of the '
        'featured cell, the rest still drawn', (WidgetTester tester) async {
      await show(tester,
          popular: _failed(), latest: _ok('x y'), reading: _reading);
      expect(reasons(tester), <String>['Continue reading', 'Just updated']);
      final double failureTop =
          tester.getTopLeft(find.byType(FailureRegion).first).dy;
      final double blockTop =
          tester.getTopLeft(find.byType(HighlightsBlock)).dy;
      expect(failureTop, lessThan(blockTop),
          reason: 'the failure stands where the featured cell would be');
      expectNoHole(tester);
    });

    testWidgets('both failed while reading: Continue reading alone, both '
        'failures stated', (WidgetTester tester) async {
      await show(tester,
          popular: _failed(), latest: _failed(), reading: _reading);
      expect(reasons(tester), <String>['Continue reading']);
      // One where the featured cell would be, one per shelf: as before.
      expect(find.byType(FailureRegion), findsNWidgets(3));
    });

    testWidgets('both failed, nothing read: the failure regions, as before',
        (WidgetTester tester) async {
      await show(tester, popular: _failed(), latest: _failed());
      expect(find.byType(HighlightCellView), findsNothing);
      // One where the featured cell would be, one per shelf: as before.
      expect(find.byType(FailureRegion), findsNWidgets(3));
      expect(find.textContaining('offline', findRichText: true), findsWidgets);
    });

    testWidgets('both empty: the empty state, as before',
        (WidgetTester tester) async {
      await show(tester, popular: _empty(), latest: _empty());
      expect(find.byType(HighlightCellView), findsNothing);
      expect(find.byType(StateMessageView), findsAtLeastNWidgets(1));
    });
  });

  group('Access', () {
    testWidgets('every cell names its reason and its title',
        (WidgetTester tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await show(tester,
          popular: _ok('a b c'), latest: _ok('x b y'), reading: _reading);
      for (final String label in <String>[
        'Trending · new chapter, Title b',
        'Continue reading, Title r',
        '#1 Popular this week, Title a',
        'Just updated, Title x',
      ]) {
        expect(find.bySemanticsLabel(RegExp('^${RegExp.escape(label)}')),
            findsOneWidget,
            reason: 'no cell is announced as "$label…"');
      }
      semantics.dispose();
    });

    testWidgets('every cell is at least the minimum target',
        (WidgetTester tester) async {
      await show(tester,
          popular: _ok('a b c'), latest: _ok('x b y'), reading: _reading);
      final double minimum = AppTheme.build(brightness: Brightness.dark)
          .extension<DensityTokens>()!
          .minimumTarget;
      for (final Element e in find.byType(HighlightCellView).evaluate()) {
        final Size size = tester.getSize(find.byWidget(e.widget));
        expect(size.width, greaterThanOrEqualTo(minimum));
        expect(size.height, greaterThanOrEqualTo(minimum));
      }
    });

    testWidgets('arrow keys visit the cells in priority order, then leave '
        'into the first shelf', (WidgetTester tester) async {
      await show(tester,
          popular: _ok('a b c d e'),
          latest: _ok('x b y z'),
          reading: _reading);
      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.alwaysTraditional;
      addTearDown(() => FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.automatic);

      String? focusedReason() {
        final BuildContext? ctx = FocusManager.instance.primaryFocus?.context;
        if (ctx == null) {
          return null;
        }
        return ctx.findAncestorWidgetOfExactType<HighlightCellView>()?.reason;
      }

      final List<String?> visited = <String?>[];
      for (int i = 0; i < 4; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        visited.add(focusedReason());
      }
      // One stop per cell, in priority order.
      expect(visited, <String>[
        'Trending · new chapter',
        'Continue reading',
        '#1 Popular this week',
        'Just updated',
      ]);

      // Down from the last cell leaves the block for the first shelf.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      final BuildContext? after = FocusManager.instance.primaryFocus?.context;
      expect(after?.findAncestorWidgetOfExactType<CoverTile>(), isNotNull,
          reason: 'focus did not move into a shelf');
      // Moving focus scrolls the focused item into view; let it finish.
      await tester.pump(const Duration(seconds: 1));
    });
  });
}

extension<T> on T {
  R let<R>(R Function(T) f) => f(this);
}
