/// The built-in source faces the identical suite an extension will face
/// (SC-002).
///
/// Caveat worth stating where it will be read: the MangaDex fixtures are
/// authored from the published API documentation, not captured from the live
/// service, because that host is unreachable from the environment this was
/// written in. See `test/fixtures/recorded/README.md`. Passing here means
/// the source agrees with the documented shape, not that it agrees with
/// MangaDex.
library;

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:manga_reader/data/cache/response_cache.dart';
import 'package:manga_reader/data/http/host_http_client.dart';
import 'package:manga_reader/data/http/rate_limiter.dart';
import 'package:manga_reader/data/persistence/database.dart';
import 'package:manga_reader/data/source/builtin/mangadex/mangadex_source.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/repository/source_repository.dart';

import '../fixtures/fixture_adapter.dart';
import '../fixtures/recorded_responses.dart';
import 'source_repository_contract.dart';

class _MangaDexSubject extends SourceContractSubject {
  late final AppDatabase _db = AppDatabase(NativeDatabase.memory());
  late final FixtureAdapter adapter = FixtureAdapter(<String, String>{
    '/at-home/server/': 'mangadex_athome.json',
    '/feed': 'mangadex_feed.json',
    'title=zzzznotathing': 'mangadex_search_empty.json',
    'title=': 'mangadex_search.json',
    // The first fixture page holds 3 of 9, so the cursor the source
    // emits is offset=3, not offset=pageSize.
    'offset=3': 'mangadex_popular_p2.json',
    '/manga?': 'mangadex_popular.json',
    '/manga/': 'mangadex_details.json',
  });

  @override
  String get name => 'MangaDexSource';

  @override
  Future<SourceRepository> create() async {
    RateLimiter.resetAll();
    final Dio dio = Dio()..httpClientAdapter = adapter;
    return MangaDexSource(
      client: HostHttpClient(
        dio: dio,
        // No spacing between requests: the limiter has its own tests, and
        // making every contract case wait a second would buy nothing.
        limiter: RateLimiter(),
        cache: ResponseCache(_db),
      ),
    );
  }

  @override
  TitleId get knownTitleId =>
      TitleId(MangaDexSource.sourceId, _firstMangaId);

  @override
  ChapterId get knownChapterId => ChapterId(
        knownTitleId,
        '20000000-0000-4000-8000-000000000001',
      );

  static String get _firstMangaId {
    final Map<String, dynamic> doc =
        RecordedResponses.json('mangadex_popular.json');
    final List<dynamic> data = doc['data'] as List<dynamic>;
    return (data.first as Map<String, dynamic>)['id'] as String;
  }

  @override
  String get queryWithResults => 'Silent';

  @override
  String get queryWithoutResults => 'zzzznotathing';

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
  Future<void> dispose() => _db.close();
}

void main() {
  runSourceRepositoryContract(_MangaDexSubject.new);
}
