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
