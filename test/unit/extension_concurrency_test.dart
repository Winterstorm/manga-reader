/// Two calls into one extension at the same time must not become one
/// answer.
///
/// The browse screen asks a source for its popular and its latest
/// shelves at once, and one extension is one QuickJS runtime on one
/// isolate. If those two calls can interfere — share a slot, take each
/// other's promise, or serialise into the same request — the reader
/// sees the same shelf twice and nothing reports an error.
///
/// This exists because that is exactly what appeared on a device the
/// first time the extension ran against the real site: two shelves,
/// identical content, no failure anywhere.
library;

import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/data/cache/response_cache.dart';
import 'package:manga_reader/data/http/host_http_client.dart';
import 'package:manga_reader/data/http/rate_limiter.dart';
import 'package:manga_reader/data/persistence/database.dart';
import 'package:manga_reader/data/persistence/source_preference_dao.dart';
import 'package:manga_reader/data/source/extension/extension_source_repository.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/paged_result.dart';
import 'package:manga_reader/domain/model/source_result.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/engine/hostapi/host_api.dart';
import 'package:manga_reader/engine/runtime/capability_log.dart';
import 'package:quickjs_ffi/quickjs_ffi.dart';

import '../fixtures/fixture_adapter.dart';

const SourceId weebCentral = SourceId('com.weebcentral.en');

void main() {
  late AppDatabase db;
  late FixtureAdapter adapter;
  late QuickJsRuntime runtime;
  late ExtensionSourceRepository source;

  setUp(() async {
    RateLimiter.resetAll();
    db = AppDatabase(NativeDatabase.memory());
    adapter = FixtureAdapter(
      <String, String>{
        'Latest%20Updates': 'weebcentral_latest.html',
        'Latest+Updates': 'weebcentral_latest.html',
        '/search/data': 'weebcentral_popular.html',
      },
      contentType: 'text/html; charset=utf-8',
    );

    final HostApi api = HostApi(
      source: weebCentral,
      packageId: 'com.weebcentral',
      http: HostHttpClient(
        dio: Dio()..httpClientAdapter = adapter,
        limiter: const RateLimiter(),
        cache: ResponseCache(db),
      ),
      preferences: SourcePreferenceStore(db),
      log: CapabilityLog(db),
    );

    runtime = await QuickJsRuntime.start(
      onHostCall: (HostRequest request) async {
        final HostAnswer answer = await api.handle(request.op, request.args);
        return answer.accepted
            ? HostReply.ok(answer.json)
            : HostReply.refused(answer.json);
      },
    );
    final EvalResult loaded = await runtime.eval(
      File('assets/extensions/weebcentral/main.js').readAsStringSync(),
      timeout: const Duration(seconds: 5),
    );
    expect(loaded.isOk, isTrue, reason: loaded.value);

    source = ExtensionSourceRepository(
      id: weebCentral,
      packageId: 'com.weebcentral',
      runtime: runtime,
      log: CapabilityLog(db),
      transportFailureProbe: api.takeTransportFailure,
    );
  });

  tearDown(() async {
    await runtime.dispose();
    await db.close();
  });

  List<Title> itemsOf(SourceResult<PagedResult<Title>> result) {
    expect(result, isA<Ok<PagedResult<Title>>>());
    return (result as Ok<PagedResult<Title>>).value.items;
  }

  test('two shelves asked for at once are two different shelves', () async {
    // Concurrent on purpose: sequential calls pass even when the
    // runtime cannot handle overlap, which is why the bug reached a
    // device before a test.
    final List<SourceResult<PagedResult<Title>>> results = await Future.wait(
      <Future<SourceResult<PagedResult<Title>>>>[
        source.popular(),
        source.latest(),
      ],
    );

    final List<Title> popular = itemsOf(results[0]);
    final List<Title> latest = itemsOf(results[1]);
    expect(popular, isNotEmpty);
    expect(latest, isNotEmpty);
    expect(
      popular.first.id.value,
      isNot(equals(latest.first.id.value)),
      reason: 'Both shelves came back with the same content. The reader '
          'sees one shelf twice and nothing reports a problem.',
    );
  });

  test('each call asked for its own sort', () async {
    await Future.wait(<Future<void>>[source.popular(), source.latest()]);

    final String all = adapter.requested.join('\n');
    expect(all, contains('Popularity'));
    expect(
      RegExp('Latest[+%]').hasMatch(all),
      isTrue,
      reason: 'The latest shelf never asked for the latest sort: $all',
    );
  });

  test('five overlapping calls all get an answer', () async {
    // One runtime, five callers. Nothing here should be able to strand
    // a caller or hand it another caller's reply.
    final List<SourceResult<PagedResult<Title>>> results = await Future.wait(
      <Future<SourceResult<PagedResult<Title>>>>[
        source.popular(),
        source.latest(),
        source.popular(),
        source.latest(),
        source.popular(),
      ],
    );

    for (final SourceResult<PagedResult<Title>> result in results) {
      expect(result, isA<Ok<PagedResult<Title>>>());
      expect(itemsOf(result), isNotEmpty);
    }
  });
}
