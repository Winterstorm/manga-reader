/// What to call a chapter that may have told us nothing about itself.
///
/// Extracted because two screens needed it and the second one — the
/// reader's chrome — reimplemented it worse: it fell back to the
/// chapter's identifier and put a ULID in front of a reader.
///
/// Feature 001 refused to invent a chapter number, and every screen that
/// names a chapter inherits that refusal. One implementation is how it
/// stays inherited rather than being re-derived, slightly differently,
/// by whoever writes the next screen.
library;

import 'package:manga_reader/domain/model/chapter.dart';

/// The chapter's own words, in order of how much they say.
///
/// [position] is used only when the chapter says nothing at all, and it
/// is presented as a position rather than as a number — `#4 in this
/// list` cannot be mistaken for chapter four the way "Chapter 4" can.
String chapterLabel(Chapter chapter, {int? position}) {
  final double? number = chapter.number;
  final String? name = chapter.name;
  if (number != null && name != null) {
    return '${_number(number)}  $name';
  }
  if (number != null) {
    return _number(number);
  }
  if (name != null) {
    return name;
  }
  return 'Unnumbered chapter';
}

/// Where a nameless, numberless chapter sits, for the second line.
String? chapterPositionLabel(Chapter chapter, {required int position}) =>
    chapter.number == null && chapter.name == null
        ? '#$position in this list'
        : null;

String _number(double n) =>
    n == n.roundToDouble() ? 'Chapter ${n.toInt()}' : 'Chapter $n';
