/// Cover images, fetched the only way this app is allowed to fetch.
///
/// This file exists because of research R7, the most consequential finding
/// of feature 002's planning. A stock `Image.network` opens its own HTTP
/// client. Every cover on screen would therefore bypass the rate limiter
/// feature 001 built and tested, and the app would be a careful citizen in
/// its metadata calls while hammering the same host with images.
///
/// Going through the host client also gets three things no stock widget
/// could carry: the page-image lane rather than the metadata one, the
/// `Retry-After` handling, and the per-source request headers that FR-006
/// requires — some sources will not serve an image without a referer.
library;

import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:manga_reader/data/http/host_http_client.dart';
import 'package:manga_reader/data/http/rate_limiter.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/domain/model/identifiers.dart';

/// An [ImageProvider] whose bytes come from the host client.
@immutable
class HostImage extends ImageProvider<HostImage> {
  const HostImage({
    required this.client,
    required this.source,
    required this.url,
    this.headers = const <String, String>{},
    this.decodeWidth,
  });

  final HostHttpClient client;
  final SourceId source;
  final String url;
  final Map<String, String> headers;

  /// Decode at the size it will be displayed, never at native resolution.
  /// A shelf of covers decoded full-size is how an image cache eats a
  /// memory budget without anything looking wrong.
  final int? decodeWidth;

  @override
  Future<HostImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture<HostImage>(this);

  @override
  ImageStreamCompleter loadImage(HostImage key, ImageDecoderCallback decode) =>
      MultiFrameImageStreamCompleter(
        codec: _load(decode),
        scale: 1,
        debugLabel: url,
      );

  Future<ui.Codec> _load(ImageDecoderCallback decode) async {
    final Uri? parsed = Uri.tryParse(url);
    if (parsed == null) {
      throw StateError('unusable image address');
    }
    final HttpBytesOutcome outcome = await client.getBytes(
      source,
      parsed,
      kind: RequestKind.pageImage,
      headers: headers,
    );
    return switch (outcome) {
      HttpBytes(:final Uint8List bytes) => decode(
          await ui.ImmutableBuffer.fromUint8List(bytes),
          getTargetSize: decodeWidth == null
              ? null
              : (int w, int h) => ui.TargetImageSize(
                    width: decodeWidth,
                    height: (h * decodeWidth! / w).round(),
                  ),
        ),
      // The failure is deliberately opaque here. What a reader sees is the
      // tile's fallback, and what the app reports is the typed failure the
      // caller already holds — an exception from an image provider would
      // arrive with no source attached and nothing to say.
      HttpBytesFailed() => throw StateError('cover unavailable'),
    };
  }

  @override
  bool operator ==(Object other) =>
      other is HostImage && other.url == url && other.source == source;

  @override
  int get hashCode => Object.hash(url, source);
}

/// A cover, which keeps its size whether or not its image ever arrives.
///
/// That is the whole contract of this widget: the tile reserves its space
/// before anything loads, so content arriving moves nothing (FR-013), and a
/// cover that never loads leaves a readable tile rather than a hole
/// (spec Edge Cases).
class CoverImage extends StatelessWidget {
  const CoverImage({
    required this.client,
    required this.source,
    required this.url,
    required this.title,
    required this.width,
    required this.height,
    this.headers = const <String, String>{},
    this.imageOverride,
    super.key,
  });

  final HostHttpClient client;
  final SourceId source;
  final String? url;
  final String title;
  final double width;
  final double height;
  final Map<String, String> headers;

  /// A seam for tests, and only for tests.
  ///
  /// A widget test that renders a shelf of covers would otherwise drive the
  /// real fetch path through the rate limiter, whose lanes are paced by
  /// timers the test clock controls — and a test that does not pump far
  /// enough waits forever for an image it never wanted. Passing a
  /// synchronous provider makes a shelf of tiles testable without giving
  /// up the rule that production has exactly one way to fetch.
  final ImageProvider<Object>? imageOverride;

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    final BorderRadius radius = BorderRadius.circular(t.radius.soft);
    final String? address = url;

    return SizedBox(
      width: width,
      height: height,
      child: ClipRRect(
        borderRadius: radius,
        child: address == null
            ? _Fallback(title: title)
            : Image(
                image: imageOverride ??
                    HostImage(
                      client: client,
                      source: source,
                      url: address,
                      headers: headers,
                      decodeWidth:
                          (width * MediaQuery.devicePixelRatioOf(context))
                              .round(),
                    ),
                width: width,
                height: height,
                fit: BoxFit.cover,
                // No cross-fade here: the tile already occupies its space,
                // and arrival motion belongs to the motion system so that
                // reduced motion can reach it (FR-012, FR-015).
                errorBuilder: (BuildContext context, Object error,
                        StackTrace? stack) =>
                    _Fallback(title: title),
                frameBuilder: (BuildContext context, Widget child, int? frame,
                        bool wasSync) =>
                    frame == null ? _Fallback(title: title) : child,
              ),
      ),
    );
  }
}

/// What a tile shows with no image: its own name, legibly, at the same
/// size. Never a broken-image glyph, and never a collapsed box.
class _Fallback extends StatelessWidget {
  const _Fallback({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    return Container(
      color: t.colour.surfaceSunken,
      padding: EdgeInsets.all(t.spacing.snug),
      alignment: Alignment.bottomLeft,
      child: Text(
        title,
        style: t.type.titleSmall.copyWith(color: t.colour.onSurfaceMuted),
        maxLines: 4,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
