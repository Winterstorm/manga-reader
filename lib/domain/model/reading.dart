/// How a work is read, and how far into it someone got.
///
/// Plain domain types: no persistence, no Flutter, no framework. The
/// reader, the chapter list and the storage layer all pass these around,
/// and `architecture_test` fails the build if this file learns about any
/// of them.
library;

import 'package:meta/meta.dart';

import 'identifiers.dart';

/// Paged turning, or one continuous scroll.
enum ReadingMode { paged, continuous }

/// Which way the pages go. Right to left is the default because this is a
/// manga reader; deriving it from a source's declared language was
/// considered and rejected, because it is cleverer and fails silently on
/// exactly the titles whose metadata does not match them.
enum ReadingDirection { rightToLeft, leftToRight }

/// How far into one chapter someone got.
///
/// There is no per-title equivalent. Where a title resumes from is a
/// question answered by the most recently updated of these, not a second
/// record that could disagree with them.
@immutable
class ReadingPosition {
  const ReadingPosition({
    required this.chapter,
    required this.page,
    required this.updatedAt,
    this.pageCount,
    this.finished = false,
  });

  final ChapterId chapter;

  /// Zero-based index into the page list as the source returned it.
  /// Never a chapter number and never a page label: the source's order is
  /// the order.
  final int page;

  final DateTime updatedAt;

  /// How many pages the chapter had when it was last read. Null until
  /// something has actually opened it — which is the case for chapters
  /// marked read by finishing a later one.
  final int? pageCount;

  final bool finished;

  ReadingPosition copyWith({
    int? page,
    int? pageCount,
    bool? finished,
    DateTime? updatedAt,
  }) =>
      ReadingPosition(
        chapter: chapter,
        page: page ?? this.page,
        pageCount: pageCount ?? this.pageCount,
        finished: finished ?? this.finished,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  @override
  bool operator ==(Object other) =>
      other is ReadingPosition &&
      other.chapter == chapter &&
      other.page == page &&
      other.pageCount == pageCount &&
      other.finished == finished &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode =>
      Object.hash(chapter, page, pageCount, finished, updatedAt);
}

/// How one title is read. Per title rather than per source: one source
/// carries both manga and Western comics.
@immutable
class ReadingPreference {
  const ReadingPreference({
    required this.title,
    this.mode = ReadingMode.paged,
    this.direction = ReadingDirection.rightToLeft,
  });

  final TitleId title;
  final ReadingMode mode;
  final ReadingDirection direction;

  ReadingPreference copyWith({ReadingMode? mode, ReadingDirection? direction}) =>
      ReadingPreference(
        title: title,
        mode: mode ?? this.mode,
        direction: direction ?? this.direction,
      );

  @override
  bool operator ==(Object other) =>
      other is ReadingPreference &&
      other.title == title &&
      other.mode == mode &&
      other.direction == direction;

  @override
  int get hashCode => Object.hash(title, mode, direction);
}
