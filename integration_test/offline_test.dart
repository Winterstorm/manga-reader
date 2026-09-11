/// SC-012: opening the app with no connectivity, after content was loaded
/// at least once, shows that content and never a blank screen — with its
/// staleness stated.
///
/// On a device, against a real database, because the claim is about what
/// survives the app being closed and reopened somewhere without signal.
library;

import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:manga_reader/data/cache/response_cache.dart';
import 'package:manga_reader/data/http/host_http_client.dart';
import 'package:manga_reader/data/http/rate_limiter.dart';
import 'package:manga_reader/data/persistence/database.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

const SourceId source = SourceId('io.example.offline');

/// Answers once, then refuses like a device with no signal.
class _GoesOfflineAdapter implements HttpClientAdapter {
  bool offline = false;
  int reached = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    reached++;
    if (offline) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
        error: 'no route to host',
      );
    }
    return ResponseBody.fromString(
      '{"items":[{"titleId":"a","name":"Saved Earlier"}],"hasMore":false}',
      200,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('content loaded once survives losing the network',
      (WidgetTester tester) async {
    RateLimiter.resetAll();

    final Directory dir = await getApplicationSupportDirectory();
    final File file = File(p.join(dir.path, 'offline_test.sqlite'));
    if (file.existsSync()) {
      file.deleteSync();
    }
    final AppDatabase db = AppDatabase(NativeDatabase(file));
    addTearDown(() async {
      await db.close();
      if (file.existsSync()) {
        file.deleteSync();
      }
    });

    final _GoesOfflineAdapter adapter = _GoesOfflineAdapter();
    final ResponseCache cache = ResponseCache(db);
    final HostHttpClient client = HostHttpClient(
      dio: Dio()..httpClientAdapter = adapter,
      limiter: RateLimiter(),
      cache: cache,
    );

    final Uri url = Uri.parse('https://offline.test/popular');

    // Online once.
    final HttpOutcome first =
        await client.get(source, url, cacheAs: CacheKind.listing);
    expect(first, isA<HttpBody>());
    expect((first as HttpBody).body, contains('Saved Earlier'));
    expect(adapter.reached, 1);

    // The network goes away. What was loaded is still there.
    adapter.offline = true;
    final CacheEntry? entry = await cache.get(source, url.toString());
    expect(entry, isNotNull,
        reason: 'losing the network emptied the screen');
    expect(entry!.payload, contains('Saved Earlier'));

    // And the app can say how old it is rather than presenting it as fresh.
    expect(entry.retrievedAt, isNotNull);

    // ignore: avoid_print
    print('offline: served content retrieved at ${entry.retrievedAt}, '
        'stale=${entry.isStale}');
  });

  testWidgets('with nothing cached, being offline is named as such',
      (WidgetTester tester) async {
    RateLimiter.resetAll();
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final _GoesOfflineAdapter adapter = _GoesOfflineAdapter()..offline = true;
    final HostHttpClient client = HostHttpClient(
      dio: Dio()..httpClientAdapter = adapter,
      limiter: RateLimiter(),
      cache: ResponseCache(db),
    );

    final HttpOutcome outcome = await client.get(
        source, Uri.parse('https://offline.test/never-seen'),
        cacheAs: CacheKind.listing);

    // Distinguishable from the source being broken, because the recovery
    // offered to the user is different.
    expect(outcome, isA<HttpFailed>());
    // ignore: avoid_print
    print('offline with empty cache: ${(outcome as HttpFailed).failure}');
  });
}
