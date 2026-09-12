/// Neighbours come from the source's order, never from chapter numbers.
///
/// Sources repeat chapter numbers, skip them and omit them entirely.
/// Feature 001 refused to invent one; deriving an order from them here
/// would reinvent the invention and sort somebody's reading wrongly.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/data/reader/chapter_sequence.dart';
import 'package:manga_reader/domain/model/chapter.dart';
import 'package:manga_reader/domain/model/identifiers.dart';

const SourceId source = SourceId('io.example');
final TitleId title = TitleId(source, 't1');

Chapter chapter(String id, {double? number}) =>
    Chapter(id: ChapterId(title, id), number: number);

void main() {
  // Newest first, as sources list them.
  final ChapterSequence sequence = ChapterSequence(<Chapter>[
    chapter('c3', number: 3),
    chapter('c2', number: 2),
    chapter('c1', number: 1),
  ]);

  test('continuing goes toward the later chapter in reading order', () {
    // The list runs newest first — c3, c2, c1 — and reading runs the
    // other way. This test was first written with the model inverted,
    // which is why the methods are named for what the reader does.
    expect(sequence.nextToRead(ChapterId(title, 'c1'))!.id.value, 'c2');
    expect(sequence.nextToRead(ChapterId(title, 'c2'))!.id.value, 'c3');
    expect(sequence.previousToRead(ChapterId(title, 'c3'))!.id.value, 'c2');
  });

  test('the ends have no neighbour on one side', () {
    expect(sequence.nextToRead(ChapterId(title, 'c3')), isNull);
    expect(sequence.previousToRead(ChapterId(title, 'c1')), isNull);
    expect(sequence.isLastToRead(ChapterId(title, 'c3')), isTrue);
    expect(sequence.isFirstToRead(ChapterId(title, 'c1')), isTrue);
  });

  test('a chapter not in the sequence has no neighbours and is not an end', () {
    final ChapterId absent = ChapterId(title, 'nope');
    expect(sequence.nextToRead(absent), isNull);
    expect(sequence.isLastToRead(absent), isFalse,
        reason: 'absent is not the same as last, and treating it as last '
            'would tell a reader they had finished a title they had not');
  });

  test('neighbours ignore chapter numbers entirely', () {
    // Numbers that repeat and run backwards. The order is the order.
    final ChapterSequence odd = ChapterSequence(<Chapter>[
      chapter('a', number: 5),
      chapter('b', number: 5),
      chapter('c'),
      chapter('d', number: 99),
    ]);
    expect(odd.nextToRead(ChapterId(title, 'a'))?.id.value, isNull);
    expect(odd.nextToRead(ChapterId(title, 'b'))!.id.value, 'a');
    expect(odd.nextToRead(ChapterId(title, 'c'))!.id.value, 'b');
    expect(odd.previousToRead(ChapterId(title, 'c'))!.id.value, 'd');
  });

  test('a sequence of one has no neighbours and is both ends', () {
    final ChapterSequence single = ChapterSequence(<Chapter>[chapter('only')]);
    final ChapterId only = ChapterId(title, 'only');
    expect(single.nextToRead(only), isNull);
    expect(single.previousToRead(only), isNull);
    expect(single.isFirstToRead(only), isTrue);
    expect(single.isLastToRead(only), isTrue);
  });

  test('reading order is earliest first, the reverse of the listing', () {
    // What markEverythingBefore needs: it walks forward through what a
    // reader read, which is backward through what a source listed.
    expect(sequence.readingOrder.map((ChapterId c) => c.value).toList(),
        <String>['c1', 'c2', 'c3']);
  });

  test('an empty sequence answers everything without throwing', () {
    const ChapterSequence empty = ChapterSequence(<Chapter>[]);
    expect(empty.isEmpty, isTrue);
    expect(empty.nextToRead(ChapterId(title, 'x')), isNull);
    expect(empty.readingOrder, isEmpty);
  });
}
