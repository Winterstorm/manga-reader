/// One way to name a chapter, shared by every screen that names one.
///
/// It was extracted after the reader's chrome reimplemented it worse and
/// put a chapter identifier — a twenty-six character ULID — in front of
/// a reader. Feature 001 refused to invent a chapter number; every
/// screen inherits that refusal, and one implementation is how it stays
/// inherited rather than being re-derived slightly differently by
/// whoever writes the next screen.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/domain/model/chapter.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/ui/detail/chapter_label.dart';

const SourceId source = SourceId('io.example');
final TitleId title = TitleId(source, 't1');

/// A real-shaped identifier, because the defect was that one of these
/// reached a reader.
const String ulid = '01M27CS4DQ1JVQDGARQJVK76EQ';

Chapter make({double? number, String? name}) =>
    Chapter(id: ChapterId(title, ulid), number: number, name: name);

void main() {
  test('no label ever contains the identifier', () {
    for (final Chapter chapter in <Chapter>[
      make(number: 12, name: 'The Letter'),
      make(number: 12),
      make(name: 'Interlude'),
      make(),
    ]) {
      expect(chapterLabel(chapter), isNot(contains(ulid)));
    }
  });

  test('a number and a name give both', () {
    expect(chapterLabel(make(number: 12, name: 'The Letter')),
        'Chapter 12  The Letter');
  });

  test('a number alone is the number', () {
    expect(chapterLabel(make(number: 12)), 'Chapter 12');
    expect(chapterLabel(make(number: 12.5)), 'Chapter 12.5');
  });

  test('a name alone is the name', () {
    expect(chapterLabel(make(name: 'Interlude')), 'Interlude');
  });

  test('neither says so, and never shows an identifier', () {
    // The defect this file exists for: the reader's chrome fell back to
    // the chapter id and showed a ULID.
    final String label = chapterLabel(make());
    expect(label, 'Unnumbered chapter');
    expect(label, isNot(contains(ulid)),
        reason: 'the identifier must never reach a reader');
  });

  test('a position is offered only when nothing else identifies it', () {
    expect(chapterPositionLabel(make(), position: 4), '#4 in this list');
    expect(chapterPositionLabel(make(number: 4), position: 4), isNull);
    expect(chapterPositionLabel(make(name: 'One'), position: 4), isNull);
  });

  group('a name that only restates the number is dropped', () {
    Chapter c(double? n, String? name) => Chapter(
          id: ChapterId(TitleId(const SourceId('s'), 't'), 'c'),
          number: n,
          name: name,
        );

    for (final String name in <String>[
      'Episode 56.2',
      'Chapter 56.2',
      'Ch. 56.2',
      'ch 56.2',
      'Ep.56.2',
      '#56.2',
      '56.2',
      '056.2',
      '56.20',
      ' Episode 56.2 ',
    ]) {
      test('"$name" beside 56.2', () {
        expect(chapterLabel(c(56.2, name)), 'Chapter 56.2');
      });
    }

    test('a real title is kept', () {
      expect(chapterLabel(c(1201, 'The Reply')), 'Chapter 1201  The Reply');
    });

    test('a different number is kept: it is information', () {
      expect(chapterLabel(c(56, 'Episode 57')), 'Chapter 56  Episode 57');
    });

    test('a title that starts with the number is kept', () {
      expect(chapterLabel(c(3, '3 Days Later')), 'Chapter 3  3 Days Later');
    });
  });
}
