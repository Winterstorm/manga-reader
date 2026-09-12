/// Every page reaches the screen the same way a cover does (FR-019,
/// FR-021, SC-013).
///
/// This test exists because the analysis pass found that no task built
/// the page image path at all — and because the same path has now been
/// the defect three times in this project: an `Image.network` that would
/// have bypassed the rate limiter, a decode width left out of a cache
/// key so one broken decode was served forever, and a task list that
/// forgot the path existed.
library;

import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/data/cache/response_cache.dart';
import 'package:manga_reader/data/http/host_http_client.dart';
import 'package:manga_reader/data/http/rate_limiter.dart';
import 'package:manga_reader/data/persistence/database.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/page_reference.dart';
import 'package:manga_reader/ui/image/cover_image.dart';
import 'package:manga_reader/ui/reader/reader_image.dart';

const SourceId source = SourceId('io.example');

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

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    seen.add(options);
    return ResponseBody.fromBytes(onePixelPng, 200,
        headers: <String, List<String>>{
          Headers.contentTypeHeader: <String>['image/png'],
        });
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late AppDatabase db;
  late _RecordingAdapter adapter;
  late HostHttpClient client;

  setUp(() {
    RateLimiter.resetAll();
    db = AppDatabase(NativeDatabase.memory());
    adapter = _RecordingAdapter();
    client = HostHttpClient(
      dio: Dio()..httpClientAdapter = adapter,
      limiter: const RateLimiter(),
      cache: ResponseCache(db),
    );
  });
  tearDown(() => db.close());

  const PageReference page = PageReference(
    index: 0,
    imageUrl: 'https://pages.test/0001.png',
    requestHeaders: <String, String>{'Referer': 'https://pages.test/'},
  );

  testWidgets('a page is fetched on the page-image lane with its headers',
      (WidgetTester tester) async {
    // FR-021. A reader that opened its own client would route every page
    // around the rate limiting the constitution requires, and some hosts
    // serve nothing without a referer.
    await tester.runAsync(() async {
      await tester.pumpWidget(MaterialApp(
        home: Center(
          child: SizedBox(
            width: 200,
            height: 300,
            child: ReaderImage(client: client, source: source, page: page),
          ),
        ),
      ));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pump();

    expect(adapter.seen, isNotEmpty);
    expect(adapter.seen.single.uri.toString(), page.imageUrl);
    expect(adapter.seen.single.headers['Referer'], 'https://pages.test/');
    expect(adapter.seen.single.responseType, ResponseType.bytes);
  });

  testWidgets('a page is decoded at the size it is displayed at',
      (WidgetTester tester) async {
    // FR-019 and Principle IV. A chapter of two hundred pages decoded at
    // native resolution is how an image cache eats a memory budget with
    // nothing looking wrong.
    await tester.runAsync(() async {
      await tester.pumpWidget(MaterialApp(
        home: Center(
          child: SizedBox(
            width: 200,
            height: 300,
            child: ReaderImage(client: client, source: source, page: page),
          ),
        ),
      ));
      await Future<void>.delayed(const Duration(milliseconds: 150));
    });
    await tester.pump();

    final HostImage provider =
        tester.widget<Image>(find.byType(Image)).image as HostImage;
    expect(provider.decodeWidth, isNotNull);
    expect(provider.decodeWidth, greaterThan(0));
    expect(provider.decodeWidth, 200 * tester.view.devicePixelRatio);
  });

  testWidgets('a page laid out at zero width asks for the native size',
      (WidgetTester tester) async {
    // Through runAsync, like the sizing case above: building a page
    // starts a real fetch on a lane paced by a timer the fake clock
    // never advances.
    // The first frame on Android reports a zero viewport. A decode target
    // computed from it is meaningless, and caching it poisons that page
    // for the life of the process — which is exactly what happened to the
    // cover path.
    await tester.runAsync(() async {
      await tester.pumpWidget(MaterialApp(
        home: Center(
          child: SizedBox(
            width: 0,
            height: 0,
            child: ReaderImage(client: client, source: source, page: page),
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
    );
  });

  testWidgets('two sizes of one page are two cache keys',
      (WidgetTester tester) async {
    final HostImage small = HostImage(
      client: client,
      source: source,
      url: page.imageUrl,
      decodeWidth: 400,
    );
    final HostImage large = HostImage(
      client: client,
      source: source,
      url: page.imageUrl,
      decodeWidth: 1600,
    );
    expect(small, isNot(equals(large)));
  });
}
