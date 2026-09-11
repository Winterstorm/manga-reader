/// Paging cases the generic contract cannot express, because they are about
/// what survives a partial failure rather than about a single call.
library;

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/data/cache/response_cache.dart';
import 'package:manga_reader/data/http/host_http_client.dart';
import 'package:manga_reader/data/http/rate_limiter.dart';
import 'package:manga_reader/data/persistence/database.dart';
import 'package:manga_reader/data/source/builtin/mangadex/mangadex_source.dart';
import 'package:manga_reader/domain/model/paged_result.dart';
import 'package:manga_reader/domain/model/source_result.dart';
import 'package:manga_reader/domain/model/title.dart';

import '../fixtures/fixture_adapter.dart';

void main() {
  late AppDatabase db;
  late FixtureAdapter adapter;
  late MangaDexSource source;

  setUp(() {
    RateLimiter.resetAll();
    db = AppDatabase(NativeDatabase.memory());
    adapter = FixtureAdapter(<String, String>{
      'offset=3': 'mangadex_popular_p2.json',
      '/manga?': 'mangadex_popular.json',
    });
    source = MangaDexSource(
      client: HostHttpClient(
        dio: Dio()..httpClientAdapter = adapter,
        limiter: RateLimiter(),
        cache: ResponseCache(db),
      ),
    );
  });
  tearDown(() => db.close());

  test('a failing later page does not invalidate the pages already loaded',
      () async {
    // The user has scrolled. Page three fails. What they are already looking
    // at must stay on screen — the failure belongs to the page that failed,
    // not to the session.
    final PagedResult<Title> first =
        (await source.popular() as Ok<PagedResult<Title>>).value;
    expect(first.items, hasLength(3));

    adapter.pendingFault = WireFault.serverError;
    final SourceResult<PagedResult<Title>> second =
        await source.popular(cursor: first.nextCursor);
    expect(second, isA<Failed<PagedResult<Title>>>());

    // The first page is untouched, and still holds what it held.
    expect(first.items, hasLength(3));
    expect(first.hasMore, isTrue);
  });

  test('a cache hit does not reach the network at all (FR-039)', () async {
    await source.popular();
    final int afterFirst = adapter.requested.length;
    await source.popular();
    expect(adapter.requested.length, afterFirst,
        reason: 'the second call went out despite a fresh cache entry');
  });

  test('the cursor advances by what was actually returned, not by page size',
      () async {
    final PagedResult<Title> first =
        (await source.popular() as Ok<PagedResult<Title>>).value;
    // Three of nine arrived, so the next offset is 3. Advancing by the
    // requested limit instead would silently skip six titles.
    expect(first.nextCursor?.value, '3');
  });
}
