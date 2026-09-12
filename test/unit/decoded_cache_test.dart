/// The decoded image cache has a ceiling this app declared (FR-020,
/// FR-020a).
///
/// Before this existed the app ran on Flutter's 100 MB default, which is
/// the situation Principle IV exists to prevent: a default inherited and
/// called a ceiling. The number is in megabytes rather than pages because
/// megabytes are what a phone runs out of — a double-width spread decodes
/// to several times an ordinary page, so a page count bounds nothing.
library;

import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/design/image/decoded_cache.dart';

/// One opaque pixel, scaled up at decode time so a test can fill a cache
/// without a hundred megabytes of fixtures on disk.
final Uint8List onePixel = Uint8List.fromList(<int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x02, 0x00, 0x00, 0x00, 0x90, 0x77, 0x53, 0xDE, 0x00, 0x00, 0x00,
  0x0C, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0xC8, 0x4A, 0xAB, 0x00,
  0x00, 0x02, 0x86, 0x01, 0x49, 0x26, 0x63, 0x52, 0xC8, 0x00, 0x00, 0x00,
  0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

void main() {
  // The binding owns the cache, so it has to exist before the cache can
  // be reached — and reaching it at the top of main() runs before any
  // test framework has set one up.
  TestWidgetsFlutterBinding.ensureInitialized();
  final ImageCache cache = PaintingBinding.instance.imageCache;

  setUp(() {
    cache.clear();
    cache.clearLiveImages();
  });

  test('the ceiling is 96 MB and the app is what set it', () {
    // Asserting the value AND that it is not the framework's own default
    // is the point: inheriting 100 MB and calling it a ceiling is exactly
    // what FR-020a forbids.
    configureDecodedImageCache();
    expect(decodedImageCeilingBytes, 96 * 1024 * 1024);
    expect(cache.maximumSizeBytes, decodedImageCeilingBytes);
    expect(cache.maximumSizeBytes, isNot(100 << 20),
        reason: 'that is the framework default, not a decision');
  });

  test('two hundred pages, one of them a spread, stay under the ceiling',
      () async {
    // The volume is what exhausts a ceiling, and the spread is what makes
    // a page count meaningless: it decodes to several times an ordinary
    // page and counts as one.
    configureDecodedImageCache();

    for (int i = 0; i < 200; i++) {
      final bool spread = i == 100;
      final int width = spread ? 2400 : 1200;
      await _decodeInto(cache, key: 'page-$i', width: width);
      expect(
        cache.currentSizeBytes,
        lessThanOrEqualTo(decodedImageCeilingBytes),
        reason: 'exceeded the ceiling at page $i',
      );
    }
  });

  test('filling past the ceiling evicts rather than growing', () async {
    configureDecodedImageCache();
    for (int i = 0; i < 400; i++) {
      await _decodeInto(cache, key: 'evict-$i', width: 1600);
    }
    expect(cache.currentSizeBytes, lessThanOrEqualTo(decodedImageCeilingBytes));
    expect(cache.liveImageCount, lessThan(400),
        reason: 'nothing was evicted, so the ceiling is decorative');
  });
}

/// Decodes one image of the given width into the cache under a unique key,
/// and waits for it — the cache only counts an image once it has resolved.
Future<void> _decodeInto(
  ImageCache cache, {
  required String key,
  required int width,
}) async {
  final Completer<void> done = Completer<void>();
  final ImageStreamCompleter? stream = cache.putIfAbsent(
    key,
    () => OneFrameImageStreamCompleter(_decode(width)),
  );
  late final ImageStreamListener listener;
  listener = ImageStreamListener((ImageInfo info, bool _) {
    if (!done.isCompleted) {
      done.complete();
    }
    stream?.removeListener(listener);
  });
  stream?.addListener(listener);
  await done.future;
}

Future<ImageInfo> _decode(int width) async {
  final ui.ImmutableBuffer buffer =
      await ui.ImmutableBuffer.fromUint8List(onePixel);
  final ui.Codec codec = await ui.instantiateImageCodecWithSize(
    buffer,
    getTargetSize: (int w, int h) =>
        ui.TargetImageSize(width: width, height: width),
  );
  return ImageInfo(image: (await codec.getNextFrame()).image);
}
