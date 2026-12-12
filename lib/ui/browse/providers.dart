/// Providers for the browse surface.
///
/// They return feature 001's `SourceResult` rather than unwrapping it into
/// an exception. Riverpod's `AsyncValue` supplies "still loading"; the
/// typed failure inside supplies "offline" versus "throttled" versus "this
/// source sent nonsense", which is the distinction the whole message
/// catalogue rests on. Collapsing that into an error string here would
/// undo feature 001's most load-bearing decision one layer above it.
library;

import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:manga_reader/app/di.dart';
import 'package:manga_reader/domain/model/chapter.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/paged_result.dart';
import 'package:manga_reader/domain/model/reading.dart';
import 'package:manga_reader/domain/model/source_result.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/domain/repository/source_repository.dart';
import 'package:manga_reader/ui/browse/highlight_cell.dart';
import 'package:manga_reader/ui/browse/highlights.dart';
import 'package:manga_reader/ui/detail/chapter_label.dart';
import 'package:manga_reader/ui/detail/providers.dart';
import 'package:manga_reader/ui/reader/providers.dart';

/// Overridden at the root with the real graph. Unoverridden it throws,
/// which is better than a silent default that works in tests and nowhere
/// else.
final Provider<AppComponents> appComponentsProvider =
    Provider<AppComponents>((Ref ref) {
  throw StateError('AppComponents must be provided at the root');
});

/// The source the browse surface is showing. One at a time, deliberately:
/// searching or browsing every enabled source at once needs result
/// grouping and per-source failure, which is a different feature.
///
/// Null when there is no source at all. That used to be impossible —
/// one shipped in the binary — and stopped being impossible when the
/// embedded source was removed for not answering. The screens render
/// it rather than the providers pretending otherwise.
final Provider<SourceRepository?> activeSourceProvider =
    Provider<SourceRepository?>((Ref ref) =>
        ref.watch(appComponentsProvider).registry.defaultSource?.repository);

/// Null means there was nothing to ask, which is a different answer
/// from an empty listing and from a failure.
final FutureProvider<SourceResult<PagedResult<Title>>?> popularProvider =
    FutureProvider<SourceResult<PagedResult<Title>>?>(
  (Ref ref) => ref.watch(activeSourceProvider)?.popular(),
);

final FutureProvider<SourceResult<PagedResult<Title>>?> latestProvider =
    FutureProvider<SourceResult<PagedResult<Title>>?>(
  (Ref ref) => ref.watch(activeSourceProvider)?.latest(),
);

/// The newest chapter of a title in the highlights block (spec FR-003a).
///
/// The listings do not carry chapters, so a cell whose reason is a new
/// chapter learns which one after the block is on screen: the request
/// waits for the end of the frame that drew it, and a failure is simply
/// no line — the cell was complete without one.
///
/// It goes through [chaptersProvider] rather than asking the source
/// itself, so opening the cell finds the chapter list already loaded
/// instead of asking a rate-limited source for it twice. Only the two
/// cells whose reason is a new chapter watch it, which is what bounds it
/// to two requests.
final newestChapterProvider =
    FutureProvider.autoDispose.family<ChapterLine?, TitleId>(
  (Ref ref, TitleId id) async {
    await SchedulerBinding.instance.endOfFrame;
    final SourceResult<List<Chapter>>? result =
        await ref.watch(chaptersProvider(id).future);
    return switch (result) {
      Ok<List<Chapter>>(:final List<Chapter> value) when value.isNotEmpty =>
        newestOf(value),
      _ => null,
    };
  },
);

/// The featured title's synopsis, for the featured cell's empty side
/// (feature 004). Listings rarely carry one, so it comes from the title's
/// details — one request, after the block is drawn, for that title only.
/// The details provider is kept, so opening the title afterwards costs
/// nothing more.
final featuredSynopsisProvider =
    FutureProvider.autoDispose.family<String?, TitleId>(
  (Ref ref, TitleId id) async {
    await SchedulerBinding.instance.endOfFrame;
    final SourceResult<Title>? result =
        await ref.watch(titleDetailProvider(id).future);
    return switch (result) {
      Ok<Title>(:final Title value) => value.description,
      _ => null,
    };
  },
);

/// The chapter most recently published, or, when the source gives no
/// dates, the highest numbered; failing both, the first listed.
ChapterLine newestOf(List<Chapter> chapters) {
  Chapter newest = chapters.first;
  for (final Chapter c in chapters.skip(1)) {
    final DateTime? a = c.publishedAt;
    final DateTime? b = newest.publishedAt;
    if (a != null && b != null) {
      if (a.isAfter(b)) {
        newest = c;
      }
    } else if (a == null && b == null) {
      if ((c.number ?? double.negativeInfinity) >
          (newest.number ?? double.negativeInfinity)) {
        newest = c;
      }
    } else if (a != null) {
      newest = c;
    }
  }
  return ChapterLine(
    label: chapterLabel(newest),
    publishedAt: newest.publishedAt,
  );
}

/// Where reading stopped, for the Continue reading cell — from stored
/// data alone, so it is there with no network (spec FR-016). Current when
/// the reader returns, because the reader invalidates what it reads from.
final FutureProvider<ContinueReadingCell?> continueReadingProvider =
    FutureProvider<ContinueReadingCell?>((Ref ref) async {
  final (ReadingPosition, TitleSnapshot)? recent =
      await ref.watch(mostRecentProvider.future);
  return recent == null ? null : continueReadingFrom(recent.$1, recent.$2);
});
