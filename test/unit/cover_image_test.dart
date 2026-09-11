/// Covers go through the host client, on the page-image lane, with the
/// source's own headers, decoded at display size — and nowhere else
/// (research R7).
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/data/http/host_http_client.dart';
import 'package:manga_reader/data/http/rate_limiter.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/ui/image/cover_image.dart';

import '../support/source_scan.dart';

const SourceId source = SourceId('io.example.covers');

/// A one-pixel PNG, which is all a decoder needs to be satisfied.
final Uint8List onePixelPng = Uint8List.fromList(<int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

class _RecordingAdapter implements HttpClientAdapter {
  final List<RequestOptions> seen = <RequestOptions>[];
  bool fail = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    seen.add(options);
    if (fail) {
      return ResponseBody.fromBytes(<int>[], 404);
    }
    return ResponseBody.fromBytes(onePixelPng, 200,
        headers: <String, List<String>>{
          Headers.contentTypeHeader: <String>['image/png'],
        });
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _RecordingAdapter adapter;
  late HostHttpClient client;

  setUp(() {
    RateLimiter.resetAll();
    adapter = _RecordingAdapter();
    client = HostHttpClient(
      dio: Dio()..httpClientAdapter = adapter,
      limiter: RateLimiter(),
    );
  });

  Widget host(Widget child) => MaterialApp(
        theme: AppTheme.build(brightness: Brightness.dark),
        home: Scaffold(body: child),
      );

  testWidgets('a cover is fetched through the host client, not around it',
      (WidgetTester tester) async {
    await tester.runAsync(() async {
      await tester.pumpWidget(host(CoverImage(
        client: client,
        source: source,
        url: 'https://covers.test/a.png',
        title: 'A Title',
        width: 116,
        height: 170,
        headers: const <String, String>{'Referer': 'https://covers.test/'},
      )));
      await Future<void>.delayed(const Duration(milliseconds: 150));
    });

    expect(adapter.seen, isNotEmpty,
        reason: 'nothing reached the host client, so something else fetched');
    expect(adapter.seen.single.uri.toString(), 'https://covers.test/a.png');
  });

  testWidgets("the source's own headers travel with the request",
      (WidgetTester tester) async {
    await tester.runAsync(() async {
      await tester.pumpWidget(host(CoverImage(
        client: client,
        source: source,
        url: 'https://covers.test/b.png',
        title: 'B',
        width: 116,
        height: 170,
        headers: const <String, String>{'Referer': 'https://covers.test/'},
      )));
      await Future<void>.delayed(const Duration(milliseconds: 150));
    });

    // FR-006: some sources will not serve an image without one, and no
    // stock image widget can carry it.
    expect(adapter.seen.single.headers['Referer'], 'https://covers.test/');
    expect(adapter.seen.single.headers['User-Agent'], isNotNull);
  });

  testWidgets('a tile with no address keeps its size and shows its name',
      (WidgetTester tester) async {
    await tester.pumpWidget(host(CoverImage(
      client: client,
      source: source,
      url: null,
      title: 'Silent Harbor',
      width: 116,
      height: 170,
    )));
    expect(tester.getSize(find.byType(CoverImage)), const Size(116, 170));
    expect(find.text('Silent Harbor'), findsOneWidget);
  });

  testWidgets('a cover that fails to load leaves a readable tile',
      (WidgetTester tester) async {
    adapter.fail = true;
    await tester.runAsync(() async {
      await tester.pumpWidget(host(CoverImage(
        client: client,
        source: source,
        url: 'https://covers.test/missing.png',
        title: 'Crimson Lantern',
        width: 116,
        height: 170,
      )));
      await Future<void>.delayed(const Duration(milliseconds: 150));
    });
    await tester.pump();

    expect(tester.getSize(find.byType(CoverImage)), const Size(116, 170));
    expect(find.text('Crimson Lantern'), findsOneWidget);
  });

  group('the image cache key', () {
    // Regression: found by running the app on an Android emulator, where
    // the hero cover never arrived and the same cover stayed blank
    // everywhere else it appeared.
    //
    // Android reports a zero-sized viewport for the first frame. The hero,
    // sized from the window, was built once at zero width, so the decode
    // target computed from it was zero. Two things then conspired: the
    // decoder was handed a zero target, and the key ignored the decode
    // width — so that first broken decode was what every later request for
    // that cover received, for the life of the process.
    HostImage keyed(int? decodeWidth) => HostImage(
          client: client,
          source: source,
          url: 'https://covers.test/a.png',
          decodeWidth: decodeWidth,
        );

    test('two sizes of one cover are two keys', () {
      // Without this, whichever size loads first is the one everybody
      // gets: a hero drawn from a shelf thumbnail, and no way back.
      expect(keyed(116), isNot(equals(keyed(900))));
      expect(keyed(116).hashCode, isNot(equals(keyed(900).hashCode)));
    });

    test('the same size is still one key, so the cache still works', () {
      expect(keyed(116), equals(keyed(116)));
      expect(keyed(116).hashCode, equals(keyed(116).hashCode));
    });
  });

  testWidgets('a cover laid out at zero width asks for the native size',
      (WidgetTester tester) async {
    // Through runAsync, like the sizing test above: building a cover
    // starts a real fetch on the page-image lane, and that lane is paced
    // by a timer the fake clock never advances.
    await tester.runAsync(() async {
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.build(brightness: Brightness.dark),
        home: Center(
          child: CoverImage(
            client: client,
            source: source,
            url: 'https://covers.test/a.png',
            title: 'Crimson Lantern',
            width: 0,
            height: 0,
          ),
        ),
      ));
      await Future<void>.delayed(const Duration(milliseconds: 150));
    });
    await tester.pump();

    expect(
      (tester.widget<Image>(find.byType(Image)).image as HostImage)
          .decodeWidth,
      isNull,
      reason: 'A zero target is not a size. Decoding at native size for one '
          'frame costs some memory; caching a zero-sized decode costs the '
          'image permanently.',
    );
  });

  test('no widget in lib/ui reaches for Image.network', () {
    // The rule R7 exists to protect. A grep is enough, and a grep is what
    // will still be here in six months.
    // Through the shared scanner, so the comments explaining this very
    // rule do not trip it — which they did, the first time this was
    // written from scratch.
    final List<String> offenders = scanCode(
      Directory('lib'),
      RegExp(r'\bImage\.network\b|\bNetworkImage\b'),
    );
    expect(offenders, isEmpty,
        reason: 'An image widget with its own HTTP client routes covers '
            'around the rate limiter the constitution requires.');
  });
}
