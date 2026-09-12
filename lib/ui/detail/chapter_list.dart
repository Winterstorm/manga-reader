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
import 'package:manga_reader/ui/detail/chapter_label.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/domain/model/chapter.dart';
import 'package:manga_reader/domain/model/identifiers.dart';

class ChapterList extends StatelessWidget {
  const ChapterList({
    required this.chapters,
    this.finished = const <ChapterId>{},
    this.onOpen,
    this.onSetRead,
    super.key,
  });

  final List<Chapter> chapters;

  /// Which of them are read. A set rather than a flag per chapter,
  /// because it comes from one query for the whole title.
  final Set<ChapterId> finished;

  final void Function(Chapter chapter)? onOpen;

  /// Sets a chapter's read state by hand.
  ///
  /// Required by FR-014b, and not a nicety: marking every earlier
  /// chapter read when a later one is finished is a guess, and it is
  /// wrong for anyone who jumps to the newest chapter of a running
  /// series — which is most people, most of the time. A guess that
  /// cannot be undone is worse than no guess.
  final void Function(Chapter chapter, {required bool read})? onSetRead;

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
        read: finished.contains(chapters[index].id),
        onOpen: onOpen,
        onSetRead: onSetRead,
      ),
    );
  }
}

class _ChapterRow extends StatelessWidget {
  const _ChapterRow({
    required this.chapter,
    required this.position,
    required this.read,
    this.onOpen,
    this.onSetRead,
  });

  final Chapter chapter;
  final int position;
  final bool read;
  final void Function(Chapter chapter)? onOpen;
  final void Function(Chapter chapter, {required bool read})? onSetRead;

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
                      // Dimmed rather than struck through or hidden: a
                      // read chapter is still a chapter someone may want
                      // to reread, and it has to stay legible.
                      style: t.type.body.copyWith(
                        color:
                            read ? t.colour.onSurfaceMuted : t.colour.onSurface,
                      ),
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
              if (onSetRead != null) _ReadToggle(
                chapter: chapter,
                label: _primary(),
                read: read,
                onSetRead: onSetRead!,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _primary() => chapterLabel(chapter);

  String? _secondary() {
    final List<String> parts = <String>[
      // Marked as a position, not a number: `#4` cannot be mistaken for
      // chapter four the way "Chapter 4" can.
      ?chapterPositionLabel(chapter, position: position),
      if (chapter.scanlator != null) chapter.scanlator!,
      if (chapter.publishedAt != null) _date(chapter.publishedAt!),
    ];
    return parts.isEmpty ? null : parts.join('  ·  ');
  }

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
    if (since.inDays == 1) {
      return 'yesterday';
    }
    if (since.inDays < 30) {
      return '${since.inDays} days ago';
    }
    return '${when.year}-${when.month.toString().padLeft(2, '0')}-'
        '${when.day.toString().padLeft(2, '0')}';
  }

  String _label() {
    final String base =
        _secondary() == null ? _primary() : '${_primary()}, ${_secondary()}';
    // Said aloud, not only shown in a colour: a dimmed row is invisible
    // to a screen reader and to anyone who cannot tell the two greys
    // apart.
    return read ? '$base, read' : base;
  }
}

/// The read state, as the control that changes it.
///
/// One thing rather than two: an indicator beside a separate button
/// would be two places to keep in agreement, and the state is small
/// enough to be its own switch.
class _ReadToggle extends StatelessWidget {
  const _ReadToggle({
    required this.chapter,
    required this.label,
    required this.read,
    required this.onSetRead,
  });

  final Chapter chapter;
  final String label;
  final bool read;
  final void Function(Chapter chapter, {required bool read}) onSetRead;

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    return Pressable(
      onPressed: () => onSetRead(chapter, read: !read),
      // Named for the chapter it belongs to, so a screen reader does not
      // announce three thousand identical switches.
      semanticLabel: 'Mark $label as ${read ? 'unread' : 'read'}',
      radius: t.radius.pill,
      builder: (BuildContext context, bool highlighted) => Padding(
        padding: EdgeInsets.all(t.spacing.snug),
        child: Icon(
          read ? Icons.check_circle : Icons.circle_outlined,
          color: read ? t.colour.onSurface : t.colour.onSurfaceMuted,
        ),
      ),
    );
  }
}
