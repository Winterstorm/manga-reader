/// Which chapter comes next, and which came before.
///
/// The reader needs this to offer continuation without returning to the
/// chapter list, and asking the source at every boundary would put a
/// metadata request — paced at one per second by the rate limiter —
/// between finishing one chapter and starting the next, which is the
/// moment a reader is least willing to wait.
///
/// **Neighbours come from the source's order, never from chapter
/// numbers.** Feature 001 refused to invent a chapter number because
/// sources repeat them, skip them and omit them; ordering by them here
/// would reinvent the invention one layer up and sort someone's reading
/// wrongly.
///
/// It is a snapshot, taken once when the reader opens. A chapter
/// published mid-session appears when the reader is reopened and not
/// before — which is the cost of never making someone wait at a chapter
/// boundary, and it is the cheaper of the two.
library;

import 'package:meta/meta.dart';

import '../../domain/model/chapter.dart';
import '../../domain/model/identifiers.dart';

@immutable
class ChapterSequence {
  const ChapterSequence(this.chapters);

  /// In the order the source returned them, which for most sources is
  /// newest first.
  final List<Chapter> chapters;

  bool get isEmpty => chapters.isEmpty;

  int indexOf(ChapterId id) =>
      chapters.indexWhere((Chapter c) => c.id == id);

  bool contains(ChapterId id) => indexOf(id) >= 0;

  Chapter? at(int index) =>
      index >= 0 && index < chapters.length ? chapters[index] : null;

  /// The chapter a reader continues into.
  ///
  /// Named for what the reader does, not for the direction of the index,
  /// and `after`/`before` were rejected as names for a reason worth
  /// keeping: sources list newest first, so the next chapter to *read*
  /// is the *earlier* entry in the list. The author of this class wrote
  /// its first test with the model inverted one minute after writing the
  /// code. Ambiguous names are not a style question.
  Chapter? nextToRead(ChapterId id) {
    final int index = indexOf(id);
    return index < 0 ? null : at(index - 1);
  }

  /// The chapter a reader goes back to.
  Chapter? previousToRead(ChapterId id) {
    final int index = indexOf(id);
    return index < 0 ? null : at(index + 1);
  }

  /// Nothing left to read after this one.
  bool isLastToRead(ChapterId id) => nextToRead(id) == null && contains(id);

  /// Nothing before this one to go back to.
  bool isFirstToRead(ChapterId id) =>
      previousToRead(id) == null && contains(id);

  /// The order `markEverythingBefore` needs: earliest first, which is the
  /// reverse of how a source lists them.
  List<ChapterId> get readingOrder => <ChapterId>[
        for (final Chapter chapter in chapters.reversed) chapter.id,
      ];
}
