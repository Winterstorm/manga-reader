/// Real type in golden images.
///
/// Without this, `flutter test` renders every string in Ahem — a font of
/// solid blocks — and a golden of a blocked-out screen tells you the layout
/// changed but nothing about whether the design did. Loading the real faces
/// is what makes a golden a picture of the product.
///
/// Goldens are generated and verified on one platform, Linux, because text
/// rasterises differently across operating systems and a golden made on
/// macOS fails on Linux for reasons that have nothing to do with the design
/// (research R10). That guarantee is currently unverified: this repository
/// has no remote and therefore no CI to be that platform.
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Call from `setUpAll` in any test that produces a golden.
Future<void> loadAppFonts() async {
  TestWidgetsFlutterBinding.ensureInitialized();

  final Directory fontsDir = Directory('assets/fonts');
  if (!fontsDir.existsSync()) {
    // The design system has not chosen its faces yet. Goldens taken now
    // record the fallback, which is honest as long as nobody reads them as
    // the final typography.
    return;
  }

  final Map<String, List<File>> families = <String, List<File>>{};
  for (final FileSystemEntity entity in fontsDir.listSync(recursive: true)) {
    if (entity is! File || !entity.path.endsWith('.ttf')) {
      continue;
    }
    final String family = entity.uri.pathSegments.last.split('-').first;
    (families[family] ??= <File>[]).add(entity);
  }

  for (final MapEntry<String, List<File>> entry in families.entries) {
    final FontLoader loader = FontLoader(entry.key);
    for (final File file in entry.value) {
      loader.addFont(
        Future<ByteData>.value(
          ByteData.sublistView(file.readAsBytesSync()),
        ),
      );
    }
    await loader.load();
  }
}
