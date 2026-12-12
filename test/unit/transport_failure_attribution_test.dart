/// A network failure belongs to the call that suffered it.
///
/// The host remembers the last transport failure so that a rejected
/// request reaches the user as "you are offline" rather than "this source
/// sent something we couldn't read". That memory is one field per
/// extension, and calls into one extension overlap: the reader asks for a
/// chapter's pages while the detail screen behind it is still refreshing.
///
/// If a second call starts while the first one's failure is on its way
/// back, and starting a call clears the field, the first call finds
/// nothing and reports an unreadable response. The user is told the
/// source is broken when the network is.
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
import 'package:manga_reader/domain/model/source_failure.dart';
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

  /// Runs once, right after the host has refused a request and before the
  /// refusal reaches the extension: the moment a second caller can arrive.
  void Function()? onFirstRefusal;

  setUp(() async {
    RateLimiter.resetAll();
    onFirstRefusal = null;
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
        if (!answer.accepted) {
          final void Function()? hook = onFirstRefusal;
          onFirstRefusal = null;
          hook?.call();
        }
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

  test('a failed request alone is reported as the network', () async {
    adapter.pendingFault = WireFault.offline;

    final SourceResult<PagedResult<Title>> result = await source.latest();

    expect(result, isA<Failed<PagedResult<Title>>>());
    expect((result as Failed<PagedResult<Title>>).failure,
        isA<NoConnectivity>());
  });

  test('a call that starts meanwhile does not take the failure away',
      () async {
    adapter.pendingFault = WireFault.offline;
    Future<SourceResult<PagedResult<Title>>>? second;
    onFirstRefusal = () => second = source.popular();

    final SourceResult<PagedResult<Title>> first = await source.latest();

    expect(second, isNotNull, reason: 'the second call never started');
    expect(first, isA<Failed<PagedResult<Title>>>());
    expect(
      (first as Failed<PagedResult<Title>>).failure,
      isA<NoConnectivity>(),
      reason: 'The network failed and the user was told the source sent '
          'something unreadable.',
    );
    expect(await second, isA<Ok<PagedResult<Title>>>(),
        reason: 'the second call has nothing wrong with it');
  });

  test('a call that fails for its own reasons is not blamed on the network',
      () async {
    // The other direction: a failure left behind must not be picked up by
    // a later call whose own trouble was the response, not the transport.
    adapter.pendingFault = WireFault.offline;
    Future<SourceResult<PagedResult<Title>>>? second;
    onFirstRefusal = () {
      adapter.pendingFault = WireFault.malformedBody;
      second = source.popular();
    };

    await source.latest();
    final SourceResult<PagedResult<Title>> result = await second!;

    if (result case Failed<PagedResult<Title>>(:final SourceFailure failure)) {
      expect(failure, isNot(isA<NoConnectivity>()),
          reason: 'the second call reached the site and got a page back');
    }
  });
}
