/// Where each highlight cell sits (contracts/highlights-block.md,
/// Arrangement).
///
/// Three properties over every subset of cells and every column count: no
/// two cells overlap, no hole is left inside the block, and the order of
/// placements is the priority order — which is the focus order.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/ui/browse/highlight_arrangement.dart';
import 'package:manga_reader/ui/browse/highlights.dart';

/// Every non-empty block the selection can produce: featured or not,
/// followed by any ordered subset of the rest.
List<List<HighlightKind>> _blocks() {
  const List<HighlightKind> rest = <HighlightKind>[
    HighlightKind.continueReading,
    HighlightKind.numberOne,
    HighlightKind.justUpdated,
  ];
  final List<List<HighlightKind>> subsets = <List<HighlightKind>>[];
  for (int mask = 0; mask < 8; mask++) {
    subsets.add(<HighlightKind>[
      for (int i = 0; i < 3; i++)
        if (mask & (1 << i) != 0) rest[i],
    ]);
  }
  return <List<HighlightKind>>[
    for (final List<HighlightKind> s in subsets) ...<List<HighlightKind>>[
      <HighlightKind>[HighlightKind.featured, ...s],
      if (s.isNotEmpty) s,
    ],
  ];
}

void main() {
  for (final int columns in <int>[1, 2, 4]) {
    group('$columns column(s)', () {
      for (final List<HighlightKind> cells in _blocks()) {
        test('${cells.map((HighlightKind k) => k.name).join(', ')}', () {
          final Arrangement a = arrangeHighlights(cells, columns);

          expect(
            <HighlightKind>[for (final Placement p in a.placements) p.kind],
            cells,
            reason: 'placement order must be priority order',
          );

          final Set<(int, int)> covered = <(int, int)>{};
          for (final Placement p in a.placements) {
            expect(p.column + p.columnSpan, lessThanOrEqualTo(a.columns));
            for (int c = p.column; c < p.column + p.columnSpan; c++) {
              for (int r = p.row; r < p.row + p.rowSpan; r++) {
                expect(covered.add((c, r)), isTrue,
                    reason: '${p.kind.name} overlaps at ($c, $r)');
              }
            }
          }
          expect(covered.length, a.columns * a.rows,
              reason: 'the block has an empty slot');
        });
      }
    });
  }

  test('the featured cell is the largest', () {
    for (final int columns in <int>[2, 4]) {
      final Arrangement a = arrangeHighlights(<HighlightKind>[
        HighlightKind.featured,
        HighlightKind.continueReading,
        HighlightKind.numberOne,
        HighlightKind.justUpdated,
      ], columns);
      int area(Placement p) => p.columnSpan * p.rowSpan;
      final int featured = area(a.placements.first);
      for (final Placement p in a.placements.skip(1)) {
        expect(area(p), lessThanOrEqualTo(featured));
      }
    }
  });

  test('on a phone the tall cell spans two rows', () {
    final Arrangement a = arrangeHighlights(<HighlightKind>[
      HighlightKind.featured,
      HighlightKind.continueReading,
      HighlightKind.numberOne,
      HighlightKind.justUpdated,
    ], 2);
    expect(a.placements[1].rowSpan, 2);
  });

  group('columnsFor', () {
    test('narrow is one column, wide is four, otherwise two', () {
      expect(columnsFor(width: 300, textScale: 1, narrow: 320, wide: 840), 1);
      expect(columnsFor(width: 390, textScale: 1, narrow: 320, wide: 840), 2);
      expect(columnsFor(width: 900, textScale: 1, narrow: 320, wide: 840), 4);
    });

    test('the largest text is one column, whatever the width', () {
      expect(columnsFor(width: 900, textScale: 2, narrow: 320, wide: 840), 1);
    });
  });
}
