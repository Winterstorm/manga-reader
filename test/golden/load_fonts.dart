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
    // No faces bundled. Goldens taken now record Ahem, which is honest
    // only so long as somebody says so — see test/golden/README.md.
    return;
  }

  final Map<String, List<File>> families = <String, List<File>>{};
  for (final FileSystemEntity entity in fontsDir.listSync(recursive: true)) {
    if (entity is! File || !entity.path.endsWith('.ttf')) {
      continue;
    }
    // The stem, not the whole name. Splitting `Inter.ttf` on a hyphen
    // yields `Inter.ttf`, which registers a family nothing asks for —
    // and the goldens then render every string in Ahem while the test
    // reports success. That happened, and it is the reason the
    // extension is stripped first.
    final String name = entity.uri.pathSegments.last;
    final String family =
        name.substring(0, name.length - '.ttf'.length).split('-').first;
    (families[family] ??= <File>[]).add(entity);
  }

  // The icon font too, from the SDK's own cache. Without it every icon
  // in a golden is an empty box — which is easy to mistake for a
  // missing widget, and impossible to review a control by.
  final File? icons = _materialIcons();
  if (icons != null) {
    await (FontLoader('MaterialIcons')
          ..addFont(Future<ByteData>.value(
            ByteData.sublistView(icons.readAsBytesSync()),
          )))
        .load();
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

/// The Material icon font, found in the SDK cache rather than bundled.
///
/// Derived from where `flutter` itself is, because hard-coding an
/// install path makes the goldens work on one machine. Null when it
/// cannot be found, which loses the icons and nothing else.
File? _materialIcons() {
  final String? root = Platform.environment['FLUTTER_ROOT'];
  final List<String> candidates = <String>[
    if (root != null) '$root/bin/cache/artifacts/material_fonts',
    '/opt/homebrew/share/flutter/bin/cache/artifacts/material_fonts',
    '/usr/local/share/flutter/bin/cache/artifacts/material_fonts',
  ];
  for (final String dir in candidates) {
    final File file = File('$dir/MaterialIcons-Regular.otf');
    if (file.existsSync()) {
      return file;
    }
  }
  return null;
}
