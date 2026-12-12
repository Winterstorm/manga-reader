/// One title, as a tile on a shelf.
///
/// Its contract is narrow and load-bearing: it occupies exactly the space
/// the density profile says a tile occupies, before anything loads and
/// whatever the data turns out to be. A tile that resizes itself around a
/// long name makes an entire shelf jump when one cover arrives.
library;

// Flutter's Title widget sets the OS window title and is not what this
// app means by a title. Hiding it here is the convention across lib/ui.
import 'package:flutter/material.dart' hide Title;
import 'package:manga_reader/data/http/host_http_client.dart';
import 'package:manga_reader/design/focus/focus_ring.dart';
import 'package:manga_reader/design/motion/motion.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/ui/image/cover_image.dart';

class CoverTile extends StatefulWidget {
  const CoverTile({
    required this.client,
    required this.title,
    this.onOpen,
    this.focused = false,
    this.heroTag,
    this.onHighlight,
    this.imageOverride,
    super.key,
  });

  final HostHttpClient client;
  final Title title;
  final VoidCallback? onOpen;

  /// Forced on, for tests and for a caller that drives focus itself. The
  /// tile also tracks its own focus and hover.
  final bool focused;

  /// Scoped by placement, because the same title can be on screen twice.
  /// Null means this tile does not participate in the transition.
  final String? heroTag;

  /// Fires when the tile becomes, or stops being, the thing the reader is
  /// pointing at. The ambient palette follows this.
  final void Function(Title title, bool highlighted)? onHighlight;

  /// Passed straight through to [CoverImage]; a test seam, nothing more.
  final ImageProvider<Object>? imageOverride;

  @override
  State<CoverTile> createState() => _CoverTileState();

  /// Two lines of the label style, at whatever text scale the reader has
  /// chosen — so the reservation grows with the type rather than clipping
  /// it (FR-009).
  static double labelHeight(BuildContext context) {
    final Tokens t = context.tokens;
    final double lineHeight =
        (t.type.titleSmall.fontSize ?? t.spacing.base) *
        (t.type.titleSmall.height ?? 1);
    return MediaQuery.textScalerOf(context).scale(lineHeight) * 2;
  }

  /// The tile's full height, cover and label together.
  ///
  /// Exposed because a shelf must reserve exactly this and nothing else. A
  /// shelf that guesses overflows the moment the reader enlarges their
  /// type — which is how this was found: by seven pixels, in a test.
  static double heightFor(BuildContext context) {
    final Tokens t = context.tokens;
    return t.density.tileHeight +
        t.spacing.snug +
        CoverTile.labelHeight(context);
  }
}

class _CoverTileState extends State<CoverTile> {
  bool _hovered = false;
  bool _focused = false;

  /// One state, three causes. Giving focus the same response as hover is
  /// FR-014, and it is the difference between a keyboard being supported
  /// and a keyboard being tolerated: if hover were the only signal, a
  /// reader who never touches a mouse would never learn that a tile is a
  /// thing you can open.
  bool get _highlighted => widget.focused || _hovered || _focused;

  void _set(void Function() change) {
    final bool before = _highlighted;
    setState(change);
    if (_highlighted != before) {
      widget.onHighlight?.call(widget.title, _highlighted);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    final double width = t.density.tileWidth;
    final Title title = widget.title;

    return Semantics(
      label: title.name,
      button: widget.onOpen != null,
      child: SizedBox(
        width: width,
        child: FocusableActionDetector(
          // Registered on the node that holds focus, for the reason
          // spelled out in Pressable: an Actions lookup walks up from
          // the focused node, so the InkWell's own handler below it is
          // unreachable and the tile would be focusable but unopenable.
          actions: <Type, Action<Intent>>{
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (ActivateIntent intent) {
                widget.onOpen?.call();
                return null;
              },
            ),
          },
          onShowFocusHighlight: (bool value) => _set(() => _focused = value),
          onShowHoverHighlight: (bool value) => _set(() => _hovered = value),
          mouseCursor: widget.onOpen == null
              ? MouseCursor.defer
              : SystemMouseCursors.click,
          child: InkWell(
            onTap: widget.onOpen,
            borderRadius: BorderRadius.circular(t.radius.soft),
            // One Tab stop per tile: the detector above holds focus.
            canRequestFocus: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Respond(
                  active: _highlighted,
                  // The ring is not motion, so it survives both reduced
                  // motion and the neutral treatment. When travel is off
                  // it is the whole of the response — which is why it
                  // has to differ in shape and not only in colour.
                  child: FocusRing(
                    visible: _highlighted,
                    radius: t.radius.soft,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(t.radius.soft),
                        boxShadow: _highlighted
                            ? t.elevation.raised()
                            : t.elevation.resting(),
                      ),
                      child: SharedElement(
                        tag: widget.heroTag,
                        child: CoverImage(
                          client: widget.client,
                          source: title.id.source,
                          url: title.coverRef,
                          title: title.name,
                          width: width,
                          height: t.density.tileHeight,
                          imageOverride: widget.imageOverride,
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: t.spacing.snug),
                // Two lines, always. A title of one word and a title of
                // three hundred characters must occupy the same height or
                // the shelf below shifts as covers resolve.
                SizedBox(
                  height: CoverTile.labelHeight(context),
                  child: Text(
                    title.name,
                    style: t.type.titleSmall.copyWith(color: t.colour.onGround),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
