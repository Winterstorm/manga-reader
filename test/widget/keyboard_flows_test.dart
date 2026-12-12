/// SC-001 and FR-017: every flow completes with a keyboard alone.
///
/// This walks the app the way someone with no pointer walks it — tab to
/// move, arrows to move within a row, Enter to act — and asserts that
/// each step actually happened. It is the test that would have caught
/// "the tile looks focusable but nothing opens it", which is invisible
/// to anyone testing with a mouse.
///
/// It also stands in for the gamepad. Arrow keys and a directional pad
/// both arrive as `DirectionalFocusIntent`, so a flow that completes
/// here is a flow the third density profile inherits rather than has to
/// re-solve.
library;

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart' hide Title;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/app/di.dart';
import 'package:manga_reader/data/http/rate_limiter.dart';
import 'package:manga_reader/design/focus/pressable.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/domain/model/chapter.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/paged_result.dart';
import 'package:manga_reader/domain/model/source_result.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/ui/browse/browse_screen.dart';
import 'package:manga_reader/ui/browse/providers.dart';
import 'package:manga_reader/ui/detail/detail_screen.dart';
import 'package:manga_reader/ui/detail/providers.dart';
import 'package:manga_reader/ui/shell/focus.dart';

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

void main() {
  late AppComponents app;

  setUp(() {
    RateLimiter.resetAll();
    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;
    app = AppComponents.build(
      executor: NativeDatabase.memory(),
      transport: Dio()..httpClientAdapter = _SilentAdapter(),
    );
  });
  tearDown(() {
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.automatic;
    app.dispose();
  });

  Future<void> tall(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Widget browse({
    void Function(Title, String)? onOpen,
    VoidCallback? onSearch,
  }) =>
      ProviderScope(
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
          // The same wrapper the real app installs around every route.
          home: DirectionalFocus(
            child: BrowseScreen(
              onOpenTitle: onOpen,
              onOpenSearch: onSearch,
              imageOverride: MemoryImage(onePixelPng),
            ),
          ),
        ),
      );

  /// Tabs until [test] holds, or gives up. Returns whether it got there.
  Future<bool> tabUntil(
    WidgetTester tester,
    bool Function() test, {
    int limit = 40,
  }) async {
    for (int i = 0; i < limit; i++) {
      if (test()) {
        return true;
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }
    return test();
  }

  testWidgets('tab reaches something focusable on browse',
      (WidgetTester tester) async {
    await tall(tester);
    await tester.pumpWidget(browse(onOpen: (Title t, String p) {},
        onSearch: () {}));
    await tester.pumpAndSettle();

    expect(FocusManager.instance.primaryFocus?.hasPrimaryFocus ?? false,
        isTrue);
    final bool reached = await tabUntil(
      tester,
      () => FocusManager.instance.primaryFocus?.context != null,
    );
    expect(reached, isTrue, reason: 'Nothing on browse takes keyboard focus.');
  });

  testWidgets('a keyboard can open the search surface',
      (WidgetTester tester) async {
    bool searched = false;
    await tall(tester);
    await tester.pumpWidget(browse(
      onOpen: (Title t, String p) {},
      onSearch: () => searched = true,
    ));
    await tester.pumpAndSettle();

    // Tabbed to by name rather than by count: which control is nth in
    // the traversal is a layout detail, and a test that hard-codes it
    // breaks every time a shelf is added without telling us anything.
    final bool reached = await tabUntil(
      tester,
      () =>
          FocusManager.instance.primaryFocus?.context
              ?.findAncestorWidgetOfExactType<Pressable>()
              ?.semanticLabel ==
          'Search',
    );
    expect(reached, isTrue, reason: 'No tab order reaches the search bar.');

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(searched, isTrue,
        reason: 'Search is focusable but Enter does not open it.');
  });

  testWidgets('a keyboard can open a title from a shelf',
      (WidgetTester tester) async {
    Title? opened;
    await tall(tester);
    await tester.pumpWidget(browse(
      onOpen: (Title t, String p) => opened = t,
      onSearch: () {},
    ));
    await tester.pumpAndSettle();

    // Tab past the search bar and the hero's Open button to a tile.
    final bool arrived = await tabUntil(tester, () {
      final BuildContext? c = FocusManager.instance.primaryFocus?.context;
      return c != null &&
          c.findAncestorWidgetOfExactType<BrowseScreen>() != null &&
          find
              .descendant(
                of: find.byType(BrowseScreen),
                matching: find.byType(Focus),
              )
              .evaluate()
              .isNotEmpty;
    });
    expect(arrived, isTrue);

    // Walk forward until Enter actually opens something. Which control
    // holds focus after n tabs is a layout detail; that *some* sequence
    // of tabs and Enter opens a title is the requirement.
    for (int i = 0; i < 30 && opened == null; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      if (opened != null) {
        break;
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }

    expect(opened, isNotNull,
        reason: 'No keyboard path opens a title from browse.');
  });

  testWidgets('arrow keys move focus along a shelf',
      (WidgetTester tester) async {
    // FR-019, and the gamepad's inheritance: the arrow key and the
    // directional pad produce the same intent, so this is the test that
    // covers both.
    await tall(tester);
    await tester.pumpWidget(browse(onOpen: (Title t, String p) {},
        onSearch: () {}));
    await tester.pumpAndSettle();

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    final FocusNode? first = FocusManager.instance.primaryFocus;

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();

    expect(FocusManager.instance.primaryFocus, isNot(same(first)),
        reason: 'Arrow keys move nothing, so a directional pad will not '
            'either.');
  });

  testWidgets('a keyboard can open a chapter from the detail screen',
      (WidgetTester tester) async {
    Chapter? opened;
    await tall(tester);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        appComponentsProvider.overrideWithValue(app),
          // The chapter line is its own test's subject
          // (highlight_enrichment_test); here it would reach the source.
          newestChapterProvider.overrideWith((Ref ref, TitleId id) async => null),
        titleDetailProvider(titleId)
            .overrideWith((Ref ref) async => Ok<Title>(page(1).items.first)),
        chaptersProvider(titleId).overrideWith((Ref ref) async =>
            Ok<List<Chapter>>(<Chapter>[
              Chapter(id: ChapterId(titleId, 'c0'), number: 1, name: 'One'),
              Chapter(id: ChapterId(titleId, 'c1'), number: 2, name: 'Two'),
            ])),
      ],
      child: MaterialApp(
        theme: AppTheme.build(brightness: Brightness.dark),
        home: DirectionalFocus(
          child: DetailScreen(
            titleId: titleId,
            onOpenChapter: (Chapter c) => opened = c,
            imageOverride: MemoryImage(onePixelPng),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    for (int i = 0; i < 20 && opened == null; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
    }

    expect(opened, isNotNull,
        reason: 'A chapter list that cannot be read with a keyboard is a '
            'reader nobody can use without a mouse.');
  });
}
