/// What the reader can see when they ask for it.
///
/// Hidden while reading, because the page is the content and everything
/// else is in front of it. Summoned deliberately — a tap in the central
/// band, or a key — and never by accident, because a reader who
/// summons the interface every time they turn a page has an interface
/// instead of a book.
library;

import 'package:flutter/material.dart' hide Title;
import 'package:manga_reader/design/focus/pressable.dart';
import 'package:manga_reader/design/theme/app_theme.dart';

class ReaderChrome extends StatelessWidget {
  const ReaderChrome({
    required this.visible,
    required this.chapterName,
    required this.page,
    required this.pageCount,
    this.onBack,
    this.onOpenSettings,
    super.key,
  });

  final bool visible;
  final String chapterName;

  /// Zero-based, shown one-based: a reader counts from one.
  final int page;
  final int pageCount;

  final VoidCallback? onBack;
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    if (!visible) {
      // Nothing at all, rather than something transparent: an invisible
      // widget still takes taps, and taking a tap that was meant to turn
      // the page is the worst thing this surface could do.
      return const SizedBox.shrink();
    }

    return Column(
      children: <Widget>[
        _Bar(
          child: Row(
            children: <Widget>[
              if (onBack != null)
                Pressable(
                  onPressed: onBack,
                  semanticLabel: 'Back to the chapter list',
                  builder: (BuildContext context, bool highlighted) => Padding(
                    padding: EdgeInsets.all(t.spacing.snug),
                    child: Icon(Icons.arrow_back, color: t.colour.onSurface),
                  ),
                ),
              SizedBox(width: t.spacing.snug),
              Expanded(
                child: Text(
                  chapterName,
                  style: t.type.titleSmall.copyWith(color: t.colour.onSurface),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (onOpenSettings != null)
                Pressable(
                  onPressed: onOpenSettings,
                  semanticLabel: 'Reading settings',
                  builder: (BuildContext context, bool highlighted) => Padding(
                    padding: EdgeInsets.all(t.spacing.snug),
                    child: Icon(Icons.tune, color: t.colour.onSurface),
                  ),
                ),
            ],
          ),
        ),
        const Spacer(),
        _Bar(
          child: Center(
            child: Semantics(
              // Announced as a position, not as a decoration: a screen
              // reader user needs to know where they are as much as a
              // sighted one does.
              label: 'Page ${page + 1} of $pageCount',
              child: Text(
                '${page + 1} / $pageCount',
                style: t.type.label.copyWith(color: t.colour.onSurface),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A band the chrome sits on, so text over artwork stays legible
/// whatever the artwork is doing underneath it.
class _Bar extends StatelessWidget {
  const _Bar({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    return SafeArea(
      bottom: false,
      child: DecoratedBox(
        decoration: BoxDecoration(color: t.colour.surface),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: t.spacing.snug,
            vertical: t.spacing.tight,
          ),
          child: child,
        ),
      ),
    );
  }
}
