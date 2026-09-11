/// A transport that draws the demo's covers instead of fetching them.
///
/// Covers go through the host client and the rate limiter exactly as they
/// would in production — this replaces the socket, not the pipeline, so
/// what the demo exercises is the real image path including lane pacing
/// and decode-at-display-size.
///
/// Nothing else is answered. A request to a real host from the demo build
/// is a defect, and it fails loudly here rather than quietly leaving the
/// machine.
library;

import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/painting.dart' show HSVColor;

import 'demo_source.dart';

class DemoTransport implements HttpClientAdapter {
  DemoTransport();

  final Map<String, Uint8List> _drawn = <String, Uint8List>{};

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final Uri url = options.uri;
    if (url.host != demoCoverHost) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
        error: 'the demo build reached for $url, which it must never do',
      );
    }

    final String key = url.path;
    final Uint8List bytes = _drawn[key] ??= await _cover(key);
    return ResponseBody.fromBytes(
      bytes,
      200,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>['image/png'],
      },
    );
  }

  /// A cover is a two-stop gradient plus a band, seeded from the path, so
  /// every title is recognisably distinct on a shelf without shipping a
  /// single binary asset.
  Future<Uint8List> _cover(String key) async {
    const int width = 512;
    const int height = 768;
    final int seed = key.codeUnits.fold(0, (int a, int b) => (a * 31 + b) & 0xFFFFFF);
    final double hue = (seed % 360).toDouble();

    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final ui.Canvas canvas = ui.Canvas(recorder);
    final ui.Rect area =
        ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble());

    canvas.drawRect(
      area,
      ui.Paint()
        ..shader = ui.Gradient.linear(
          area.topLeft,
          area.bottomRight,
          <ui.Color>[
            HSVColor.fromAHSV(1, hue, 0.55, 0.42).toColor(),
            HSVColor.fromAHSV(1, (hue + 48) % 360, 0.62, 0.16).toColor(),
          ],
        ),
    );

    // A diagonal band, offset by the seed, so two adjacent covers never
    // read as the same picture in a different colour.
    canvas.save();
    canvas.translate(width / 2, height / 2);
    canvas.rotate((seed % 60 - 30) * 3.14159 / 180);
    canvas.drawRect(
      ui.Rect.fromCenter(
        center: ui.Offset(0, (seed % 300) - 150),
        width: width * 2,
        height: 74,
      ),
      ui.Paint()
        ..color = HSVColor.fromAHSV(0.22, (hue + 180) % 360, 0.4, 1)
            .toColor(),
    );
    canvas.restore();

    final ui.Image image =
        await recorder.endRecording().toImage(width, height);
    final ByteData? png =
        await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return png!.buffer.asUint8List();
  }

  @override
  void close({bool force = false}) {}
}
