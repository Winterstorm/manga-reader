/// What the reader needs to know, and where it writes what it learns.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:manga_reader/data/persistence/reading_progress_dao.dart';
import 'package:manga_reader/data/reader/chapter_sequence.dart';
import 'package:manga_reader/domain/model/chapter.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/page_reference.dart';
import 'package:manga_reader/domain/model/reading.dart';
import 'package:manga_reader/domain/model/source_result.dart';
import 'package:manga_reader/ui/browse/providers.dart';
import 'package:manga_reader/ui/detail/providers.dart';

final Provider<ReadingProgressDao> readingProgressProvider =
    Provider<ReadingProgressDao>((Ref ref) =>
        ReadingProgressDao(ref.watch(appComponentsProvider).database));

/// The pages of one chapter, as the source returned them.
///
/// Null when there is no source to ask — a deep link that outlived the
/// source it pointed at.
final pagesProvider =
    FutureProvider.family<SourceResult<List<PageReference>>?, ChapterId>(
  (Ref ref, ChapterId id) => ref.watch(activeSourceProvider)?.pages(id),
);

/// How this title is read. Never null: a title with no stored row reads
/// right to left in paged mode.
final readingPreferenceProvider =
    FutureProvider.family<ReadingPreference, TitleId>(
  (Ref ref, TitleId id) => ref.watch(readingProgressProvider).preferenceFor(id),
);

/// Where this chapter was left. Null for one never opened.
final chapterPositionProvider =
    FutureProvider.family<ReadingPosition?, ChapterId>(
  (Ref ref, ChapterId id) => ref.watch(readingProgressProvider).positionFor(id),
);

/// Where a title continues from — a query over the per-chapter positions,
/// never a stored pointer.
final resumeProvider = FutureProvider.family<ReadingPosition?, TitleId>(
  (Ref ref, TitleId id) => ref.watch(readingProgressProvider).resume(id),
);

/// Which of a title's chapters are read.
///
/// One query for the whole list rather than one per row: a title with
/// three thousand chapters is ordinary, and three thousand queries to
/// draw a list is how opening a title becomes a visible pause.
final finishedChaptersProvider =
    FutureProvider.family<Set<ChapterId>, TitleId>(
  (Ref ref, TitleId id) => ref.watch(readingProgressProvider).finishedIn(id),
);

/// The chapters of a title, as a sequence with neighbours.
///
/// A snapshot: taken once and reused at every boundary, because asking
/// the source again would put a metadata request — paced at one per
/// second — between finishing one chapter and starting the next, which
/// is the moment a reader is least willing to wait.
final chapterSequenceProvider =
    FutureProvider.family<ChapterSequence, TitleId>((Ref ref, TitleId id) async {
  final SourceResult<List<Chapter>>? result =
      await ref.watch(chaptersProvider(id).future);
  return switch (result) {
    Ok<List<Chapter>>(:final List<Chapter> value) => ChapterSequence(value),
    _ => const ChapterSequence(<Chapter>[]),
  };
});

/// The most recent position across every title, with what is needed to
/// draw it. Invalidated when the reader closes, like [resumeProvider], so
/// Browse's Continue reading cell is current when the reader returns.
final FutureProvider<(ReadingPosition, TitleSnapshot)?> mostRecentProvider =
    FutureProvider<(ReadingPosition, TitleSnapshot)?>(
  (Ref ref) => ref.watch(readingProgressProvider).mostRecent(),
);
