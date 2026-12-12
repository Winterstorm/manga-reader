/// Where each highlight cell sits (feature 004, research R6,
/// contracts/highlights-block.md).
///
/// Pure Dart. The block's widgets draw what this returns and decide
/// nothing about position themselves, so the layout is tested per column
/// count and per missing cell without pumping a screen.
///
/// Every arrangement here can be cut into rows and columns without slicing
/// a cell — which is what lets the widget build it from nested rows and
/// columns that size to their text, instead of fixing row heights that
/// clip at large text sizes.
library;

import 'package:meta/meta.dart';

import 'highlights.dart';

@immutable
class Placement {
  const Placement(
    this.kind, {
    required this.column,
    required this.row,
    this.columnSpan = 1,
    this.rowSpan = 1,
  });

  final HighlightKind kind;
  final int column;
  final int row;
  final int columnSpan;
  final int rowSpan;

  @override
  String toString() =>
      '${kind.name}@($column,$row ${columnSpan}x$rowSpan)';
}

@immutable
class Arrangement {
  const Arrangement({
    required this.columns,
    required this.rows,
    required this.placements,
  });

  final int columns;
  final int rows;

  /// In priority order, which is also the focus order.
  final List<Placement> placements;
}

/// How many columns the block has at [width].
///
/// One below [narrow], and at text scales past [largeText] whatever the
/// width — cells side by side at the largest text size are cells that clip.
/// Four from [wide] up. Two otherwise.
int columnsFor({
  required double width,
  required double textScale,
  required double narrow,
  required double wide,
  double largeText = 1.5,
}) {
  if (width < narrow || textScale >= largeText) {
    return 1;
  }
  return width >= wide ? 4 : 2;
}

/// Places [cells], given in priority order (see `Highlights.kinds`), on a
/// grid of [columns] columns. Any column count other than 1, 2 or 4 is
/// treated as the nearest of them that does not exceed it.
Arrangement arrangeHighlights(List<HighlightKind> cells, int columns) {
  if (cells.isEmpty) {
    return Arrangement(columns: 1, rows: 0, placements: const <Placement>[]);
  }
  final int c = columns >= 4 ? 4 : (columns >= 2 ? 2 : 1);
  return switch (c) {
    1 => _single(cells),
    2 => _two(cells),
    _ => _four(cells),
  };
}

Arrangement _single(List<HighlightKind> cells) => Arrangement(
      columns: 1,
      rows: cells.length,
      placements: <Placement>[
        for (int i = 0; i < cells.length; i++)
          Placement(cells[i], column: 0, row: i),
      ],
    );

Arrangement _two(List<HighlightKind> cells) {
  final bool featured = cells.first == HighlightKind.featured;
  final List<HighlightKind> others = featured ? cells.sublist(1) : cells;
  final int top = featured ? 1 : 0;
  final List<Placement> placed = <Placement>[
    if (featured)
      const Placement(HighlightKind.featured,
          column: 0, row: 0, columnSpan: 2),
  ];
  int rows = top;
  switch (others.length) {
    case 0:
      break;
    case 1:
      placed.add(Placement(others[0], column: 0, row: top, columnSpan: 2));
      rows = top + 1;
    case 2:
      // Side by side and equal: with two cells there is no tall one, and
      // one tall cell beside nothing would be a hole.
      placed
        ..add(Placement(others[0], column: 0, row: top))
        ..add(Placement(others[1], column: 1, row: top));
      rows = top + 1;
    default:
      placed
        ..add(Placement(others[0], column: 0, row: top, rowSpan: 2))
        ..add(Placement(others[1], column: 1, row: top))
        ..add(Placement(others[2], column: 1, row: top + 1));
      rows = top + 2;
  }
  return Arrangement(columns: 2, rows: rows, placements: placed);
}

Arrangement _four(List<HighlightKind> cells) {
  final bool featured = cells.first == HighlightKind.featured;
  final List<HighlightKind> others = featured ? cells.sublist(1) : cells;
  if (!featured) {
    // One row across the width, the first cell widest.
    final List<Placement> placed = switch (others.length) {
      1 => <Placement>[Placement(others[0], column: 0, row: 0, columnSpan: 4)],
      2 => <Placement>[
          Placement(others[0], column: 0, row: 0, columnSpan: 2),
          Placement(others[1], column: 2, row: 0, columnSpan: 2),
        ],
      _ => <Placement>[
          Placement(others[0], column: 0, row: 0, columnSpan: 2),
          Placement(others[1], column: 2, row: 0),
          Placement(others[2], column: 3, row: 0),
        ],
    };
    return Arrangement(columns: 4, rows: 1, placements: placed);
  }
  // Featured takes the left half, two rows high; the rest share the right.
  final List<Placement> placed = <Placement>[
    Placement(
      HighlightKind.featured,
      column: 0,
      row: 0,
      columnSpan: others.isEmpty ? 4 : 2,
      rowSpan: 2,
    ),
    ...switch (others.length) {
      0 => const <Placement>[],
      1 => <Placement>[
          Placement(others[0], column: 2, row: 0, columnSpan: 2, rowSpan: 2),
        ],
      2 => <Placement>[
          Placement(others[0], column: 2, row: 0, rowSpan: 2),
          Placement(others[1], column: 3, row: 0, rowSpan: 2),
        ],
      _ => <Placement>[
          Placement(others[0], column: 2, row: 0, rowSpan: 2),
          Placement(others[1], column: 3, row: 0),
          Placement(others[2], column: 3, row: 1),
        ],
    },
  ];
  return Arrangement(columns: 4, rows: 2, placements: placed);
}
