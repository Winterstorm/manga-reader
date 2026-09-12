/// Coming back to where reading stopped (FR-013, FR-013a).
///
/// Two different questions that a single stored pointer would confuse:
/// where a *chapter* was left, and which chapter a *title* continues
/// from. The second is a query over the first, never a second record —
/// two records disagree the first time one of them is written and the
/// other is not.
library;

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
import 'package:manga_reader/domain/model/reading.dart';
import 'package:manga_reader/domain/model/source_result.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/ui/browse/providers.dart';
import 'package:manga_reader/ui/detail/detail_screen.dart';
import 'package:manga_reader/ui/detail/providers.dart';
import 'package:manga_reader/ui/reader/providers.dart';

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

  testWidgets('reopening a chapter lands on the page it was left on',
      (WidgetTester tester) => inTestTime(tester, () async {
            await openReader(
              tester,
              readerHost(
                app: app,
                pages: pagesOf(10),
                position: ReadingPosition(
                  chapter: chapterId,
                  page: 6,
                  updatedAt: clock.now(),
                ),
              ),
            );

            expect(await positionIndicator(tester, 10), '7 / 10');
            await drainPreload(tester);
          }));

  testWidgets('a stored page past the end of a shorter chapter still opens',
      (WidgetTester tester) => inTestTime(tester, () async {
            // A source can re-cut a chapter. Landing on a page that no
            // longer exists must open the chapter at its last page, not
            // fail to open it.
            await openReader(
              tester,
              readerHost(
                app: app,
                pages: pagesOf(3),
                position: ReadingPosition(
                  chapter: chapterId,
                  page: 40,
                  updatedAt: clock.now(),
                ),
              ),
            );

            expect(await positionIndicator(tester, 3), '3 / 3');
            await drainPreload(tester);
          }));

  Widget detailHost({ReadingPosition? resume, void Function(Chapter)? onOpen}) =>
      ProviderScope(
        overrides: [
          appComponentsProvider.overrideWithValue(app),
          titleDetailProvider(titleId).overrideWith((Ref ref) async =>
              Ok<Title>(Title(
                id: titleId,
                name: 'Silent Harbor',
                status: PublicationStatus.ongoing,
              ))),
          chaptersProvider(titleId)
              .overrideWith((Ref ref) async => Ok<List<Chapter>>(three)),
          resumeProvider(titleId).overrideWith((Ref ref) async => resume),
          finishedChaptersProvider(titleId)
              .overrideWith((Ref ref) async => const <ChapterId>{}),
        ],
        child: MaterialApp(
          theme: AppTheme.build(brightness: Brightness.dark),
          home: DetailScreen(titleId: titleId, onOpenChapter: onOpen),
        ),
      );

  testWidgets('a title offers to continue from the chapter last read',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final List<Chapter> opened = <Chapter>[];
    await tester.pumpWidget(detailHost(
      resume: ReadingPosition(
        chapter: olderChapter(11).id,
        page: 3,
        updatedAt: clock.now(),
      ),
      onOpen: opened.add,
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    await tester.tap(
        find.bySemanticsLabel(RegExp(r'^Continue reading Chapter 11')));
    await tester.pump();

    expect(opened.single.id, olderChapter(11).id,
        reason: 'the chapter the reader was last in, not the newest one');
  });

  testWidgets('a title nobody has read offers nothing to continue',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(detailHost());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.bySemanticsLabel(RegExp('^Continue reading')), findsNothing);
  });
}
