/// The detail view and its chapter list.
///
/// The interesting cases are the dishonest ones: chapters that tell us
/// nothing about themselves. Feature 001 refused to invent a number or a
/// date, and this is where that refusal either survives or gets quietly
/// undone by a widget that wants a tidy row.
library;

import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart' hide Title;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/app/di.dart';
import 'package:manga_reader/data/http/rate_limiter.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/domain/model/chapter.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/source_failure.dart';
import 'package:manga_reader/domain/model/source_result.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/ui/browse/providers.dart';
import 'package:manga_reader/ui/detail/detail_screen.dart';
import 'package:manga_reader/ui/detail/providers.dart';
import 'package:manga_reader/ui/states/state_renderers.dart';

const SourceId source = SourceId('io.example');
final TitleId titleId = TitleId(source, 't1');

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

Title aTitle({String? description}) => Title(
      id: titleId,
      name: 'Silent Harbor',
      coverRef: 'https://covers.test/a.png',
      description: description,
      authors: const <String>['An Author'],
      tags: const <String>['Drama'],
      status: PublicationStatus.ongoing,
    );

List<Chapter> manyChapters(int count) => <Chapter>[
      for (int i = 0; i < count; i++)
        Chapter(
          id: ChapterId(titleId, 'c$i'),
          number: i + 1.0,
          name: 'Chapter name $i',
          publishedAt: DateTime.utc(2026, 1, 1),
          scanlator: 'A Group',
        ),
    ];

void main() {
  late AppComponents app;

  Widget host({
    SourceResult<Title>? detail,
    SourceResult<List<Chapter>>? chapters,
  }) =>
      ProviderScope(
        overrides: [
          appComponentsProvider.overrideWithValue(app),
          titleDetailProvider(titleId).overrideWith(
              (Ref ref) async => detail ?? Ok<Title>(aTitle())),
          chaptersProvider(titleId).overrideWith((Ref ref) async =>
              chapters ?? Ok<List<Chapter>>(manyChapters(3))),
        ],
        child: MaterialApp(
          theme: AppTheme.build(brightness: Brightness.dark),
          home: DetailScreen(
            titleId: titleId,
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
    app = AppComponents.build(
      executor: NativeDatabase.memory(),
      transport: Dio()..httpClientAdapter = _SilentAdapter(),
    );
  });
  tearDown(() => app.dispose());

  testWidgets('a title shows what it is without scrolling',
      (WidgetTester tester) async {
    await tall(tester);
    await tester.pumpWidget(host());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    // Twice is correct: the cover's fallback carries the name too, until
    // its image arrives. That is the tile staying readable, not a bug.
    expect(find.text('Silent Harbor'), findsAtLeastNWidgets(1));
    expect(find.text('An Author'), findsOneWidget);
    expect(find.text('Ongoing'), findsOneWidget);
  });

  testWidgets('an empty description does not collapse the layout',
      (WidgetTester tester) async {
    await tall(tester);
    await tester.pumpWidget(host(detail: Ok<Title>(aTitle())));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.takeException(), isNull);
    expect(find.text('Silent Harbor'), findsAtLeastNWidgets(1));
  });

  group('chapters that tell us nothing about themselves', () {
    testWidgets('no number falls back to the name, not to an invented number',
        (WidgetTester tester) async {
      await tall(tester);
      await tester.pumpWidget(host(
        chapters: Ok<List<Chapter>>(<Chapter>[
          Chapter(id: ChapterId(titleId, 'x'), name: 'Extra'),
        ]),
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Extra'), findsOneWidget);
      expect(find.textContaining('Chapter 1'), findsNothing,
          reason: 'a number was invented for a chapter that had none');
    });

    testWidgets('neither number nor name says so, and does not invent one',
        (WidgetTester tester) async {
      await tall(tester);
      await tester.pumpWidget(host(
        chapters: Ok<List<Chapter>>(<Chapter>[
          Chapter(id: ChapterId(titleId, 'x')),
        ]),
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Unnumbered chapter'), findsOneWidget);
      expect(find.textContaining('#1 in this list'), findsOneWidget);
    });

    testWidgets('an unnumbered chapter cannot be confused with a numbered one',
        (WidgetTester tester) async {
      // Found by a golden. The fallback used to read 'Chapter
      // <position>', so a list holding a real chapter 1 and an
      // unnumbered chapter in position 1 drew two rows saying exactly
      // "Chapter 1" — feature 001's refusal to invent a chapter number,
      // quietly reinvented one layer up as a number that collides.
      await tall(tester);
      await tester.pumpWidget(host(
        chapters: Ok<List<Chapter>>(<Chapter>[
          Chapter(id: ChapterId(titleId, 'a'), number: 2, name: 'Two'),
          Chapter(id: ChapterId(titleId, 'b'), number: 1),
          Chapter(id: ChapterId(titleId, 'c')),
        ]),
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Chapter 1'), findsOneWidget,
          reason: 'Two rows claim to be the same chapter.');
      expect(find.text('Unnumbered chapter'), findsOneWidget);
    });

    testWidgets('a date is read from the injected clock, not the wall clock',
        (WidgetTester tester) async {
      // Found by a golden that passed on the day it was generated and
      // failed on the next one. A widget whose output depends on
      // DateTime.now() cannot be photographed, and the same reasoning
      // already put clock.now() in the rate limiter.
      await tall(tester);
      await withClock(Clock.fixed(DateTime.utc(2026, 9, 11, 12)), () async {
        await tester.pumpWidget(host(
          chapters: Ok<List<Chapter>>(<Chapter>[
            Chapter(
              id: ChapterId(titleId, 'x'),
              number: 1,
              name: 'One',
              publishedAt: DateTime.utc(2026, 9, 1),
            ),
          ]),
        ));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
      });

      expect(find.textContaining('10 days ago'), findsOneWidget);
    });

    testWidgets('an absent date shows nothing rather than a guess',
        (WidgetTester tester) async {
      await tall(tester);
      await tester.pumpWidget(host(
        chapters: Ok<List<Chapter>>(<Chapter>[
          Chapter(id: ChapterId(titleId, 'x'), number: 1, name: 'One'),
        ]),
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.textContaining('ago'), findsNothing);
      expect(find.textContaining('today'), findsNothing);
    });
  });

  testWidgets('a chapter list of three thousand builds lazily',
      (WidgetTester tester) async {
    await tall(tester);
    await tester.pumpWidget(host(chapters: Ok<List<Chapter>>(manyChapters(3000))));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    // A sliver list that materialised every row would have built three
    // thousand InkWells. Only what fits is built.
    final int built = tester.widgetList(find.byType(InkWell)).length;
    expect(built, lessThan(200),
        reason: 'the list materialised $built rows, so it is not lazy');
    expect(built, greaterThan(0));
  });

  testWidgets('a failed chapter list leaves the title header alone',
      (WidgetTester tester) async {
    await tall(tester);
    await tester.pumpWidget(host(
      chapters: const Failed<List<Chapter>>(NoConnectivity()),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Silent Harbor'), findsAtLeastNWidgets(1),
        reason: 'a chapter failure took the whole screen with it');
    expect(find.byType(StateMessageView), findsOneWidget);
  });
}
