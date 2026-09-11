/// A horizontally scrolling row of tiles with a heading.
///
/// The unit the browse surface is composed from (FR-006). A shelf is not a
/// grid with one row: it scrolls sideways on purpose, so that the vertical
/// axis stays a list of *kinds* of thing and the horizontal one stays a
/// list of things — which is what makes a storefront legible at a glance
/// and a grid of two hundred covers not.
library;

import 'package:flutter/material.dart' hide Title;
import 'package:manga_reader/data/http/host_http_client.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/ui/browse/cover_tile.dart';
import 'package:manga_reader/ui/states/state_renderers.dart';

class Shelf extends StatelessWidget {
  const Shelf({
    required this.heading,
    required this.client,
    required this.titles,
    this.onOpen,
    this.isLoading = false,
    this.placeholderCount = 6,
    this.imageOverride,
    super.key,
  });

  final String heading;
  final HostHttpClient client;
  final List<Title> titles;
  final void Function(Title title)? onOpen;

  /// While loading, the shelf shows placeholders of exactly the tile size,
  /// so the row does not change height when content arrives (FR-013).
  final bool isLoading;
  final int placeholderCount;

  /// Test seam, passed down to every tile.
  final ImageProvider<Object>? imageOverride;

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    // Asked for, never guessed. The tile knows how tall it is, and it
    // grows with the reader's text scale.
    final double rowHeight = CoverTile.heightFor(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: EdgeInsets.symmetric(horizontal: t.spacing.gutter),
          child: Text(
            heading,
            style: t.type.titleLarge.copyWith(color: t.colour.onGround),
          ),
        ),
        SizedBox(height: t.spacing.snug),
        SizedBox(
          height: rowHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: t.spacing.gutter),
            // Lazily built: a shelf of two hundred covers costs the same as
            // a shelf of eight until someone scrolls it.
            itemCount: isLoading ? placeholderCount : titles.length,
            separatorBuilder: (BuildContext context, int index) =>
                SizedBox(width: t.spacing.base),
            itemBuilder: (BuildContext context, int index) {
              if (isLoading) {
                return ContentPlaceholder(
                  width: t.density.tileWidth,
                  height: t.density.tileHeight,
                );
              }
              final Title title = titles[index];
              return CoverTile(
                client: client,
                title: title,
                onOpen: onOpen == null ? null : () => onOpen!(title),
                imageOverride: imageOverride,
              );
            },
          ),
        ),
      ],
    );
  }
}
