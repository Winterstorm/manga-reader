/// The first extension written against a real website, run through the
/// same contract suite as everything else.
///
/// This is the test that says the extension ecosystem works. Until it
/// existed, the engine, the sandbox, the host API and the package
/// loader had exactly one consumer between them: a synthetic fixture
/// written to prove the boundary could be crossed. A synthetic source
/// cannot surprise you. A real site's markup can, and does.
///
/// It is still a fixture test, on purpose (FR-029). The recorded pages
/// are **captures**, taken from the live site on 2026-09-11 — not
/// authored from documentation, which is what the removed MangaDex
/// fixtures were and why they passed while nothing worked. What this
/// suite cannot do is notice the day the site changes; that is what the
/// integration test against the live site is for, and why it is
/// separate.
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
import 'package:manga_reader/domain/model/chapter.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/paged_result.dart';
import 'package:manga_reader/domain/model/source_result.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/domain/repository/source_repository.dart';
import 'package:manga_reader/engine/hostapi/host_api.dart';
import 'package:manga_reader/engine/runtime/capability_log.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quickjs_ffi/quickjs_ffi.dart';

import '../fixtures/fixture_adapter.dart';
import 'source_repository_contract.dart';

const SourceId weebCentral = SourceId('com.weebcentral.en');
const String weebCentralPackage = 'com.weebcentral';

/// The series and chapter the fixtures were captured from.
const String capturedSeries = '01M1KK4ZSC80N4HS8CMGA0Q04C';
const String capturedChapter = '01M1KK5NRE87TECBSCKRFVVH31';

class _WeebCentralSubject extends SourceContractSubject {
  late final AppDatabase _db = AppDatabase(NativeDatabase.memory());

  /// Ordered: the first substring that matches wins, so the narrower
  /// routes come before the ones that would also match them.
  late final FixtureAdapter adapter = FixtureAdapter(
    <String, String>{
      '/images': 'weebcentral_pages.html',
      'full-chapter-list': 'weebcentral_chapters.html',
      '/series/': 'weebcentral_series.html',
      'zzznothing': 'weebcentral_search_empty.html',
      'text=frieren': 'weebcentral_search.html',
      'offset=32': 'weebcentral_popular_p2.html',
      'Latest+Updates': 'weebcentral_latest.html',
      '/search/data': 'weebcentral_popular.html',
    },
    contentType: 'text/html; charset=utf-8',
  );

  QuickJsRuntime? _runtime;

  @override
  String get name => 'WeebCentral extension';

  @override
  Future<SourceRepository> create() async {
    RateLimiter.resetAll();

    final HostApi api = HostApi(
      source: weebCentral,
      packageId: weebCentralPackage,
      http: HostHttpClient(
        dio: Dio()..httpClientAdapter = adapter,
        limiter: const RateLimiter(),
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

    final EvalResult loaded = await runtime.eval(
      File('assets/extensions/weebcentral/main.js').readAsStringSync(),
      timeout: const Duration(seconds: 5),
    );
    if (!loaded.isOk) {
      throw StateError(
        'the WeebCentral extension failed to load: '
        '${loaded.outcome} ${loaded.value}',
      );
    }

    return ExtensionSourceRepository(
      id: weebCentral,
      packageId: weebCentralPackage,
      runtime: runtime,
      log: CapabilityLog(_db),
      transportFailureProbe: api.takeTransportFailure,
    );
  }

  @override
  TitleId get knownTitleId => const TitleId(weebCentral, capturedSeries);

  @override
  ChapterId get knownChapterId => const ChapterId(
        TitleId(weebCentral, capturedSeries),
        capturedChapter,
      );

  @override
  String get queryWithResults => 'frieren';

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
  runSourceRepositoryContract(_WeebCentralSubject.new);

  group('what this source reads out of the page', () {
    late _WeebCentralSubject subject;
    late SourceRepository source;

    setUp(() async {
      subject = _WeebCentralSubject();
      source = await subject.create();
    });
    tearDown(() => subject.dispose());

    test('a publication status crosses the boundary', () async {
      // It did not, for a while, and nothing noticed: the extension
      // reported it, the validator dropped the field on the floor, and
      // every title from every extension arrived as unknown. A contract
      // suite cannot catch that, because nothing asserts a value no
      // subject sets.
      final SourceResult<Title> result =
          await source.details(subject.knownTitleId);
      final Title title = (result as Ok<Title>).value;
      expect(title.status, isNot(PublicationStatus.unknown),
          reason: 'The page says Ongoing and the app said it did not know.');
    });

    test('authors and tags come through', () async {
      final Title title =
          (await source.details(subject.knownTitleId) as Ok<Title>).value;
      expect(title.authors, isNotEmpty);
      expect(title.tags, isNotEmpty);
      expect(title.description, isNotNull);
    });

    test('a chapter numbered and not named is not named after its number',
        () async {
      // "Chapter 1193" is a number. Reporting it as the name too made
      // every row read "Chapter 1193  Chapter 1193" on a device.
      final List<Chapter> chapters =
          (await source.chapters(subject.knownTitleId)
              as Ok<List<Chapter>>).value;
      expect(chapters, isNotEmpty);
      final Iterable<Chapter> numbered =
          chapters.where((Chapter c) => c.number != null);
      expect(numbered, isNotEmpty);
      for (final Chapter chapter in numbered) {
        if (chapter.name != null) {
          expect(
            chapter.name!.replaceAll(RegExp(r'[\d.\s]'), '').toLowerCase(),
            isNot('chapter'),
            reason: 'chapter ${chapter.number} is named after itself',
          );
        }
      }
    });

    test('covers are addressed, not scraped', () async {
      // Derived from the identifier, so a markup change that breaks
      // everything else still leaves the covers working.
      final PagedResult<Title> page =
          (await source.popular() as Ok<PagedResult<Title>>).value;
      expect(page.items, isNotEmpty);
      for (final Title title in page.items) {
        expect(title.coverRef, isNotNull);
        expect(title.coverRef, contains(title.id.value));
      }
    });
  });
}
