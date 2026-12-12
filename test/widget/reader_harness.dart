/// One reader, built the way the app builds it.
///
/// Shared because the five User Story 1 tests differ in what they assert
/// and in nothing else. A per-file copy of this setup would let them
/// drift apart, and a reader that passes its direction test against a
/// differently-constructed screen has proved nothing about the one
/// people use.
library;

import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart' hide Title;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/app/di.dart';
import 'package:manga_reader/data/reader/chapter_sequence.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/domain/model/chapter.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/page_reference.dart';
import 'package:manga_reader/domain/model/reading.dart';
import 'package:manga_reader/domain/model/source_result.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/ui/browse/providers.dart';
import 'package:manga_reader/ui/detail/providers.dart';
import 'package:manga_reader/ui/reader/providers.dart';
import 'package:manga_reader/ui/reader/reader_image.dart';
import 'package:manga_reader/ui/reader/reader_screen.dart';

const SourceId source = SourceId('io.example.reader');
final TitleId titleId = TitleId(source, 't1');
final ChapterId chapterId = ChapterId(titleId, 'c1');

final Chapter chapterOne = Chapter(
  id: chapterId,
  number: 12,
  name: 'The Letter',
);

/// Older chapters of the same title, for the cases about what finishing
/// one does to the ones behind it. Named for what they are in the
/// source's listing, which is newest first.
Chapter olderChapter(int n) =>
    Chapter(id: ChapterId(titleId, 'c-old-$n'), number: n.toDouble());

/// A one-pixel PNG, which is all a decoder needs to be satisfied.
final Uint8List onePixelPng = Uint8List.fromList(<int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

/// Distinct addresses, so "in the source's order" is assertable rather
/// than inferred from a position counter that could be lying.
List<PageReference> pagesOf(int count) => <PageReference>[
      for (int i = 0; i < count; i++)
        PageReference(index: i, imageUrl: 'https://pages.test/p$i.png'),
    ];

Widget readerHost({
  required AppComponents app,
  required List<PageReference> pages,
  ReadingMode mode = ReadingMode.paged,
  ReadingDirection direction = ReadingDirection.rightToLeft,
  ReadingPosition? position,
  int? startPage,
  List<Chapter>? sequence,
  bool realProgress = false,
  Future<SourceResult<Title>?> Function()? details,
}) =>
    ProviderScope(
      overrides: [
        appComponentsProvider.overrideWithValue(app),
        pagesProvider(chapterId).overrideWith(
            (Ref ref) async => Ok<List<PageReference>>(pages)),
        readingPreferenceProvider(titleId).overrideWith(
          (Ref ref) async => ReadingPreference(
            title: titleId,
            mode: mode,
            direction: direction,
          ),
        ),
        // Omitted when the point of the test is the real read-back
        // path: an override here answers the question the test is
        // asking.
        if (!realProgress)
          chapterPositionProvider(chapterId)
              .overrideWith((Ref ref) async => position),
        chapterSequenceProvider(titleId).overrideWith((Ref ref) async =>
            ChapterSequence(sequence ?? <Chapter>[chapterOne])),
        // What the reader records for Browse. No details unless a test is
        // about them: asking the source would be the network.
        titleDetailProvider(titleId)
            .overrideWith((Ref ref) => details?.call() ?? Future<SourceResult<Title>?>.value()),
      ],
      child: MaterialApp(
        theme: AppTheme.build(brightness: Brightness.dark),
        home: ReaderScreen(
          chapter: chapterId,
          startPage: startPage,
          imageOverride: MemoryImage(onePixelPng),
        ),
      ),
    );

/// Runs a reader test in the test's own time.
///
/// The reader preloads, preloading goes through the rate limiter, and
/// the limiter paces a lane by comparing `clock.now()` against the last
/// start. Under `testWidgets` the wall clock does not move when the test
/// pumps, so that comparison never advances: the lane reschedules itself
/// forever and the test ends holding a pending timer. Handing the
/// limiter the binding's own clock makes pumping move time, which is
/// what `package:clock` is in this project for.
Future<void> inTestTime(WidgetTester tester, Future<void> Function() body) =>
    withClock(tester.binding.clock, body);

/// Lets the preload window finish. A page turn asks for four images on a
/// paced lane; leaving them in flight ends the test with pending work.
Future<void> drainPreload(WidgetTester tester) async {
  for (int i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

/// Past the two futures the screen waits on — the pages and the
/// preference — and no further. Settling is not used anywhere in these
/// tests: an image stream keeps a frame scheduled and `pumpAndSettle`
/// would wait for it forever.
Future<void> openReader(WidgetTester tester, Widget host) async {
  await tester.pumpWidget(host);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

/// Which pages are actually built, as addresses. The list is short by
/// design: that is what laziness looks like from the outside.
List<String> builtPages(WidgetTester tester) => tester
    .widgetList<ReaderImage>(find.byType(ReaderImage))
    .map((ReaderImage image) => image.page.imageUrl)
    .toList();

/// The three bands, by the geometry a thumb meets rather than by the
/// widget that implements them.
Offset leftBand(WidgetTester tester) =>
    Offset(tester.view.physicalSize.width / tester.view.devicePixelRatio * 0.15,
        300);
Offset centreBand(WidgetTester tester) =>
    Offset(tester.view.physicalSize.width / tester.view.devicePixelRatio * 0.5,
        300);
Offset rightBand(WidgetTester tester) =>
    Offset(tester.view.physicalSize.width / tester.view.devicePixelRatio * 0.85,
        300);

/// Summons the chrome and reads the position out of it.
Future<String> positionIndicator(WidgetTester tester, int pageCount) async {
  await tester.tapAt(centreBand(tester));
  await tester.pump();
  final Finder indicator = find.textContaining('/ $pageCount');
  expect(indicator, findsOneWidget);
  final String text = tester.widget<Text>(indicator).data!;
  await tester.tapAt(centreBand(tester));
  await tester.pump();
  return text;
}
