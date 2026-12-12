/// FR-020: every control has a name a screen reader can say.
///
/// The failure this exists for is the icon-only button. It is obvious on
/// screen and silent to a screen reader, and nobody who can see it will
/// ever notice — which is precisely why it needs a test rather than a
/// review.
///
/// The check walks the rendered semantics tree rather than the source,
/// because what matters is what actually reaches the platform: a label
/// written on a widget that a parent then excludes is not a label.
library;

import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart' hide Title;
import 'package:flutter/rendering.dart';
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

/// Every button on screen, with the name a screen reader would read.
List<String> unnamedButtons(WidgetTester tester) {
  final List<String> unnamed = <String>[];
  void walk(SemanticsNode node) {
    final SemanticsData data = node.getSemanticsData();
    final bool isButton = data.flagsCollection.isButton;
    if (isButton && data.label.trim().isEmpty) {
      unnamed.add(node.toStringDeep());
    }
    node.visitChildren((SemanticsNode child) {
      walk(child);
      return true;
    });
  }

  // The semantics owner hangs off a child of the root pipeline owner,
  // not off the root itself. Reading it from the root returns null and
  // the walk then silently examines nothing — which is exactly what the
  // "finds a nameless button when there is one" test below is for.
  SemanticsNode? root;
  void findOwner(PipelineOwner owner) {
    root ??= owner.semanticsOwner?.rootSemanticsNode;
    owner.visitChildren(findOwner);
  }

  findOwner(tester.binding.rootPipelineOwner);
  final SemanticsNode? found = root;
  if (found != null) {
    walk(found);
  }
  return unnamed;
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

  Future<void> tall(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('no button on browse is nameless', (WidgetTester tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await tall(tester);

    await tester.pumpWidget(ProviderScope(
      overrides: [
        appComponentsProvider.overrideWithValue(app),
          // The chapter line is its own test's subject
          // (highlight_enrichment_test); here it would reach the source.
          newestChapterProvider.overrideWith((Ref ref, TitleId id) async => null),
        popularProvider
            .overrideWith((Ref ref) async => Ok<PagedResult<Title>>(page(6))),
        latestProvider
            .overrideWith((Ref ref) async => Ok<PagedResult<Title>>(page(6))),
      ],
      child: MaterialApp(
        theme: AppTheme.build(brightness: Brightness.dark),
        home: BrowseScreen(
          onOpenTitle: (Title t, String p) {},
          onOpenSearch: () {},
          imageOverride: MemoryImage(onePixelPng),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(unnamedButtons(tester), isEmpty,
        reason: 'A control that is obvious on screen and silent to a '
            'screen reader is invisible to exactly one group of people.');
    // Disposed in the body, not in a tear-down: the binding checks for
    // live handles before tear-downs run.
    handle.dispose();
  });

  testWidgets('no button on the detail screen is nameless',
      (WidgetTester tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await tall(tester);

    await tester.pumpWidget(ProviderScope(
      overrides: [
        appComponentsProvider.overrideWithValue(app),
          // The chapter line is its own test's subject
          // (highlight_enrichment_test); here it would reach the source.
          newestChapterProvider.overrideWith((Ref ref, TitleId id) async => null),
        titleDetailProvider(titleId)
            .overrideWith((Ref ref) async => Ok<Title>(page(1).items.first)),
        chaptersProvider(titleId).overrideWith(
          (Ref ref) async => Ok<List<Chapter>>(<Chapter>[
            // A chapter that tells us nothing still has to be announceable.
            Chapter(id: ChapterId(titleId, 'c0')),
            Chapter(id: ChapterId(titleId, 'c1'), number: 2),
          ]),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.build(brightness: Brightness.dark),
        home: DetailScreen(
          titleId: titleId,
          onOpenChapter: (Chapter c) {},
          imageOverride: MemoryImage(onePixelPng),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(unnamedButtons(tester), isEmpty);
    handle.dispose();
  });

  testWidgets('a selected control announces that it is selected',
      (WidgetTester tester) async {
    // Drawing a filter as "on" without saying so leaves a screen-reader
    // user unable to tell an applied filter from an offered one.
    final SemanticsHandle handle = tester.ensureSemantics();

    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.build(brightness: Brightness.dark),
      home: Scaffold(
        body: Pressable(
          onPressed: () {},
          semanticLabel: 'Ongoing',
          selected: true,
          builder: (BuildContext context, bool highlighted) =>
              const SizedBox.square(dimension: 44),
        ),
      ),
    ));

    expect(
      tester.getSemantics(find.byType(Pressable)),
      matchesSemantics(
        label: 'Ongoing',
        isButton: true,
        isSelected: true,
        hasSelectedState: true,
        isEnabled: true,
        hasEnabledState: true,
        hasTapAction: true,
        hasFocusAction: true,
        isFocusable: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('the check finds a nameless button when there is one',
      (WidgetTester tester) async {
    // Proving the walk works. Without this the two tests above pass just
    // as happily against a semantics tree that was never built.
    final SemanticsHandle handle = tester.ensureSemantics();

    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.build(brightness: Brightness.dark),
      home: Scaffold(
        body: Semantics(
          button: true,
          container: true,
          child: const SizedBox.square(dimension: 44),
        ),
      ),
    ));

    expect(unnamedButtons(tester), isNotEmpty);
    handle.dispose();
  });
}
