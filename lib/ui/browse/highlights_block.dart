/// The highlights block at the top of Browse (feature 004).
///
/// It decides nothing. `selectHighlights` chose the cells and
/// `arrangeHighlights` placed them; this draws the placement.
///
/// Every arrangement can be cut into rows and columns without slicing a
/// cell, so it is built as nested rows and columns rather than a grid of
/// fixed row heights. Rows size to their tallest cell and siblings stretch
/// to match, which keeps the block free of holes at any text size without
/// a single height written down.
library;

import 'package:flutter/material.dart' hide Title;
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/ui/browse/highlight_arrangement.dart';
import 'package:manga_reader/ui/browse/highlight_cell.dart';
import 'package:manga_reader/ui/browse/highlights.dart';

typedef HighlightCellBuilder = Widget Function(
  BuildContext context,
  HighlightKind kind,
  CellShape shape,
);

class HighlightsBlock extends StatelessWidget {
  const HighlightsBlock({
    required this.kinds,
    required this.cellBuilder,
    super.key,
  });

  /// In priority order, as `Highlights.kinds` gives them.
  final List<HighlightKind> kinds;
  final HighlightCellBuilder cellBuilder;

  @override
  Widget build(BuildContext context) {
    if (kinds.isEmpty) {
      return const SizedBox.shrink();
    }
    final Tokens t = context.tokens;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: t.spacing.gutter),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints:
              BoxConstraints(maxWidth: t.composition.contentMaxWidth),
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final int columns = columnsFor(
                width: constraints.maxWidth,
                textScale: MediaQuery.textScalerOf(context).scale(1),
                narrow: t.composition.narrowThreshold,
                wide: t.composition.wideThreshold,
              );
              final Arrangement arrangement =
                  arrangeHighlights(kinds, columns);
              // Focus visits cells in priority order, whatever their
              // position on screen — the order the reader was told they
              // matter in.
              return FocusTraversalGroup(
                policy: OrderedTraversalPolicy(),
                child: _Region(
                  arrangement: arrangement,
                  placements: arrangement.placements,
                  left: 0,
                  top: 0,
                  right: arrangement.columns,
                  bottom: arrangement.rows,
                  bounded: false,
                  cell: (Placement p) => FocusTraversalOrder(
                    order: NumericFocusOrder(
                      arrangement.placements.indexOf(p).toDouble(),
                    ),
                    child: cellBuilder(context, p.kind, _shapeOf(p)),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  static CellShape _shapeOf(Placement p) {
    if (p.kind == HighlightKind.featured) {
      return CellShape.featured;
    }
    return p.rowSpan > 1 && p.columnSpan == 1
        ? CellShape.tall
        : CellShape.compact;
  }
}

/// A rectangle of the arrangement, drawn by cutting it in two where no
/// cell crosses the cut.
class _Region extends StatelessWidget {
  const _Region({
    required this.arrangement,
    required this.placements,
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
    required this.bounded,
    required this.cell,
  });

  final Arrangement arrangement;
  final List<Placement> placements;
  final int left;
  final int top;
  final int right;
  final int bottom;

  /// True inside a row, where the height is the row's and children share
  /// it; false at the top, where the block grows to fit its content.
  final bool bounded;
  final Widget Function(Placement p) cell;

  @override
  Widget build(BuildContext context) {
    if (placements.length == 1) {
      return cell(placements.single);
    }
    final double gap = context.tokens.spacing.snug;

    for (int r = top + 1; r < bottom; r++) {
      if (placements.every((Placement p) =>
          p.row + p.rowSpan <= r || p.row >= r)) {
        final _Region above = _sub(placements, left, top, right, r);
        final _Region below = _sub(placements, left, r, right, bottom);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: bounded ? MainAxisSize.max : MainAxisSize.min,
          children: <Widget>[
            _share(above, r - top),
            SizedBox(height: gap),
            _share(below, bottom - r),
          ],
        );
      }
    }
    for (int c = left + 1; c < right; c++) {
      if (placements.every((Placement p) =>
          p.column + p.columnSpan <= c || p.column >= c)) {
        final _Region before = _sub(placements, left, top, c, bottom)
            ._within(bounded: true);
        final _Region after = _sub(placements, c, top, right, bottom)
            ._within(bounded: true);
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(flex: c - left, child: before),
              SizedBox(width: gap),
              Expanded(flex: right - c, child: after),
            ],
          ),
        );
      }
    }
    // Unreachable for the arrangements `arrangeHighlights` produces, all
    // of which can be cut; a list is the honest fallback if one ever
    // cannot.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[for (final Placement p in placements) cell(p)],
    );
  }

  /// Inside a stretched row the two halves of a column cut share the row's
  /// height by how many rows each holds; at the top they size to content.
  Widget _share(_Region region, int rows) =>
      bounded ? Expanded(flex: rows, child: region) : region;

  _Region _sub(List<Placement> all, int l, int t, int r, int b) => _Region(
        arrangement: arrangement,
        placements: <Placement>[
          for (final Placement p in all)
            if (p.column >= l &&
                p.column + p.columnSpan <= r &&
                p.row >= t &&
                p.row + p.rowSpan <= b)
              p,
        ],
        left: l,
        top: t,
        right: r,
        bottom: b,
        bounded: bounded,
        cell: cell,
      );

  _Region _within({required bool bounded}) => _Region(
        arrangement: arrangement,
        placements: placements,
        left: left,
        top: top,
        right: right,
        bottom: bottom,
        bounded: bounded,
        cell: cell,
      );
}
