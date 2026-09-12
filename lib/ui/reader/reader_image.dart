/// One page of a chapter, on screen.
///
/// A page and a cover differ in size and in nothing else, so this is
/// [HostImage] with the reader's sizing rather than a second image path.
/// That matters more here than anywhere: a chapter is two hundred images
/// where a shelf is six, so every mistake the cover path made is two
/// hundred times worse.
///
/// The three the cover path already paid for, kept here on purpose:
///
///   - **Never a stock network image.** One would open its own HTTP
///     client and route every page around the rate limiter feature 001
///     built — the app would be a careful citizen in its metadata calls
///     while hammering the same host with pages.
///   - **Decoded at the size it is displayed at**, which Principle IV
///     requires and which is the difference between a chapter that fits
///     under the 96 MB ceiling and one that does not.
///   - **Never a decode target of zero.** A widget can be laid out at
///     zero width for one frame — Android reports a zero viewport before
///     its first surface — and a zero baked into the image cache poisons
///     that page for the life of the process.
library;

import 'package:flutter/material.dart';
import 'package:manga_reader/data/http/host_http_client.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/page_reference.dart';
import 'package:manga_reader/ui/image/cover_image.dart';

class ReaderImage extends StatelessWidget {
  const ReaderImage({
    required this.client,
    required this.source,
    required this.page,
    this.fit = BoxFit.contain,
    this.imageOverride,
    this.onFailed,
    this.placeholder,
    super.key,
  });

  final HostHttpClient client;
  final SourceId source;
  final PageReference page;

  /// Contain, not cover: a page is the content, and cropping it to fill a
  /// box would hide the artwork the reader came for.
  final BoxFit fit;

  /// A seam for tests, as on [CoverImage], and only for tests.
  final ImageProvider<Object>? imageOverride;

  /// What to draw in this page's own space when it cannot be fetched.
  final Widget Function(BuildContext context)? onFailed;

  /// What to draw while it is on its way.
  final Widget Function(BuildContext context)? placeholder;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double width = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : MediaQuery.sizeOf(context).width;
          final int scaled =
              (width * MediaQuery.devicePixelRatioOf(context)).round();

          return Image(
            image: imageOverride ??
                HostImage(
                  client: client,
                  source: source,
                  url: page.imageUrl,
                  headers: page.requestHeaders,
                  // Null rather than zero: see the note at the top.
                  decodeWidth: scaled > 0 ? scaled : null,
                ),
            fit: fit,
            errorBuilder: (BuildContext context, Object error,
                    StackTrace? stack) =>
                onFailed?.call(context) ?? const SizedBox.expand(),
            frameBuilder: (BuildContext context, Widget child, int? frame,
                    bool wasSync) =>
                frame == null
                    ? (placeholder?.call(context) ?? const SizedBox.expand())
                    : child,
          );
        },
      );
}
