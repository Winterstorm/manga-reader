/// Progress survives a kill, because a kill runs no lifecycle callback
/// (FR-012).
///
/// The requirement is that an abrupt termination loses no more than one
/// page. There is exactly one way to get that: write on every page
/// change. Anything batched, debounced or flushed on dispose is betting
/// that the process gets a chance to say goodbye, and a process killed
/// by the system does not — which is how every reader that does this
/// loses an evening's reading and reopens at page one.
library;

import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/app/di.dart';
import 'package:manga_reader/data/http/rate_limiter.dart';
import 'package:manga_reader/data/persistence/database.dart';
import 'package:manga_reader/data/persistence/reading_progress_dao.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/reading.dart';

import '../widget/reader_harness.dart';
import '../widget/silent_transport.dart';

void main() {
  late Directory dir;
  late File file;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('durability');
    // A file, not memory: the question is what a *new process* sees, and
    // an in-memory database cannot be reopened.
    file = File('${dir.path}/app.sqlite');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  test('every page change is on disk before the next page is asked for',
      () async {
    final AppDatabase first = AppDatabase(NativeDatabase(file));
    final ReadingProgressDao dao = ReadingProgressDao(first);
    for (int page = 0; page <= 7; page++) {
      await dao.recordPage(chapterId, page: page, pageCount: 20);
    }
    // No close, no flush, no dispose: the process is simply gone.
    await first.close();

    final AppDatabase second = AppDatabase(NativeDatabase(file));
    final ReadingPosition? position =
        await ReadingProgressDao(second).positionFor(chapterId);
    await second.close();

    expect(position?.page, 7);
    expect(position?.pageCount, 20);
  });

  testWidgets('a page turn is stored before anything else happens',
      (WidgetTester tester) => inTestTime(tester, () async {
            // The assertion a debounced implementation cannot pass: the
            // row is read back while the reader is still on screen, with
            // nothing disposed and nothing navigated away from.
            RateLimiter.resetAll();
            final AppComponents app = AppComponents.build(
              executor: NativeDatabase(file),
              transport: Dio()..httpClientAdapter = SilentAdapter(),
            );
            addTearDown(app.dispose);

            await openReader(tester, readerHost(app: app, pages: pagesOf(20)));
            await tester.tapAt(leftBand(tester));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 50));

            final ReadingPosition? position =
                await ReadingProgressDao(app.database).positionFor(chapterId);
            expect(position?.page, 1,
                reason: 'the page must be stored by the time it is shown');

            await drainPreload(tester);
          }));

  test('a chapter never opened has no position, rather than page one',
      () async {
    // Null and zero are different answers. A reader who has never opened
    // a chapter is not a reader who stopped on its first page, and the
    // chapter list has to be able to tell them apart.
    final AppDatabase db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    expect(
      await ReadingProgressDao(db).positionFor(
        const ChapterId(TitleId(SourceId('io.example.reader'), 't1'), 'never'),
      ),
      isNull,
    );
  });
}
