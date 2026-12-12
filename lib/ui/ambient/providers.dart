/// Which content the interface is currently taking its light from.
///
/// Two halves, deliberately separate. What is highlighted is cheap and
/// synchronous; deriving a palette from its cover is neither, and it can
/// be refused. Keeping them apart means a pointer sweeping across a shelf
/// changes one small piece of state, and only the tile it rests on pays
/// for a derivation.
library;

import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart' hide Title;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:manga_reader/design/ambient/ambient_palette.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/design/theme/treatments.dart';
import 'package:manga_reader/design/tokens/colour_tokens.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/ui/browse/providers.dart';
import 'package:manga_reader/ui/image/cover_image.dart';

/// The title the interface is lit by: whatever the reader is pointing at
/// or has focused, falling back to whatever the surface featured.
class AmbientSource extends Notifier<Title?> {
  @override
  Title? build() => null;

  /// Un-highlighting only clears the source if this title is the one
  /// currently lit — otherwise a pointer leaving one tile as it enters
  /// the next would blank the room in between.
  void highlight(Title title, {required bool highlighted}) {
    if (highlighted) {
      state = title;
    } else if (state?.id == title.id) {
      state = null;
    }
  }

  /// What lights the room when nothing is highlighted. Never overrides a
  /// live highlight: the reader's pointer outranks the page's default.
  void feature(Title? title) {
    if (state == null) {
      state = title;
    }
  }
}

final NotifierProvider<AmbientSource, Title?> ambientSourceProvider =
    NotifierProvider<AmbientSource, Title?>(AmbientSource.new);

/// How wide the image is decoded for derivation.
///
/// Deriving an average colour from a full-resolution cover is the most
/// expensive way to get the cheapest answer (research R3). Sixty-four
/// pixels is more than a quantiser needs.
const int ambientDerivationWidth = 64;

/// The gated palette for the current source, or a refusal.
///
/// A refusal is the common case and is not an error: a cover that cannot
/// produce a legible tint gets a neutral interface, whole. The decision
/// carries its failures so a systematic derivation problem can be told
/// apart from three awkward covers.
// The family type is inferred: spelling it out does not name a type that
// exists in this version of Riverpod.
final ambientPaletteProvider =
    FutureProvider.family<AmbientDecision, Brightness>(
        (Ref ref, Brightness brightness) async {
  final ColourTokens neutral = AppTheme.neutralColours(brightness);
  final Title? title = ref.watch(ambientSourceProvider);
  final String? cover = title?.coverRef;
  if (title == null || cover == null) {
    return AmbientDecision(
      palette: neutral,
      accepted: false,
      failures: const <String>['nothing featured'],
    );
  }

  final ui.Image? image = await resolveDecodedImage(
    HostImage(
      client: ref.watch(appComponentsProvider).httpClient,
      source: title.id.source,
      url: cover,
      decodeWidth: ambientDerivationWidth,
    ),
  );
  final AmbientDecision decision = await deriveAmbient(
    image: image,
    neutral: neutral,
    brightness: brightness,
    aurora: AuroraGeometry(
      peakOpacity: AppTheme.composition.auroraPeakOpacity,
      translucency: Treatments.ambient.translucency,
    ),
  );
  image?.dispose();
  return decision;
});

/// Resolves an [ImageProvider] to its decoded frame.
///
/// Returns null rather than throwing: a cover that never arrives should
/// produce a neutral interface, which is exactly what a refused palette
/// produces, so the two paths meet without a special case.
Future<ui.Image?> resolveDecodedImage(ImageProvider<Object> provider) {
  final Completer<ui.Image?> completer = Completer<ui.Image?>();
  final ImageStream stream = provider.resolve(ImageConfiguration.empty);
  late final ImageStreamListener listener;
  void finish(ui.Image? image) {
    if (!completer.isCompleted) {
      completer.complete(image);
    }
    stream.removeListener(listener);
  }

  listener = ImageStreamListener(
    (ImageInfo info, bool synchronous) => finish(info.image),
    onError: (Object error, StackTrace? stack) => finish(null),
  );
  stream.addListener(listener);
  return completer.future;
}
