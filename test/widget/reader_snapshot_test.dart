/// What the reader records so Browse can offer to continue (feature 004,
/// contracts/continue-reading.md, Writes).
library;

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart' hide Title;
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/app/di.dart';
import 'package:manga_reader/data/http/rate_limiter.dart';
import 'package:manga_reader/data/persistence/reading_progress_dao.dart';
import 'package:manga_reader/domain/model/chapter.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/reading.dart';
import 'package:manga_reader/domain/model/source_result.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/ui/ambient/aurora_backdrop.dart';
import 'package:manga_reader/ui/detail/chapter_label.dart';

import 'reader_harness.dart';
import 'silent_transport.dart';

void main() {
  late AppComponents app;
  late ReadingProgressDao dao;

  setUp(() {
    RateLimiter.resetAll();
    app = AppComponents.build(
      executor: NativeDatabase.memory(),
      transport: Dio()..httpClientAdapter = SilentAdapter(),
    );
    dao = ReadingProgressDao(app.database);
  });
  tearDown(() => app.dispose());

  Future<SourceResult<Title>?> details() async => Ok<Title>(Title(
        id: titleId,
        name: 'Silent Harbor',
        coverRef: 'https://covers.test/harbor.png',
      ));

  /// Newest first, as the source lists them: c2 follows c1.
  final Chapter newer =
      Chapter(id: ChapterId(titleId, 'c2'), number: 13, name: 'The Reply');

  testWidgets('opening a chapter keeps the title for Browse',
      (WidgetTester tester) => inTestTime(tester, () async {
            await openReader(
              tester,
              readerHost(
                app: app,
                pages: pagesOf(5),
                realProgress: true,
                details: details,
              ),
            );
            // A page turn writes the position the snapshot is joined to.
            await tester.tapAt(leftBand(tester));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 50));
            await drainPreload(tester);

            final (ReadingPosition, TitleSnapshot)? recent =
                await dao.mostRecent();
            expect(recent, isNotNull);
            expect(recent!.$2.name, 'Silent Harbor');
            expect(recent.$2.coverRef, 'https://covers.test/harbor.png');
            expect(recent.$1.chapterLabel, chapterLabel(chapterOne));
          }));

  testWidgets('finishing a chapter with another after it offers that one',
      (WidgetTester tester) => inTestTime(tester, () async {
            await openReader(
              tester,
              readerHost(
                app: app,
                pages: pagesOf(2),
                realProgress: true,
                details: details,
                sequence: <Chapter>[newer, chapterOne],
              ),
            );
            await tester.tapAt(leftBand(tester));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 50));
            await drainPreload(tester);

            final (ReadingPosition, TitleSnapshot)? recent =
                await dao.mostRecent();
            expect(recent!.$1.finished, isTrue);
            expect(recent.$2.nextChapter, newer.id);
            expect(recent.$2.nextChapterLabel, chapterLabel(newer));
          }));

  testWidgets('opening the offered chapter withdraws the offer',
      (WidgetTester tester) => inTestTime(tester, () async {
            await dao.recordTitle(titleId, name: 'Silent Harbor');
            await dao.recordNext(chapterId, label: 'Chapter 12: The Letter');
            await openReader(
              tester,
              readerHost(app: app, pages: pagesOf(5), realProgress: true),
            );
            await tester.tapAt(leftBand(tester));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 50));
            await drainPreload(tester);

            expect((await dao.mostRecent())!.$2.nextChapter, isNull);
          }));

  testWidgets('a failing details request does not interrupt reading',
      (WidgetTester tester) => inTestTime(tester, () async {
            // Reported, quietly, rather than swallowed — and not allowed
            // to become the reader's problem.
            final List<FlutterErrorDetails> reported = <FlutterErrorDetails>[];
            final void Function(FlutterErrorDetails)? previous = FlutterError.onError;
            FlutterError.onError = reported.add;
            addTearDown(() => FlutterError.onError = previous);

            await openReader(
              tester,
              readerHost(
                app: app,
                pages: pagesOf(5),
                realProgress: true,
                details: () async => throw StateError('no details today'),
              ),
            );
            await tester.tapAt(leftBand(tester));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 50));
            expect(await positionIndicator(tester, 5), '2 / 5');
            await drainPreload(tester);

            // The page was still recorded; only the snapshot is missing.
            expect((await dao.positionFor(chapterId))!.page, 1);
            expect(await dao.mostRecent(), isNull);
            expect(reported.single.silent, isTrue);
            FlutterError.onError = previous;
          }));

  testWidgets('the reader never draws Aurora (spec FR-020)',
      (WidgetTester tester) => inTestTime(tester, () async {
            await openReader(
              tester,
              readerHost(app: app, pages: pagesOf(3), details: details),
            );
            expect(find.byType(AuroraBackdrop), findsNothing);
            expect(find.byType(AmbientAurora), findsNothing);
            await drainPreload(tester);
          }));
}
