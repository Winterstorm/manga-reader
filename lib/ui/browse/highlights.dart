/// Which titles go in the highlights block at the top of Browse
/// (feature 004, research R1, contracts/highlights-block.md).
///
/// Pure Dart: no widget, no provider, no I/O. The rule is the part of the
/// feature most likely to be argued about and changed, so it lives where a
/// unit test can pin every case of it — including every combination of a
/// listing that failed or came back empty.
///
/// The featured title is chosen by a rule a reader could guess: the most
/// popular title that also has a new chapter. Curation without a criterion
/// is a random pick wearing a label, and this one costs no request — it is
/// decided from the two listings Browse already loads.
library;

import 'package:meta/meta.dart';

import '../../domain/model/identifiers.dart';
import '../../domain/model/reading.dart';
import '../../domain/model/title.dart';

/// Why a listing title is in the block. Every cell says this in words,
/// because size alone is not a meaning a screen reader can announce.
enum HighlightReason {
  /// Popular this week and in Recently updated: popular, with something
  /// new to read.
  trendingNewChapter,

  /// The number one of Popular this week.
  numberOne,

  /// The most recently updated title not already in the block.
  justUpdated,
}

/// The cells a block can hold, used to arrange them.
enum HighlightKind { featured, numberOne, justUpdated, continueReading }

@immutable
class HighlightCell {
  const HighlightCell({required this.title, required this.reason});

  final Title title;
  final HighlightReason reason;
}

/// Where the reader stopped, drawn from stored data alone (spec FR-016).
@immutable
class ContinueReadingCell {
  const ContinueReadingCell({
    required this.title,
    required this.name,
    required this.chapter,
    required this.page,
    required this.label,
    required this.isNext,
    this.coverRef,
    this.progress,
    this.pageCount,
  });

  final TitleId title;
  final String name;
  final String? coverRef;

  /// The chapter to open.
  final ChapterId chapter;

  /// The page to open on: where reading stopped, or 0 for a next chapter.
  final int page;

  /// How far through the chapter, from 0 to 1. Null when offering the next
  /// chapter, which has not been started.
  final double? progress;

  /// The chapter's length when last read, for saying the page in words.
  final int? pageCount;

  /// The chapter as the chapter list names it.
  final String label;

  /// True when the last chapter read was finished and this is the next.
  final bool isNext;
}

@immutable
class Highlights {
  const Highlights({
    required this.popularShelf,
    required this.latestShelf,
    this.featured,
    this.numberOne,
    this.justUpdated,
    this.continueReading,
  });

  final HighlightCell? featured;
  final HighlightCell? numberOne;
  final HighlightCell? justUpdated;
  final ContinueReadingCell? continueReading;

  /// Each listing with every title already in the block left out, in the
  /// listing's own order.
  final List<Title> popularShelf;
  final List<Title> latestShelf;

  /// The cells present, in priority order: featured first, then the cell
  /// that takes the tall slot, then the rest. This is also focus order.
  List<HighlightKind> get kinds {
    final List<HighlightKind> rest = <HighlightKind>[
      if (continueReading != null) HighlightKind.continueReading,
      if (numberOne != null) HighlightKind.numberOne,
      if (justUpdated != null) HighlightKind.justUpdated,
    ];
    return <HighlightKind>[
      if (featured != null) HighlightKind.featured,
      ...rest,
    ];
  }

  bool get isEmpty => kinds.isEmpty;
}

/// Decides the block from the loaded listings and the reading position.
///
/// [popular] and [latest] are in the source's order; null means the
/// listing is not available (still loading, failed, or no source), which
/// the block treats exactly like empty — the screen says *why* elsewhere.
Highlights selectHighlights({
  required List<Title>? popular,
  required List<Title>? latest,
  ContinueReadingCell? reading,
}) {
  final List<Title> pop = popular ?? const <Title>[];
  final List<Title> lat = latest ?? const <Title>[];
  final Set<TitleId> updated = <TitleId>{for (final Title t in lat) t.id};

  HighlightCell? featured;
  HighlightCell? numberOne;
  if (pop.isNotEmpty) {
    Title? trending;
    for (final Title t in pop) {
      if (t.id == reading?.title) {
        continue;
      }
      if (updated.contains(t.id)) {
        trending = t;
        break;
      }
    }
    if (trending == null || trending.id == pop.first.id) {
      featured =
          HighlightCell(title: pop.first, reason: HighlightReason.numberOne);
    } else {
      featured = HighlightCell(
        title: trending,
        reason: HighlightReason.trendingNewChapter,
      );
      numberOne =
          HighlightCell(title: pop.first, reason: HighlightReason.numberOne);
    }
  }

  // The title being read is in the block too, in its Continue reading
  // cell: neither Just updated nor a shelf repeats it (SC-002).
  final Set<TitleId> inBlock = <TitleId>{
    if (featured != null) featured.title.id,
    if (numberOne != null) numberOne.title.id,
    ?reading?.title,
  };

  HighlightCell? justUpdated;
  for (final Title t in lat) {
    if (!inBlock.contains(t.id)) {
      justUpdated =
          HighlightCell(title: t, reason: HighlightReason.justUpdated);
      inBlock.add(t.id);
      break;
    }
  }

  List<Title> without(List<Title> titles) => <Title>[
        for (final Title t in titles)
          if (!inBlock.contains(t.id)) t,
      ];

  return Highlights(
    featured: featured,
    numberOne: numberOne,
    justUpdated: justUpdated,
    continueReading: reading,
    popularShelf: without(pop),
    latestShelf: without(lat),
  );
}

/// The Continue reading cell for the most recent position, or null when
/// there is none to offer (contracts/continue-reading.md, Mapping).
///
/// A chapter not finished is offered where it stopped. A finished one is
/// offered only as the chapter after it, when one was recorded — offering
/// to "continue" a chapter already read to the end would send the reader
/// to its last page.
ContinueReadingCell? continueReadingFrom(
  ReadingPosition position,
  TitleSnapshot snapshot,
) {
  if (!position.finished) {
    final int? count = position.pageCount;
    return ContinueReadingCell(
      title: snapshot.title,
      name: snapshot.name,
      coverRef: snapshot.coverRef,
      chapter: position.chapter,
      page: position.page,
      pageCount: count,
      progress: count == null || count == 0
          ? null
          : (position.page / count).clamp(0, 1).toDouble(),
      // Rows written before v4 have no label; the page still says where.
      label: position.chapterLabel ?? 'Where you left off',
      isNext: false,
    );
  }
  final ChapterId? next = snapshot.nextChapter;
  if (next == null) {
    return null;
  }
  return ContinueReadingCell(
    title: snapshot.title,
    name: snapshot.name,
    coverRef: snapshot.coverRef,
    chapter: next,
    page: 0,
    label: snapshot.nextChapterLabel ?? 'The next chapter',
    isNext: true,
  );
}
