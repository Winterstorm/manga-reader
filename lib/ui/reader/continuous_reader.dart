/// Continuous reading, for work drawn to be scrolled.
///
/// A webtoon is one long strip cut into files, and paging it puts a seam
/// in the middle of a panel. So this is a lazy vertical list over the
/// same page references the paged surface uses — one page list, two
/// surfaces, and the mode chooses.
///
/// It is lazy because a chapter is two hundred images and a reader who
/// opens one should pay for the three on screen. And it stops at the end
/// of the chapter like the paged surface does: chaining the next chapter
/// into the same scroll was considered and rejected, because it buys a
/// reader with no single open chapter and spreads preloading,
/// cancellation and progress across two at once.
library;

import 'package:flutter/material.dart';
import 'package:manga_reader/data/http/host_http_client.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/page_reference.dart';
import 'package:manga_reader/domain/model/source_failure.dart';
import 'package:manga_reader/ui/reader/page_view_model.dart';
import 'package:manga_reader/ui/reader/reader_image.dart';

class ContinuousReader extends StatelessWidget {
  const ContinuousReader({
    required this.client,
    required this.source,
    required this.sourceName,
    required this.pages,
    required this.controller,
    this.onPageChanged,
    this.onRetryPage,
    this.imageOverride,
    super.key,
  });

  final HostHttpClient client;
  final SourceId source;
  final String sourceName;
  final List<PageReference> pages;
  final ScrollController controller;

  final ValueChanged<int>? onPageChanged;
  final void Function(int index)? onRetryPage;
  final ImageProvider<Object>? imageOverride;

  /// The height a page occupies before its own is known.
  ///
  /// Reserved rather than left to collapse: a list whose items grow as
  /// images arrive is a list that jumps under the reader's thumb. The
  /// number is a tall-page ratio from the layout scale, not a guess at
  /// any particular page.
  static double reservedHeight(BuildContext context) =>
      MediaQuery.sizeOf(context).width * _pageAspect;

  static const double _pageAspect = 1.45;

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    final double reserved = reservedHeight(context);

    return NotificationListener<ScrollNotification>(
      onNotification: (ScrollNotification notification) {
        if (onPageChanged != null && notification is ScrollUpdateNotification) {
          final int index =
              (notification.metrics.pixels / reserved).floor().clamp(
                    0,
                    pages.isEmpty ? 0 : pages.length - 1,
                  );
          onPageChanged!(index);
        }
        return false;
      },
      child: ListView.separated(
        controller: controller,
        // Lazily built: a chapter of two hundred costs what three cost
        // until somebody scrolls.
        itemCount: pages.length,
        separatorBuilder: (BuildContext context, int index) =>
            SizedBox(height: t.spacing.hair),
        itemBuilder: (BuildContext context, int index) => SizedBox(
          height: reserved,
          child: Semantics(
            label: 'Page ${index + 1} of ${pages.length}',
            image: true,
            child: ReaderImage(
              client: client,
              source: source,
              page: pages[index],
              // Width-fitting: a strip is read by scrolling, so a page
              // fills the width and takes whatever height it needs.
              fit: BoxFit.fitWidth,
              imageOverride: imageOverride,
              placeholder: (BuildContext context) =>
                  PagePlaceholder(index: index),
              onFailed: (BuildContext context) => PageFailed(
                index: index,
                failure: const SourceUnreachable(cause: 'page'),
                sourceName: sourceName,
                onRetry:
                    onRetryPage == null ? null : () => onRetryPage!(index),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
