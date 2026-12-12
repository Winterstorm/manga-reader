/// One cell of the highlights block (feature 004).
///
/// A cell says in words why it is there — size alone is a meaning a
/// screen reader cannot announce and a reader may not infer — and shows
/// the cover at a cover's proportions, beside its text when the cell is
/// wider than a cover and above it when the cell is tall. A cover is never
/// cropped to fit a cell.
library;

import 'package:clock/clock.dart';
import 'package:flutter/material.dart' hide Title;
import 'package:manga_reader/data/http/host_http_client.dart';
import 'package:manga_reader/design/focus/pressable.dart';
import 'package:manga_reader/design/motion/motion.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/ui/image/cover_image.dart';

/// How a cell places its cover.
enum CellShape {
  /// The largest cell: a full-size cover beside the text.
  featured,

  /// Two rows high: the cover above the text.
  tall,

  /// A small cover beside the text.
  compact,
}

/// The newest chapter of a title, once it is known (spec FR-003a).
@immutable
class ChapterLine {
  const ChapterLine({required this.label, this.publishedAt});

  final String label;
  final DateTime? publishedAt;

  /// "Chapter 142 · 2 hours ago", or just the label when the source gave
  /// no date. Uses the clock rather than the wall clock so golden images
  /// do not drift with the calendar.
  String describe() {
    final DateTime? when = publishedAt;
    if (when == null) {
      return label;
    }
    return '$label · ${_ago(clock.now().difference(when))}';
  }

  static String _ago(Duration d) {
    if (d.inMinutes < 1) {
      return 'just now';
    }
    if (d.inHours < 1) {
      return d.inMinutes == 1 ? '1 minute ago' : '${d.inMinutes} minutes ago';
    }
    if (d.inDays < 1) {
      return d.inHours == 1 ? '1 hour ago' : '${d.inHours} hours ago';
    }
    if (d.inDays == 1) {
      return 'yesterday';
    }
    return '${d.inDays} days ago';
  }
}

class HighlightCellView extends StatelessWidget {
  const HighlightCellView({
    required this.client,
    required this.source,
    required this.reason,
    required this.name,
    required this.shape,
    this.coverRef,
    this.detail,
    this.progress,
    this.progressLabel,
    this.heroTag,
    this.onOpen,
    this.imageOverride,
    super.key,
  });

  final HostHttpClient client;
  final SourceId source;

  /// Why the cell is in the block, in words: "Trending · new chapter".
  final String reason;
  final String name;
  final CellShape shape;
  final String? coverRef;

  /// A second line: the newest chapter, or where reading stopped.
  final String? detail;

  /// From 0 to 1, for Continue reading. Drawn as a bar and also said in
  /// [progressLabel], so it never depends on colour alone.
  final double? progress;
  final String? progressLabel;

  final String? heroTag;
  final VoidCallback? onOpen;

  /// Test seam, as on CoverImage.
  final ImageProvider<Object>? imageOverride;

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    final String label = <String>[
      reason,
      name,
      ?detail,
      ?progressLabel,
    ].join(', ');

    return Pressable(
      onPressed: onOpen,
      semanticLabel: label,
      radius: t.radius.round,
      builder: (BuildContext context, bool highlighted) => DecoratedBox(
        decoration: BoxDecoration(
          color: (highlighted ? t.colour.surfaceRaised : t.colour.surface)
              .withValues(alpha: 1 - t.composition.surfaceTranslucency),
          borderRadius: BorderRadius.circular(t.radius.round),
          border: Border.all(color: t.colour.outline),
        ),
        child: Padding(
          padding: EdgeInsets.all(t.spacing.base),
          child: ExcludeSemantics(child: _content(context, t)),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, Tokens t) => switch (shape) {
        CellShape.featured => Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _cover(t, t.composition.featuredCoverWidth),
              SizedBox(width: t.spacing.base),
              Expanded(child: _text(t, nameStyle: t.type.titleLarge)),
            ],
          ),
        CellShape.compact => Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _cover(t, t.composition.cellCoverWidth),
              SizedBox(width: t.spacing.snug),
              Expanded(child: _text(t, nameStyle: t.type.titleSmall)),
            ],
          ),
        // No LayoutBuilder here: the block sizes its rows to their
        // intrinsic height, which a LayoutBuilder cannot report. The cover
        // is given its width and the cell's own constraints shrink it if
        // the column is ever narrower.
        CellShape.tall => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              _reason(t),
              SizedBox(height: t.spacing.snug),
              _cover(t, t.composition.tallCoverWidth),
              SizedBox(height: t.spacing.snug),
              _text(t, nameStyle: t.type.titleSmall, withReason: false),
            ],
          ),
      };

  Widget _cover(Tokens t, double width) => SharedElement(
        tag: heroTag,
        child: CoverImage(
          client: client,
          source: source,
          url: coverRef,
          title: name,
          width: width,
          height: width / t.density.tileAspect,
          imageOverride: imageOverride,
        ),
      );

  // Two lines: the reason is the cell's meaning, and at the largest text
  // size one line cuts "#1 Popular this week" down to "#1 Popular thi…".
  Widget _reason(Tokens t) => Text(
        reason.toUpperCase(),
        style: t.type.label.copyWith(color: t.colour.accent),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      );

  Widget _text(
    Tokens t, {
    required TextStyle nameStyle,
    bool withReason = true,
  }) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (withReason) ...<Widget>[
            _reason(t),
            SizedBox(height: t.spacing.tight),
          ],
          Text(
            name,
            style: nameStyle.copyWith(color: t.colour.onSurface),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (detail != null) ...<Widget>[
            SizedBox(height: t.spacing.tight),
            Text(
              detail!,
              style: t.type.label.copyWith(color: t.colour.onSurfaceMuted),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          if (progress != null) ...<Widget>[
            SizedBox(height: t.spacing.snug),
            ClipRRect(
              borderRadius: BorderRadius.circular(t.radius.pill),
              child: LinearProgressIndicator(
                value: progress!.clamp(0, 1).toDouble(),
                minHeight: t.spacing.tight,
                color: t.colour.accent,
                backgroundColor: t.colour.outline,
              ),
            ),
          ],
          if (progressLabel != null) ...<Widget>[
            SizedBox(height: t.spacing.tight),
            Text(
              progressLabel!,
              style: t.type.label.copyWith(color: t.colour.onSurfaceMuted),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      );
}
