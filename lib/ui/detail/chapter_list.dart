/// A title's chapters.
///
/// Built lazily, because a title with three thousand chapters is ordinary
/// and a list that materialises every row would make opening one a visible
/// pause.
///
/// Every field except the identifier can be absent, and this renders that
/// honestly: a chapter with no number shows its name, a chapter with
/// neither shows its position, and an unreadable date shows nothing rather
/// than a guess. Feature 001 refused to invent those values; inventing
/// them here would undo that one layer up.
library;

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:manga_reader/design/focus/pressable.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/domain/model/chapter.dart';

class ChapterList extends StatelessWidget {
  const ChapterList({required this.chapters, this.onOpen, super.key});

  final List<Chapter> chapters;
  final void Function(Chapter chapter)? onOpen;

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    return SliverList.separated(
      itemCount: chapters.length,
      separatorBuilder: (BuildContext context, int index) =>
          Divider(height: t.spacing.hair, color: t.colour.outline),
      itemBuilder: (BuildContext context, int index) => _ChapterRow(
        chapter: chapters[index],
        position: chapters.length - index,
        onOpen: onOpen,
      ),
    );
  }
}

class _ChapterRow extends StatelessWidget {
  const _ChapterRow({
    required this.chapter,
    required this.position,
    this.onOpen,
  });

  final Chapter chapter;
  final int position;
  final void Function(Chapter chapter)? onOpen;

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    return Pressable(
      onPressed: onOpen == null ? null : () => onOpen!(chapter),
      semanticLabel: _label(),
      radius: t.radius.sharp,
      builder: (BuildContext context, bool highlighted) => DecoratedBox(
        decoration: BoxDecoration(color: highlighted ? t.colour.surface : null),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: t.spacing.gutter,
            vertical: t.spacing.snug,
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      _primary(),
                      style: t.type.body.copyWith(color: t.colour.onSurface),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (_secondary() != null)
                      Text(
                        _secondary()!,
                        style: t.type.label.copyWith(
                          color: t.colour.onSurfaceMuted,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// What to call a chapter that may have told us nothing about itself.
  String _primary() {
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
    // Neither.
    //
    // The first version returned a positional chapter number, and a
    // golden caught what that means: a list holding a real chapter 1
    // and an unnumbered one in fourth place rendered two rows both
    // reading "Chapter 1". Feature 001 refused to invent a chapter
    // number, and this had quietly reinvented it one layer up — worse,
    // as a number that can collide with a real one.
    //
    // So the row says it has no number, and its position moves to the
    // second line where it reads as a position rather than as a number.
    return 'Unnumbered chapter';
  }

  /// True when the row's own title says nothing that tells two
  /// chapters apart.
  bool get _anonymous => chapter.number == null && chapter.name == null;

  String? _secondary() {
    final List<String> parts = <String>[
      // Marked as a position, not a number: `#4` cannot be mistaken for
      // chapter four the way "Chapter 4" can.
      if (_anonymous) '#$position in this list',
      if (chapter.scanlator != null) chapter.scanlator!,
      if (chapter.publishedAt != null) _date(chapter.publishedAt!),
    ];
    return parts.isEmpty ? null : parts.join('  ·  ');
  }

  static String _number(double n) =>
      n == n.roundToDouble() ? 'Chapter ${n.toInt()}' : 'Chapter $n';

  static String _date(DateTime when) {
    // clock.now(), not DateTime.now(), for the reason the rate limiter
    // gives: code whose output depends on the wall clock can only be
    // tested by really waiting — or, as happened here, produces a golden
    // image that passes on the day it was taken and fails on every day
    // after it.
    final Duration since = clock.now().difference(when);
    if (since.inDays < 1) {
      return 'today';
    }
    if (since.inDays < 30) {
      return '${since.inDays} days ago';
    }
    return '${when.year}-${when.month.toString().padLeft(2, '0')}-'
        '${when.day.toString().padLeft(2, '0')}';
  }

  String _label() =>
      _secondary() == null ? _primary() : '${_primary()}, ${_secondary()}';
}
