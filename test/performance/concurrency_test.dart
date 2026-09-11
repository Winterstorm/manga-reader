/// SC-013: under load, no source ever receives more concurrent requests or
/// a higher rate than its policy permits — including while the reader is
/// preloading pages.
///
/// This is the test that stands between the project and a banned IP, so it
/// counts what actually reached the transport rather than trusting the
/// limiter's own accounting.
library;

import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/data/http/host_http_client.dart';
import 'package:manga_reader/data/http/rate_limiter.dart';
import 'package:manga_reader/domain/model/identifiers.dart';

const SourceId sourceA = SourceId('io.example.a');
const SourceId sourceB = SourceId('io.example.b');

/// Counts what is in flight at the moment each request starts, per source
/// and per lane, and holds each one open long enough for overlap to be
/// visible.
class _CountingAdapter implements HttpClientAdapter {
  final Map<String, int> active = <String, int>{};
  final Map<String, int> peak = <String, int>{};
  final Map<String, List<DateTime>> starts = <String, List<DateTime>>{};

  String _lane(Uri uri) =>
      '${uri.host}${uri.path.endsWith('.png') ? ':image' : ':metadata'}';

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final String lane = _lane(options.uri);
    active[lane] = (active[lane] ?? 0) + 1;
    peak[lane] = (peak[lane] ?? 0) > active[lane]! ? peak[lane]! : active[lane]!;
    (starts[lane] ??= <DateTime>[]).add(DateTime.now());
    await Future<void>.delayed(const Duration(milliseconds: 40));
    active[lane] = active[lane]! - 1;
    return ResponseBody.fromString('{}', 200, headers: <String, List<String>>{
      Headers.contentTypeHeader: <String>['application/json'],
    });
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('concurrency ceilings hold under load, per source and per lane',
      () async {
    RateLimiter.resetAll();
    final _CountingAdapter adapter = _CountingAdapter();
    final HostHttpClient client = HostHttpClient(
      dio: Dio()..httpClientAdapter = adapter,
      limiter: RateLimiter(),
    );

    // Two sources hammered at once, each with metadata and page images in
    // flight, which is what a reader preloading while a search runs looks
    // like.
    final List<Future<HttpOutcome>> work = <Future<HttpOutcome>>[
      for (int i = 0; i < 8; i++)
        client.get(sourceA, Uri.parse('https://a.test/meta/$i')),
      for (int i = 0; i < 12; i++)
        client.get(sourceA, Uri.parse('https://a.test/page/$i.png'),
            kind: RequestKind.pageImage),
      for (int i = 0; i < 8; i++)
        client.get(sourceB, Uri.parse('https://b.test/meta/$i')),
    ];
    await Future.wait(work);

    expect(adapter.peak['a.test:metadata'] ?? 0, lessThanOrEqualTo(2),
        reason: 'the metadata lane exceeded 2 in flight');
    expect(adapter.peak['a.test:image'] ?? 0, lessThanOrEqualTo(6),
        reason: 'the page image lane exceeded 6 in flight');
    expect(adapter.peak['b.test:metadata'] ?? 0, lessThanOrEqualTo(2));
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('the metadata rate ceiling holds in real time', () async {
    // The lane tests run on virtual time, which proves the logic. This one
    // runs on the clock, which proves the wiring — a limiter that is
    // correct but not actually consulted would pass the first and fail
    // this.
    RateLimiter.resetAll();
    final _CountingAdapter adapter = _CountingAdapter();
    final HostHttpClient client = HostHttpClient(
      dio: Dio()..httpClientAdapter = adapter,
      limiter: RateLimiter(),
    );

    final DateTime began = DateTime.now();
    await Future.wait(<Future<HttpOutcome>>[
      for (int i = 0; i < 4; i++)
        client.get(sourceA, Uri.parse('https://a.test/meta/$i')),
    ]);
    final Duration elapsed = DateTime.now().difference(began);

    // Four requests at one per second cannot finish in under three.
    expect(elapsed.inMilliseconds, greaterThanOrEqualTo(2900),
        reason: 'the rate ceiling was not applied to real requests');

    final List<DateTime> starts = adapter.starts['a.test:metadata']!;
    for (int i = 1; i < starts.length; i++) {
      expect(starts[i].difference(starts[i - 1]).inMilliseconds,
          greaterThanOrEqualTo(950),
          reason: 'request $i started too soon after ${i - 1}');
    }
  }, timeout: const Timeout(Duration(minutes: 2)));
}
