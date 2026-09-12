/// What has been read, and undoing that (FR-014, FR-014a, FR-014b).
///
/// The undo is not a nicety. Marking every earlier chapter read when a
/// later one is finished is a guess, and it is wrong for anyone who
/// jumps to the newest chapter of a running series — which is most
/// people, most of the time. A guess that cannot be undone is worse than
/// no guess.
library;

import 'package:clock/clock.dart';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/app/di.dart';
import 'package:manga_reader/data/http/rate_limiter.dart';
import 'package:manga_reader/data/persistence/reading_progress_dao.dart';
import 'package:manga_reader/design/focus/pressable.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/domain/model/chapter.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/ui/detail/chapter_list.dart';

import 'reader_harness.dart';
import 'silent_transport.dart';

void main() {
  late AppComponents app;

  setUp(() {
    RateLimiter.resetAll();
    app = AppComponents.build(
      executor: NativeDatabase.memory(),
      transport: Dio()..httpClientAdapter = SilentAdapter(),
    );
  });
  tearDown(() => app.dispose());

  final List<Chapter> three = <Chapter>[
    chapterOne,
    olderChapter(11),
    olderChapter(10),
  ];

  /// Every label the list offers a pointer or a keyboard, which is how
  /// this file asks what the list is saying without reaching into its
  /// styling.
  List<String> labels(WidgetTester tester) => tester
      .widgetList<Pressable>(find.byType(Pressable))
      .map((Pressable p) => p.semanticLabel ?? '')
      .toList();

  Widget host({
    Set<ChapterId> finished = const <ChapterId>{},
    void Function(Chapter chapter, {required bool read})? onSetRead,
  }) =>
      MaterialApp(
        theme: AppTheme.build(brightness: Brightness.dark),
        home: Scaffold(
          body: CustomScrollView(
            slivers: <Widget>[
              ChapterList(
                chapters: three,
                finished: finished,
                onSetRead: onSetRead,
              ),
            ],
          ),
        ),
      );

  testWidgets('a chapter published yesterday says yesterday',
      (WidgetTester tester) async {
    // "1 days ago" is the kind of thing that makes an app feel
    // unfinished before anyone can say why, and it is one branch.
    await withClock(Clock.fixed(DateTime.utc(2026, 9, 12, 12)), () async {
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.build(brightness: Brightness.dark),
        home: Scaffold(
          body: CustomScrollView(
            slivers: <Widget>[
              ChapterList(chapters: <Chapter>[
                Chapter(
                  id: ChapterId(titleId, 'y'),
                  number: 5,
                  publishedAt: DateTime.utc(2026, 9, 11, 4),
                ),
                Chapter(
                  id: ChapterId(titleId, 'd'),
                  number: 4,
                  publishedAt: DateTime.utc(2026, 9, 8, 4),
                ),
              ]),
            ],
          ),
        ),
      ));
      await tester.pump();

      expect(find.textContaining('yesterday'), findsOneWidget);
      expect(find.textContaining('4 days ago'), findsOneWidget);
      expect(find.textContaining('1 days ago'), findsNothing);
    });
  });

  testWidgets('a read chapter says so, and an unread one does not',
      (WidgetTester tester) async {
    await tester.pumpWidget(host(finished: <ChapterId>{chapterOne.id}));
    await tester.pump();

    expect(labels(tester).where((String l) => l.contains('read')).length,
        greaterThan(0));
    expect(
      labels(tester),
      contains(allOf(contains('Chapter 12'), contains('read'))),
    );
    expect(
      labels(tester).where(
        (String l) => l.contains('Chapter 11') && l.endsWith(', read'),
      ),
      isEmpty,
    );
  });

  testWidgets('the row still opens the chapter it names',
      (WidgetTester tester) async {
    // The toggle is a control inside a control: the row opens the
    // chapter, and the switch on its right does not. Nesting them is
    // how a list stops responding to the tap it exists for.
    final List<Chapter> opened = <Chapter>[];
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.build(brightness: Brightness.dark),
      home: Scaffold(
        body: CustomScrollView(
          slivers: <Widget>[
            ChapterList(
              chapters: three,
              finished: <ChapterId>{chapterOne.id},
              onOpen: opened.add,
              onSetRead: (Chapter chapter, {required bool read}) {},
            ),
          ],
        ),
      ),
    ));
    await tester.pump();

    await tester.tap(find.text('Chapter 12  The Letter'));
    await tester.pump();
    expect(opened.single.id, chapterOne.id);

    // And the switch is not the row: tapping it must not open anything.
    await tester.tap(find.bySemanticsLabel(
        RegExp(r'^Mark Chapter 11.*as read$')));
    await tester.pump();
    expect(opened, hasLength(1));
  });

  testWidgets('any chapter can be set back to unread',
      (WidgetTester tester) async {
    final List<(Chapter, bool)> asked = <(Chapter, bool)>[];
    await tester.pumpWidget(host(
      finished: <ChapterId>{chapterOne.id},
      onSetRead: (Chapter chapter, {required bool read}) =>
          asked.add((chapter, read)),
    ));
    await tester.pump();

    await tester.tap(find.bySemanticsLabel(
        RegExp(r'^Mark Chapter 12.*as unread$')));
    await tester.pump();

    expect(asked, hasLength(1));
    expect(asked.single.$1.id, chapterOne.id);
    expect(asked.single.$2, isFalse);
  });

  testWidgets('an unread chapter can be marked read',
      (WidgetTester tester) async {
    final List<(Chapter, bool)> asked = <(Chapter, bool)>[];
    await tester.pumpWidget(host(
      onSetRead: (Chapter chapter, {required bool read}) =>
          asked.add((chapter, read)),
    ));
    await tester.pump();

    await tester
        .tap(find.bySemanticsLabel(RegExp(r'^Mark Chapter 11.*as read$')));
    await tester.pump();

    expect(asked.single.$2, isTrue);
  });

  testWidgets('finishing a chapter marks every earlier one read',
      (WidgetTester tester) => inTestTime(tester, () async {
            // FR-014a, and the reason FR-014b exists.
            await openReader(
              tester,
              readerHost(app: app, pages: pagesOf(3), sequence: three),
            );

            // To the last page, which is what "read to its end" means.
            await tester.tapAt(leftBand(tester));
            await tester.pump();
            await tester.tapAt(leftBand(tester));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 50));

            expect(await positionIndicator(tester, 3), '3 / 3');

            final Set<ChapterId> finished =
                await ReadingProgressDao(app.database).finishedIn(titleId);
            expect(finished, contains(chapterOne.id));
            expect(finished, contains(olderChapter(11).id));
            expect(finished, contains(olderChapter(10).id));

            await drainPreload(tester);
          }));

  testWidgets('stopping short of the end marks nothing read',
      (WidgetTester tester) => inTestTime(tester, () async {
            await openReader(
              tester,
              readerHost(app: app, pages: pagesOf(3), sequence: three),
            );

            await tester.tapAt(leftBand(tester));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 50));

            expect(
              await ReadingProgressDao(app.database).finishedIn(titleId),
              isEmpty,
              reason: 'page two of three is not the end of anything',
            );

            await drainPreload(tester);
          }));
}
