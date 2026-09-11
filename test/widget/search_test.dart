/// The search surface (FR-006a to FR-006d).
///
/// The case worth writing carefully is the empty one. "Found nothing" and
/// "failed" arrive at this screen through the same call and look alike in
/// code — one is `Ok` with no items, the other is `Failed` — and it is
/// only here that the difference becomes something a person can act on.
/// A test that accepts either would let them collapse.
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
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/paged_result.dart';
import 'package:manga_reader/domain/model/search_filter.dart';
import 'package:manga_reader/domain/model/source_failure.dart';
import 'package:manga_reader/domain/model/source_result.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/ui/browse/cover_tile.dart';
import 'package:manga_reader/ui/browse/providers.dart';
import 'package:manga_reader/ui/search/filters.dart';
import 'package:manga_reader/ui/search/providers.dart';
import 'package:manga_reader/ui/search/search_screen.dart';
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

PagedResult<Title> results(int count) => PagedResult<Title>.last(<Title>[
      for (int i = 0; i < count; i++)
        Title(
          id: TitleId(source, 't$i'),
          name: 'Result $i',
          coverRef: 'https://covers.test/$i.png',
        ),
    ]);

void main() {
  late AppComponents app;

  Widget host({
    required SourceResult<PagedResult<Title>>? outcome,
    List<FilterDefinition> declared = const <FilterDefinition>[],
    List<FilterValue> applied = const <FilterValue>[],
  }) =>
      ProviderScope(
        overrides: [
          appComponentsProvider.overrideWithValue(app),
          declaredFiltersProvider.overrideWithValue(declared),
          searchResultsProvider.overrideWith((Ref ref) async => outcome),
          if (applied.isNotEmpty)
            searchFiltersProvider.overrideWith(() => _FixedFilters(applied)),
        ],
        child: MaterialApp(
          theme: AppTheme.build(brightness: Brightness.dark),
          home: SearchScreen(imageOverride: MemoryImage(onePixelPng)),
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

  testWidgets('results use the shelves tile, not a second layout',
      (WidgetTester tester) async {
    // FR-006b. Asserting the widget type rather than the look is the
    // point: if someone writes a bespoke result card, this fails even if
    // the card happens to look identical today.
    await tall(tester);
    await tester.pumpWidget(host(outcome: Ok<PagedResult<Title>>(results(6))));
    await tester.pump();

    expect(find.byType(CoverTile), findsAtLeastNWidgets(1));
  });

  testWidgets('a query that matched nothing is not a failure',
      (WidgetTester tester) async {
    // FR-006d, the whole of it: the screen must say the search found
    // nothing and must not say the source did anything wrong.
    await tall(tester);
    await tester.pumpWidget(
        host(outcome: Ok<PagedResult<Title>>(results(0))));
    await tester.pump();

    expect(find.byType(StateMessageView), findsOneWidget);
    expect(find.text('No titles match that search'), findsOneWidget);
    // Words from the failure half of the catalogue must be absent.
    expect(find.textContaining("isn't responding"), findsNothing);
    expect(find.textContaining('offline'), findsNothing);
  });

  testWidgets('a failed query says the source failed, not that it is empty',
      (WidgetTester tester) async {
    await tall(tester);
    await tester.pumpWidget(host(
      outcome: const Failed<PagedResult<Title>>(NoConnectivity()),
    ));
    await tester.pump();

    expect(find.byType(StateMessageView), findsOneWidget);
    expect(find.textContaining('offline', findRichText: true), findsWidgets);
  });

  testWidgets('filtered emptiness offers the filters, not a new query',
      (WidgetTester tester) async {
    await tall(tester);
    await tester.pumpWidget(host(
      outcome: Ok<PagedResult<Title>>(results(0)),
      declared: const <FilterDefinition>[
        FilterDefinition(
          key: 'status',
          kind: FilterKind.select,
          label: 'Status',
          options: <String>['Ongoing'],
        ),
      ],
      applied: const <FilterValue>[
        FilterValue(key: 'status', value: 'Ongoing'),
      ],
    ));
    await tester.pump();

    // The catalogue distinguishes these two empties, and so must we: with
    // filters on, the way forward is the filters.
    expect(find.text('Change filters'), findsOneWidget);
  });

  testWidgets('only the filters the source declares are offered',
      (WidgetTester tester) async {
    // FR-006c. The bar renders exactly the list it is handed, and this is
    // the test that says so out loud.
    await tall(tester);
    await tester.pumpWidget(host(
      outcome: Ok<PagedResult<Title>>(results(2)),
      declared: const <FilterDefinition>[
        FilterDefinition(
          key: 'status',
          kind: FilterKind.select,
          label: 'Status',
          options: <String>['Ongoing', 'Completed'],
        ),
      ],
    ));
    await tester.pump();

    expect(find.text('Ongoing'), findsOneWidget);
    expect(find.text('Completed'), findsOneWidget);
    // A filter no source declared must not be inventable from anywhere.
    expect(find.text('Translated only'), findsNothing);
  });

  testWidgets('a toggle filter states its name once, not twice',
      (WidgetTester tester) async {
    // The chip is the label. Heading it with the same words was the first
    // thing that looked wrong when the screen was run on a device.
    await tall(tester);
    await tester.pumpWidget(host(
      outcome: Ok<PagedResult<Title>>(results(1)),
      declared: const <FilterDefinition>[
        FilterDefinition(
          key: 'translated',
          kind: FilterKind.toggle,
          label: 'Translated only',
        ),
      ],
    ));
    await tester.pump();

    expect(find.text('Translated only'), findsOneWidget);
  });

  testWidgets('a source declaring no filters gets no filter row',
      (WidgetTester tester) async {
    await tall(tester);
    await tester.pumpWidget(host(outcome: Ok<PagedResult<Title>>(results(2))));
    await tester.pump();

    expect(find.byType(FilterBar), findsNothing);
  });

  testWidgets('an untouched screen accuses the source of nothing',
      (WidgetTester tester) async {
    // The third state. Before anything is typed there is no result to
    // report, and reporting one would be a lie about a source that has
    // not been asked anything.
    await tall(tester);
    await tester.pumpWidget(host(outcome: null));
    await tester.pump();

    expect(find.byType(StateMessageView), findsNothing);
    expect(find.byType(CoverTile), findsNothing);
  });
}

class _FixedFilters extends SearchFilters {
  _FixedFilters(this._values);

  final List<FilterValue> _values;

  @override
  List<FilterValue> build() => _values;
}
