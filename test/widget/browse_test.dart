/// The browse surface in all four of its states (FR-022, FR-023).
library;

import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:manga_reader/data/http/rate_limiter.dart';
import 'package:flutter/material.dart' hide Title;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/app/di.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/domain/model/paged_result.dart';
import 'package:manga_reader/domain/model/source_failure.dart';
import 'package:manga_reader/domain/model/source_result.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/ui/browse/browse_screen.dart';
import 'package:manga_reader/ui/browse/providers.dart';
import 'package:manga_reader/ui/browse/cover_tile.dart';
import 'package:manga_reader/ui/browse/hero_panel.dart';
import 'package:manga_reader/ui/states/state_renderers.dart';

/// Titles built directly rather than fetched from the fake source.
///
/// Awaiting the fake inside `testWidgets` deadlocks: its `Future.delayed`
/// waits on a clock only `pump` advances, and a test that awaits before it
/// pumps waits forever. The data here is the point of these tests, not
/// where it came from.
List<Title> titles(int count) => <Title>[
      for (int i = 0; i < count; i++)
        Title(
          id: TitleId(const SourceId('io.example'), 'title-$i'),
          name: 'Title $i',
          coverRef: 'https://covers.test/$i.png',
          tags: const <String>['fixture'],
          description: 'A title used to exercise the browse surface.',
        ),
    ];

Ok<PagedResult<Title>> page(int count) => Ok<PagedResult<Title>>(
      PagedResult<Title>.last(titles(count)),
    );

/// A one-pixel PNG: enough for a decoder, and instant.
final Uint8List onePixelPng = Uint8List.fromList(<int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

/// Answers every request with a 404 immediately. Covers are not what these
/// tests are about, and a real client would make them the slowest part.
class _SilentAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async =>
      ResponseBody.fromBytes(<int>[], 404);

  @override
  void close({bool force = false}) {}
}

Widget host(
  AppComponents app, {
  SourceResult<PagedResult<Title>>? popular,
  SourceResult<PagedResult<Title>>? latest,
  Duration? delay,
  void Function(Title)? onOpen,
}) {
  Future<SourceResult<PagedResult<Title>>> serve(
          SourceResult<PagedResult<Title>>? r) async {
    if (delay != null) {
      await Future<void>.delayed(delay);
    }
    return r ?? Ok<PagedResult<Title>>(const PagedResult<Title>.last(<Title>[]));
  }

  return ProviderScope(
    overrides: [
      appComponentsProvider.overrideWithValue(app),
      popularProvider.overrideWith((Ref ref) => serve(popular)),
      latestProvider.overrideWith((Ref ref) => serve(latest)),
    ],
    child: MaterialApp(
      theme: AppTheme.build(brightness: Brightness.dark),
      home: BrowseScreen(
        onOpenTitle:
            onOpen == null ? null : (Title t, String placement) => onOpen(t),
        // Covers are not what these tests are about; a synchronous image
        // keeps the shelf renderable without driving the fetch pipeline.
        imageOverride: MemoryImage(onePixelPng),
      ),
    ),
  );
}

void main() {
  late AppComponents app;

  /// A window tall enough for a hero and two shelves. The default test
  /// surface is 800x600, which puts the shelves below the fold, and a
  /// sliver that is off-screen is never built — so a test would be looking
  /// for widgets that correctly do not exist yet.
  Future<void> useTallWindow(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  setUp(() {
    RateLimiter.resetAll();
    // A transport that answers nothing, so a cover never reaches the real
    // network and pumpAndSettle never waits on a DNS lookup.
    app = AppComponents.build(
      executor: NativeDatabase.memory(),
      transport: Dio()..httpClientAdapter = _SilentAdapter(),
    );
  });
  tearDown(() => app.dispose());

  testWidgets('loading shows placeholders of the final size, not a spinner',
      (WidgetTester tester) async {
    await useTallWindow(tester);
    // FR-013: the shape of what is coming, so nothing moves when it lands.
    await tester.pumpWidget(host(app, delay: const Duration(seconds: 1)));
    await tester.pump();
    expect(find.byType(ContentPlaceholder), findsAtLeastNWidgets(1));
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('content renders a hero and shelves of tiles',
      (WidgetTester tester) async {
    await useTallWindow(tester);
    await tester.pumpWidget(host(app, popular: page(6), latest: page(6)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byType(HeroPanel), findsOneWidget);
    expect(find.byType(CoverTile), findsAtLeastNWidgets(1));
  });

  testWidgets('a failure is shown in place with a way forward',
      (WidgetTester tester) async {
    await useTallWindow(tester);
    await tester.pumpWidget(host(
      app,
      popular: const Failed<PagedResult<Title>>(NoConnectivity()),
      latest: const Failed<PagedResult<Title>>(NoConnectivity()),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byType(StateMessageView), findsAtLeastNWidgets(1));
    expect(find.textContaining('offline', findRichText: true), findsWidgets);
  });

  testWidgets('one shelf failing does not take the other with it',
      (WidgetTester tester) async {
    await useTallWindow(tester);
    // FR-023: a failure replaces the region that failed, and nothing else.
    await tester.pumpWidget(host(
      app,
      popular: page(6),
      latest: const Failed<PagedResult<Title>>(SourceUnreachable()),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byType(CoverTile), findsAtLeastNWidgets(1),
        reason: 'the healthy shelf disappeared when the other one failed');
    expect(find.byType(StateMessageView), findsAtLeastNWidgets(1));
  });

  testWidgets('an empty result says nothing matched rather than looking broken',
      (WidgetTester tester) async {
    await useTallWindow(tester);
    await tester.pumpWidget(host(app));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(StateMessageView), findsAtLeastNWidgets(1));
  });

  testWidgets('opening a tile reports the title, not an index',
      (WidgetTester tester) async {
    await useTallWindow(tester);
    Title? opened;
    await tester.pumpWidget(host(
      app,
      popular: page(6),
      latest: page(6),
      onOpen: (Title t) => opened = t,
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    await tester.tap(find.byType(CoverTile).first);
    expect(opened, isNotNull);
  });

  testWidgets('the search affordance is reachable from browse',
      (WidgetTester tester) async {
    await useTallWindow(tester);
    // FR-006a: without navigating away from the surface you are on.
    await tester.pumpWidget(host(app));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    // Through the widget tree rather than the semantics tree: the label is
    // asserted in the accessibility pass of User Story 3, where semantics
    // are switched on deliberately.
    expect(find.text('Search'), findsAtLeastNWidgets(1));
    expect(find.byIcon(Icons.search), findsOneWidget);
  });
}
