/// Three pages forward, one back, cancelled on leaving.
///
/// Explicit rather than left to a scroll view's cache extent, for two
/// reasons that are requirements rather than preferences: FR-017 names a
/// number, so the number has to be somewhere a test can read it, and
/// FR-018 requires cancelling, which an emergent cache offers no handle
/// for.
///
/// It fetches through the same image provider the surfaces display
/// with, so a preloaded page uses the page-image lane, the rate limiter
/// and the source's own headers — and arrives in the same cache entry
/// the surface will ask for, rather than a second one that doubles the
/// memory.
library;

import 'package:flutter/widgets.dart';
import 'package:manga_reader/data/http/host_http_client.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/page_reference.dart';
import 'package:manga_reader/ui/image/cover_image.dart';

/// How far ahead and behind. The constitution's numbers.
const int preloadForward = 3;
const int preloadBackward = 1;

class PagePreloader {
  PagePreloader({required this.client, required this.source});

  final HostHttpClient client;
  final SourceId source;

  /// Raised when the chapter changes or the reader closes. Anything
  /// started under the old generation stops counting: the fetch itself
  /// cannot be recalled mid-flight, but nothing waits on it and nothing
  /// it produces is used.
  int _generation = 0;

  final Set<String> _requested = <String>{};

  /// Every URL this preloader has asked for, so a test can assert the
  /// count and the direction rather than infer them from timing.
  @visibleForTesting
  Iterable<String> get requested => _requested;

  /// Abandons the current chapter's preloading.
  ///
  /// Called on chapter change and on leaving the reader (FR-018). A
  /// chapter left behind must not compete for the lane with the one the
  /// reader is actually in.
  void cancel() {
    _generation++;
    _requested.clear();
  }

  /// Warms the window around [index].
  ///
  /// Idempotent: moving one page forward asks for one new page, not for
  /// the whole window again.
  Future<void> around({
    required BuildContext context,
    required List<PageReference> pages,
    required int index,
    required int decodeWidth,
  }) async {
    final int generation = _generation;
    for (int offset = -preloadBackward; offset <= preloadForward; offset++) {
      final int target = index + offset;
      if (target < 0 || target >= pages.length || offset == 0) {
        continue;
      }
      // Abandoned first, claimed second. The other order marks a page
      // as requested and *then* discovers the chapter was left, so a
      // cancelled preloader keeps a page it never asked for — and the
      // next window skips it.
      if (!context.mounted || generation != _generation) {
        return;
      }
      final PageReference page = pages[target];
      if (!_requested.add(page.imageUrl)) {
        continue;
      }
      await precacheImage(
        HostImage(
          client: client,
          source: source,
          url: page.imageUrl,
          headers: page.requestHeaders,
          // The same decode width the surface will ask for, so the
          // preload lands in the entry the surface reads rather than a
          // second one beside it.
          decodeWidth: decodeWidth > 0 ? decodeWidth : null,
        ),
        context,
        onError: (Object error, StackTrace? stack) {
          // A page that will not preload is not an error the reader
          // needs to hear about: it will be fetched again, and reported
          // then, when it is the page being looked at.
          _requested.remove(page.imageUrl);
        },
      );
    }
  }
}
