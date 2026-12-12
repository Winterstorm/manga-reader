/// Which titles go in the highlights block (contracts/highlights-block.md,
/// S1–S11).
///
/// The rule is the part of feature 004 most likely to be argued about, so
/// it is pinned here case by case rather than inferred from a screen.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/ui/browse/highlights.dart';

const SourceId _source = SourceId('test.source');

Title _t(String id) => Title(id: TitleId(_source, id), name: id);

List<Title> _ts(String ids) =>
    <Title>[for (final String id in ids.split(' ')) _t(id)];

ContinueReadingCell _reading(String id) => ContinueReadingCell(
      title: TitleId(_source, id),
      name: id,
      chapter: ChapterId(TitleId(_source, id), 'c1'),
      page: 3,
      progress: 0.25,
      label: 'Chapter 1',
      isNext: false,
    );

String? _id(HighlightCell? cell) => cell?.title.id.value;

List<String> _ids(List<Title> titles) =>
    <String>[for (final Title t in titles) t.id.value];

void main() {
  test('S1: the most popular title with a new chapter is featured', () {
    final Highlights h =
        selectHighlights(popular: _ts('a b c d'), latest: _ts('x c y'));
    expect(_id(h.featured), 'c');
    expect(h.featured!.reason, HighlightReason.trendingNewChapter);
    expect(_id(h.numberOne), 'a');
  });

  test('S2: the number one with a new chapter is featured as number one', () {
    final Highlights h =
        selectHighlights(popular: _ts('a b c'), latest: _ts('x a y'));
    expect(_id(h.featured), 'a');
    expect(h.featured!.reason, HighlightReason.numberOne);
    expect(h.numberOne, isNull);
  });

  test('S3: with no overlap the number one is featured, once', () {
    final Highlights h =
        selectHighlights(popular: _ts('a b c'), latest: _ts('x y z'));
    expect(_id(h.featured), 'a');
    expect(h.featured!.reason, HighlightReason.numberOne);
    expect(h.numberOne, isNull);
  });

  test('S4: the title being read is not featured; the next qualifier is', () {
    final Highlights h = selectHighlights(
      popular: _ts('a b c d'),
      latest: _ts('b d'),
      reading: _reading('b'),
    );
    expect(_id(h.featured), 'd');
    expect(h.featured!.reason, HighlightReason.trendingNewChapter);
    expect(_id(h.numberOne), 'a');
  });

  test('S5: Just updated skips a title already in the block', () {
    final Highlights h =
        selectHighlights(popular: _ts('a b c'), latest: _ts('c y z'));
    expect(_id(h.featured), 'c');
    expect(_id(h.justUpdated), 'y');
  });

  test('a separate number-one cell is never in Recently updated', () {
    // By construction: a number one with a new chapter is featured itself.
    // Pinned so that a change to the rule which breaks it is noticed.
    final Highlights h =
        selectHighlights(popular: _ts('a b c'), latest: _ts('c b z'));
    expect(_id(h.featured), 'b');
    expect(_id(h.numberOne), 'a');
    expect(_id(h.justUpdated), 'c');
  });

  test('S6: no popular listing leaves Just updated alone', () {
    for (final List<Title>? popular in <List<Title>?>[null, <Title>[]]) {
      final Highlights h =
          selectHighlights(popular: popular, latest: _ts('x y'));
      expect(h.featured, isNull);
      expect(h.numberOne, isNull);
      expect(_id(h.justUpdated), 'x');
    }
  });

  test('S7: no latest listing features the number one, with no Just updated',
      () {
    for (final List<Title>? latest in <List<Title>?>[null, <Title>[]]) {
      final Highlights h =
          selectHighlights(popular: _ts('a b'), latest: latest);
      expect(_id(h.featured), 'a');
      expect(h.featured!.reason, HighlightReason.numberOne);
      expect(h.justUpdated, isNull);
    }
  });

  test('S8: with neither listing only Continue reading remains', () {
    final Highlights h = selectHighlights(
      popular: null,
      latest: <Title>[],
      reading: _reading('r'),
    );
    expect(h.featured, isNull);
    expect(h.numberOne, isNull);
    expect(h.justUpdated, isNull);
    expect(h.continueReading, isNotNull);
    expect(h.kinds, <HighlightKind>[HighlightKind.continueReading]);
  });

  test('S9: no title appears twice among the listing cells', () {
    const List<String> popular = <String>['a b c', 'c b a', 'a', 'b a'];
    const List<String> latest = <String>['a', 'c a b', 'b c', 'a b c'];
    for (final String p in popular) {
      for (final String l in latest) {
        final Highlights h =
            selectHighlights(popular: _ts(p), latest: _ts(l));
        final List<String?> shown = <String?>[
          _id(h.featured),
          _id(h.numberOne),
          _id(h.justUpdated),
        ].where((String? id) => id != null).toList();
        expect(shown.toSet().length, shown.length,
            reason: 'popular "$p", latest "$l" showed $shown');
      }
    }
  });

  test('S10: shelves leave out everything in the block, order kept', () {
    final Highlights h =
        selectHighlights(popular: _ts('a b c d'), latest: _ts('x c y'));
    // featured c, number one a, just updated x
    expect(_ids(h.popularShelf), <String>['b', 'd']);
    expect(_ids(h.latestShelf), <String>['y']);
  });

  test('S11: the title being read can also be featured as number one', () {
    final Highlights h = selectHighlights(
      popular: _ts('r b'),
      latest: _ts('x'),
      reading: _reading('r'),
    );
    expect(_id(h.featured), 'r');
    expect(h.continueReading, isNotNull);
  });

  test('titles from two sources are two titles', () {
    final Title other =
        Title(id: const TitleId(SourceId('other.source'), 'a'), name: 'a');
    final Highlights h = selectHighlights(
      popular: _ts('a b'),
      latest: <Title>[other],
    );
    expect(h.featured!.reason, HighlightReason.numberOne);
    expect(h.justUpdated!.title.id.source.value, 'other.source');
  });

  group('priority order', () {
    test('Continue reading takes the tall slot when present', () {
      final Highlights h = selectHighlights(
        popular: _ts('a b'),
        latest: _ts('b z'),
        reading: _reading('r'),
      );
      expect(h.kinds, <HighlightKind>[
        HighlightKind.featured,
        HighlightKind.continueReading,
        HighlightKind.numberOne,
        HighlightKind.justUpdated,
      ]);
    });

    test('the number one takes it otherwise, then Just updated', () {
      expect(
        selectHighlights(popular: _ts('a b'), latest: _ts('b z')).kinds,
        <HighlightKind>[
          HighlightKind.featured,
          HighlightKind.numberOne,
          HighlightKind.justUpdated,
        ],
      );
      expect(
        selectHighlights(popular: _ts('a b'), latest: _ts('z')).kinds,
        <HighlightKind>[HighlightKind.featured, HighlightKind.justUpdated],
      );
    });

    test('nothing at all is an empty block', () {
      expect(selectHighlights(popular: null, latest: null).kinds, isEmpty);
    });
  });

  test('the title being read is not repeated by a shelf or Just updated '
      '(SC-002)', () {
    final Highlights h = selectHighlights(
      popular: _ts('a b c'),
      latest: _ts('b d'),
      reading: _reading('b'),
    );
    expect(_ids(h.popularShelf), isNot(contains('b')));
    expect(_ids(h.latestShelf), isNot(contains('b')));
    expect(_id(h.justUpdated), 'd');
  });
}
