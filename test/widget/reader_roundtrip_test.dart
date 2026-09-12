/// The whole loop, with nothing stubbed in the middle.
///
/// The resume tests override the position provider, which means they
/// assert that the reader *uses* a position and never that the position
/// it is given is the one that was written. On a device the app opened
/// every chapter on the same page and marked nothing read, and no test
/// in the suite could have caught it: every one of them replaced the
/// half that was broken.
library;

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart' hide Title;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/app/di.dart';
import 'package:manga_reader/data/http/rate_limiter.dart';
import 'package:manga_reader/data/persistence/reading_progress_dao.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/page_reference.dart';
import 'package:manga_reader/domain/model/chapter.dart';
import 'package:manga_reader/domain/model/reading.dart';
import 'package:manga_reader/domain/model/source_result.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/ui/browse/providers.dart';
import 'package:manga_reader/ui/detail/detail_screen.dart';
import 'package:manga_reader/ui/detail/providers.dart';
import 'package:manga_reader/ui/reader/providers.dart';
import 'package:manga_reader/ui/reader/reader_screen.dart';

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

  testWidgets('a position already in the database is where the reader opens',
      (WidgetTester tester) => inTestTime(tester, () async {
            await ReadingProgressDao(app.database)
                .recordPage(chapterId, page: 8, pageCount: 20);

            await openReader(
              tester,
              readerHost(app: app, pages: pagesOf(20), realProgress: true),
            );

            expect(await positionIndicator(tester, 20), '9 / 20');
            await drainPreload(tester);
          }));

  testWidgets('leaving the reader and coming back lands where it was left',
      (WidgetTester tester) => inTestTime(tester, () async {
            // The loop the device does: read, leave, come back. Both
            // halves real — the write and the read.
            final Widget host =
                readerHost(app: app, pages: pagesOf(20), realProgress: true);

            await openReader(tester, host);
            for (int i = 0; i < 3; i++) {
              await tester.tapAt(leftBand(tester));
              await tester.pump();
              await tester.pump(const Duration(milliseconds: 50));
            }
            expect(await positionIndicator(tester, 20), '4 / 20');
            await drainPreload(tester);

            // Gone: the screen is disposed, as it is when the reader
            // taps back.
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();

            await openReader(
              tester,
              readerHost(app: app, pages: pagesOf(20), realProgress: true),
            );
            expect(await positionIndicator(tester, 20), '4 / 20',
                reason: 'the page that was written is the page that opens');
            await drainPreload(tester);
          }));

  testWidgets('reaching the end is visible to the chapter list',
      (WidgetTester tester) => inTestTime(tester, () async {
            await openReader(
              tester,
              readerHost(app: app, pages: pagesOf(2), realProgress: true),
            );
            await tester.tapAt(leftBand(tester));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 50));
            expect(await positionIndicator(tester, 2), '2 / 2');
            await drainPreload(tester);

            final Set<ChapterId> finished =
                await ReadingProgressDao(app.database).finishedIn(titleId);
            expect(finished, contains(chapterId));

            final ReadingPosition? resume =
                await ReadingProgressDao(app.database).resume(titleId);
            expect(resume?.chapter, chapterId);
          }));

  // ---------------------------------------------------------------
  // The device's actual shape: one scope, screens pushed and popped.
  // ---------------------------------------------------------------

  testWidgets('leaving and returning inside one scope still resumes',
      (WidgetTester tester) => inTestTime(tester, () async {
            // Popping a route does not tear down the provider scope, so
            // a family provider that resolved once keeps answering with
            // what it learned then. On the device this opened every
            // chapter on the same page for the life of the process.
            await tester.pumpWidget(_OneScope(app: app, pages: pagesOf(20)));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 50));

            for (int i = 0; i < 3; i++) {
              await tester.tapAt(leftBand(tester));
              await tester.pump();
              await tester.pump(const Duration(milliseconds: 50));
            }
            expect(await positionIndicator(tester, 20), '4 / 20');
            await drainPreload(tester);

            await _leaveAndReturn(tester);

            expect(await positionIndicator(tester, 20), '4 / 20',
                reason: 'returning must read the position again, not the '
                    'answer a provider cached on the way in');
            await drainPreload(tester);
          }));

  testWidgets('a chapter finished in the reader is read in the list',
      (WidgetTester tester) => inTestTime(tester, () async {
            // The list first, as on a device: that is the visit that
            // caches "nothing is read".
            await tester.pumpWidget(
                _OneScope(app: app, pages: pagesOf(2), start: _Showing.detail));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 50));
            expect(find.bySemanticsLabel(RegExp('as unread')), findsNothing);

            tester
                .state<_OneScopeState>(find.byType(_OneScope))
                .show(_Showing.reader);
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 50));

            await tester.tapAt(leftBand(tester));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 50));
            expect(await positionIndicator(tester, 2), '2 / 2');
            await drainPreload(tester);

            await _leaveAndReturn(tester, toDetail: true);

            expect(
              find.bySemanticsLabel(RegExp('as unread')),
              findsOneWidget,
              reason: 'the list must say what the reader just recorded',
            );
          }));
}

/// Back to the list and into the chapter again, without the scope ever
/// going away — which is what a route pop does and what a torn-down
/// widget tree does not.
Future<void> _leaveAndReturn(WidgetTester tester,
    {bool toDetail = false}) async {
  final _OneScopeState state = tester.state<_OneScopeState>(
    find.byType(_OneScope),
  );
  state.show(_Showing.detail);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  if (toDetail) {
    return;
  }
  state.show(_Showing.reader);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

enum _Showing { reader, detail }

class _OneScope extends StatefulWidget {
  const _OneScope({
    required this.app,
    required this.pages,
    this.start = _Showing.reader,
  });

  final AppComponents app;
  final List<PageReference> pages;
  final _Showing start;

  @override
  State<_OneScope> createState() => _OneScopeState();
}

class _OneScopeState extends State<_OneScope> {
  late _Showing showing = widget.start;

  void show(_Showing next) => setState(() => showing = next);

  @override
  Widget build(BuildContext context) => ProviderScope(
        overrides: [
          appComponentsProvider.overrideWithValue(widget.app),
          pagesProvider(chapterId).overrideWith((Ref ref) async =>
              Ok<List<PageReference>>(widget.pages)),
          titleDetailProvider(titleId).overrideWith((Ref ref) async =>
              Ok<Title>(Title(
                id: titleId,
                name: 'Silent Harbor',
                status: PublicationStatus.ongoing,
              ))),
          chaptersProvider(titleId).overrideWith(
              (Ref ref) async => Ok<List<Chapter>>(<Chapter>[chapterOne])),
        ],
        child: MaterialApp(
          theme: AppTheme.build(brightness: Brightness.dark),
          home: showing == _Showing.reader
              ? ReaderScreen(
                  chapter: chapterId,
                  imageOverride: MemoryImage(onePixelPng),
                )
              : DetailScreen(titleId: titleId, onOpenChapter: (Chapter _) {}),
        ),
      );
}
