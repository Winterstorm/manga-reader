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
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/ui/image/cover_image.dart';

class CoverTile extends StatelessWidget {
  const CoverTile({
    required this.client,
    required this.title,
    this.onOpen,
    this.focused = false,
    this.imageOverride,
    super.key,
  });

  final HostHttpClient client;
  final Title title;
  final VoidCallback? onOpen;

  /// Drawn statically here. Making focus respond — and giving hover the
  /// same response — belongs to the motion system in User Story 2, so that
  /// reduced motion can reach it in one place (FR-014, FR-015).
  final bool focused;

  /// Passed straight through to [CoverImage]; a test seam, nothing more.
  final ImageProvider<Object>? imageOverride;

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    final double width = t.density.tileWidth;

    return Semantics(
      label: title.name,
      button: onOpen != null,
      child: SizedBox(
        width: width,
        child: InkWell(
          onTap: onOpen,
          borderRadius: BorderRadius.circular(t.radius.soft),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(t.radius.soft),
                  border: focused
                      ? Border.all(
                          color: t.colour.focus,
                          width: t.density.focusRingWidth,
                        )
                      : null,
                  boxShadow: t.elevation.resting(),
                ),
                child: CoverImage(
                  client: client,
                  source: title.id.source,
                  url: title.coverRef,
                  title: title.name,
                  width: width,
                  height: t.density.tileHeight,
                  imageOverride: imageOverride,
                ),
              ),
              SizedBox(height: t.spacing.snug),
              // Two lines, always. A title of one word and a title of three
              // hundred characters must occupy the same height or the shelf
              // below shifts as covers resolve.
              SizedBox(
                height: labelHeight(context),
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
    );
  }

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
    return t.density.tileHeight + t.spacing.snug + labelHeight(context);
  }
}
