/// Three pages forward, one back, and nothing after the reader leaves
/// (FR-017, FR-018).
///
/// Explicit rather than left to a scroll view's cache extent, for two
/// reasons that are requirements rather than preferences: the number is
/// named, so a test has to be able to read it, and cancelling is
/// required, which an emergent cache offers no handle for.
library;

import 'dart:typed_data';

import 'package:clock/clock.dart';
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
import 'package:manga_reader/ui/reader/preloader.dart';

const SourceId source = SourceId('io.example.preload');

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

List<PageReference> chapterOf(int count) => <PageReference>[
      for (int i = 0; i < count; i++)
        PageReference(
          index: i,
          imageUrl: 'https://pages.test/p$i.png',
          requestHeaders: const <String, String>{
            'Referer': 'https://pages.test/',
          },
        ),
    ];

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
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
  });
  tearDown(() => db.close());

  /// Real work, on a clock that moves.
  ///
  /// Two things have to be true at once here. Fetching and decoding an
  /// image is real asynchronous work, so it needs `runAsync`. And the
  /// rate limiter spaces a lane by comparing `clock.now()` against the
  /// last start — but inside a widget test the ambient clock is the
  /// binding's, which advances only when the test pumps. Real timers
  /// against a frozen clock is a deadlock: the lane reschedules itself
  /// forever and the second page of the window never leaves. Giving the
  /// limiter the real clock is what production has.
  Future<void> reallyAsync(WidgetTester tester, Future<void> Function() body) =>
      tester.runAsync(() => withClock(const Clock(), body));

  /// A context to precache against, which is all the preloader needs
  /// from the widget layer.
  Future<BuildContext> aContext(WidgetTester tester) async {
    late BuildContext captured;
    await tester.pumpWidget(MaterialApp(
      home: Builder(builder: (BuildContext context) {
        captured = context;
        return const SizedBox.expand();
      }),
    ));
    return captured;
  }

  testWidgets('exactly three forward and one back',
      (WidgetTester tester) async {
    late PagePreloader preloader;
    await reallyAsync(tester, () async {
      final BuildContext context = await aContext(tester);
      preloader = PagePreloader(client: client, source: source);
      await preloader.around(
        context: context,
        pages: chapterOf(10),
        index: 5,
        decodeWidth: 800,
      );
    });

    expect(
      preloader.requested.toSet(),
      <String>{
        'https://pages.test/p4.png',
        'https://pages.test/p6.png',
        'https://pages.test/p7.png',
        'https://pages.test/p8.png',
      },
      reason: 'one back and three forward, and never the page being read',
    );
    expect(preloadForward, 3);
    expect(preloadBackward, 1);
  });

  testWidgets('a preload goes through the host client with the page headers',
      (WidgetTester tester) async {
    // Not a second image path. A preloader that opened its own client
    // would route the majority of a chapter's requests around the rate
    // limiting the constitution requires.
    await reallyAsync(tester, () async {
      final BuildContext context = await aContext(tester);
      await PagePreloader(client: client, source: source).around(
        context: context,
        pages: chapterOf(10),
        index: 5,
        decodeWidth: 800,
      );
    });

    expect(adapter.seen, hasLength(4));
    for (final RequestOptions request in adapter.seen) {
      expect(request.headers['Referer'], 'https://pages.test/');
      expect(request.responseType, ResponseType.bytes);
    }
  });

  testWidgets('the window stops at the ends of the chapter',
      (WidgetTester tester) async {
    late PagePreloader preloader;
    await reallyAsync(tester, () async {
      final BuildContext context = await aContext(tester);
      preloader = PagePreloader(client: client, source: source);
      await preloader.around(
        context: context,
        pages: chapterOf(3),
        index: 0,
        decodeWidth: 800,
      );
    });

    expect(
      preloader.requested.toSet(),
      <String>{'https://pages.test/p1.png', 'https://pages.test/p2.png'},
    );
  });

  testWidgets('moving forward asks only for what is new',
      (WidgetTester tester) async {
    late PagePreloader preloader;
    await reallyAsync(tester, () async {
      final BuildContext context = await aContext(tester);
      preloader = PagePreloader(client: client, source: source);
      final List<PageReference> pages = chapterOf(20);
      await preloader.around(
          context: context, pages: pages, index: 5, decodeWidth: 800);
      adapter.seen.clear();
      await preloader.around(
          context: context, pages: pages, index: 6, decodeWidth: 800);
    });

    // Two, not five. Pages 6, 7 and 8 are already asked for; page 9 is
    // newly in the window, and page 5 — the page that was being read,
    // which a window never preloads — is now the page behind.
    expect(adapter.seen.map((RequestOptions r) => r.uri.toString()),
        <String>['https://pages.test/p5.png', 'https://pages.test/p9.png']);
  });

  testWidgets('a chapter change abandons the window',
      (WidgetTester tester) async {
    late PagePreloader preloader;
    await reallyAsync(tester, () async {
      final BuildContext context = await aContext(tester);
      preloader = PagePreloader(client: client, source: source);
      final Future<void> window = preloader.around(
        context: context,
        pages: chapterOf(10),
        index: 5,
        decodeWidth: 800,
      );
      // The reader leaves before the window finishes, which is the
      // normal case on a slow connection and the whole reason the
      // generation exists.
      preloader.cancel();
      await window;
    });

    expect(preloader.requested, isEmpty);
    expect(adapter.seen.length, lessThan(4),
        reason: 'a chapter left behind must stop competing for the lane');
  });
}
