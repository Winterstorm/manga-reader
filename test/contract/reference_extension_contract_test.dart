/// SC-002, which is the reason the extension engine exists.
///
/// The same contract suite that the in-memory `FakeSource` passes is run
/// here against
/// a package of JavaScript loaded into a sandbox, reached through the host
/// bridge, validated at the boundary. Not a variant of the suite — the same
/// file, unmodified. If a case here needed special handling, the contract
/// would have a hole in it and a third-party source would not really be
/// equal to the built-in one.
library;

import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:manga_reader/data/cache/response_cache.dart';
import 'package:manga_reader/data/http/host_http_client.dart';
import 'package:manga_reader/data/http/rate_limiter.dart';
import 'package:manga_reader/data/persistence/database.dart';
import 'package:manga_reader/data/persistence/source_preference_dao.dart';
import 'package:manga_reader/data/source/extension/extension_source_repository.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/repository/source_repository.dart';
import 'package:manga_reader/engine/hostapi/host_api.dart';
import 'package:manga_reader/engine/runtime/capability_log.dart';
import 'package:quickjs_ffi/quickjs_ffi.dart';

import '../fixtures/fixture_adapter.dart';
import 'source_repository_contract.dart';

const SourceId referenceId = SourceId('io.example.reference.en');
const String referencePackage = 'io.example.reference';

class _ReferenceSubject extends SourceContractSubject {
  late final AppDatabase _db = AppDatabase(NativeDatabase.memory());
  late final FixtureAdapter adapter = FixtureAdapter(<String, String>{
    '/chapters': 'reference_chapters.json',
    '/pages': 'reference_pages.json',
    'q=zzznothing': 'reference_search_empty.json',
    '/search': 'reference_search.json',
    'offset=3': 'reference_listing_p2.json',
    '/popular': 'reference_listing_p1.json',
    '/latest': 'reference_listing_p1.json',
    '/title/': 'reference_details.json',
  });
  QuickJsRuntime? _runtime;

  @override
  String get name => 'reference extension';

  @override
  Future<SourceRepository> create() async {
    RateLimiter.resetAll();

    final HostApi api = HostApi(
      source: referenceId,
      packageId: referencePackage,
      http: HostHttpClient(
        dio: Dio()..httpClientAdapter = adapter,
        limiter: RateLimiter(),
        cache: ResponseCache(_db),
      ),
      preferences: SourcePreferenceStore(_db),
      log: CapabilityLog(_db),
    );

    final QuickJsRuntime runtime = await QuickJsRuntime.start(
      onHostCall: (HostRequest request) async {
        final HostAnswer answer = await api.handle(request.op, request.args);
        return answer.accepted
            ? HostReply.ok(answer.json)
            : HostReply.refused(answer.json);
      },
    );
    _runtime = runtime;

    // Exactly what a loader will do: evaluate the package's entry point,
    // then treat whatever it registered as a source.
    final EvalResult loaded = await runtime.eval(
      File('test/fixtures/extensions/reference/main.js').readAsStringSync(),
      timeout: const Duration(seconds: 5),
    );
    if (!loaded.isOk) {
      throw StateError('the reference extension failed to load: '
          '${loaded.outcome} ${loaded.value}');
    }

    return ExtensionSourceRepository(
      id: referenceId,
      packageId: referencePackage,
      runtime: runtime,
      log: CapabilityLog(_db),
      transportFailureProbe: api.takeTransportFailure,
    );
  }

  @override
  TitleId get knownTitleId => const TitleId(referenceId, 'ref-000');

  @override
  ChapterId get knownChapterId =>
      const ChapterId(TitleId(referenceId, 'ref-000'), 'ch-1');

  @override
  String get queryWithResults => 'Silent';

  @override
  String get queryWithoutResults => 'zzznothing';

  @override
  Future<bool> simulate(SimulatedFault fault) async {
    adapter.pendingFault = switch (fault) {
      SimulatedFault.offline => WireFault.offline,
      SimulatedFault.unreachable => WireFault.serverError,
      SimulatedFault.throttled => WireFault.tooManyRequests,
      SimulatedFault.garbage => WireFault.malformedBody,
    };
    return true;
  }

  @override
  Future<void> dispose() async {
    await _runtime?.dispose();
    await _db.close();
  }
}

void main() {
  runSourceRepositoryContract(_ReferenceSubject.new);
}
