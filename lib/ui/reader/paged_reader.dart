/// Paged reading, in the direction the work is meant to be read.
///
/// Two decisions carry this file.
///
/// **One value drives everything.** The scroll direction, the tap zones,
/// the keyboard and any motion all read the same `ReadingDirection`. The
/// classic way to get a manga reader wrong is to reverse the scroll and
/// forget the taps, and the result turns the page backwards when the
/// reader taps forwards — which is invisible to anyone testing with a
/// Western comic.
///
/// **Zoom decides who owns a horizontal drag.** At fit scale a drag can
/// only mean "turn the page"; zoomed in it can only mean "pan". Deciding
/// by zoom *state* rather than by arbitrating between two gesture
/// recognisers is what makes the rule explainable in one sentence and
/// assertable in one line — and it is why this reader should not produce
/// the "sometimes it turns the page when I meant to pan" that every
/// comic reader eventually does.
library;

import 'package:flutter/material.dart';
import 'package:manga_reader/data/http/host_http_client.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/page_reference.dart';
import 'package:manga_reader/domain/model/reading.dart';
import 'package:manga_reader/domain/model/source_failure.dart';
import 'package:manga_reader/ui/reader/page_view_model.dart';
import 'package:manga_reader/ui/reader/reader_image.dart';

class PagedReader extends StatefulWidget {
  const PagedReader({
    required this.client,
    required this.source,
    required this.sourceName,
    required this.pages,
    required this.direction,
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
  final ReadingDirection direction;
  final PageController controller;

  final ValueChanged<int>? onPageChanged;
  final void Function(int index)? onRetryPage;
  final ImageProvider<Object>? imageOverride;

  @override
  State<PagedReader> createState() => _PagedReaderState();
}

class _PagedReaderState extends State<PagedReader> {
  /// Which pages are currently zoomed past fit. While any page is, the
  /// page view stops scrolling so the drag belongs to the pan.
  final Set<int> _zoomed = <int>{};

  /// The tolerance on "back at fit scale".
  ///
  /// Without it, whether a reader can turn the page after pinching out
  /// and back depends on floating-point equality, which is a coin toss
  /// dressed as a rule.
  static const double _fitTolerance = 0.01;

  bool get _anyZoomed => _zoomed.isNotEmpty;

  @override
  Widget build(BuildContext context) => PageView.builder(
        controller: widget.controller,
        // The one value. Reversed for right-to-left, and the tap zones
        // and key bindings read the same field.
        reverse: widget.direction == ReadingDirection.rightToLeft,
        physics: _anyZoomed
            ? const NeverScrollableScrollPhysics()
            : const PageScrollPhysics(),
        itemCount: widget.pages.length,
        onPageChanged: widget.onPageChanged,
        itemBuilder: (BuildContext context, int index) => _ZoomablePage(
          key: ValueKey<int>(index),
          onScaleChanged: (double scale) {
            final bool zoomed = scale > 1 + _fitTolerance;
            if (zoomed == _zoomed.contains(index)) {
              return;
            }
            setState(() {
              if (zoomed) {
                _zoomed.add(index);
              } else {
                _zoomed.remove(index);
              }
            });
          },
          child: Semantics(
            label: 'Page ${index + 1} of ${widget.pages.length}',
            image: true,
            child: ReaderImage(
              client: widget.client,
              source: widget.source,
              page: widget.pages[index],
              imageOverride: widget.imageOverride,
              placeholder: (BuildContext context) =>
                  PagePlaceholder(index: index),
              onFailed: (BuildContext context) => PageFailed(
                index: index,
                // The reader cannot see which failure the image layer
                // met — an ImageProvider's exception arrives with no
                // source attached — so the page reports the one thing
                // that is certainly true and offers the retry.
                failure: const SourceUnreachable(cause: 'page'),
                sourceName: widget.sourceName,
                onRetry: widget.onRetryPage == null
                    ? null
                    : () => widget.onRetryPage!(index),
              ),
            ),
          ),
        ),
      );
}

class _ZoomablePage extends StatefulWidget {
  const _ZoomablePage({
    required this.child,
    required this.onScaleChanged,
    super.key,
  });

  final Widget child;
  final ValueChanged<double> onScaleChanged;

  @override
  State<_ZoomablePage> createState() => _ZoomablePageState();
}

class _ZoomablePageState extends State<_ZoomablePage>
    with SingleTickerProviderStateMixin {
  late final TransformationController _transform =
      TransformationController()..addListener(_report);

  @override
  void dispose() {
    _transform
      ..removeListener(_report)
      ..dispose();
    super.dispose();
  }

  void _report() =>
      widget.onScaleChanged(_transform.value.getMaxScaleOnAxis());

  @override
  Widget build(BuildContext context) => InteractiveViewer(
        transformationController: _transform,
        // Bounded so a page cannot be flung out of view and lost.
        minScale: 1,
        maxScale: 5,
        child: widget.child,
      );
}
