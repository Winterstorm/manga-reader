/// Composition root. The only place that knows which concrete classes exist.
///
/// Everything above this file receives a [SourceRepository] or a
/// [SourceRegistry] and cannot name an implementation — which is what makes
/// FR-033 true in practice: swapping the engine, or adding a second one,
/// edits this file and nothing else.
library;

import 'package:dio/dio.dart';
import 'package:drift/drift.dart';

import '../data/cache/cache_admin.dart';
import '../data/cache/response_cache.dart';
import '../data/http/host_http_client.dart';
import '../data/http/rate_limiter.dart';
import '../data/persistence/database.dart';
import '../domain/model/identifiers.dart';
import '../data/source/builtin/mangadex/mangadex_source.dart';
import '../data/source/registry/source_registry.dart';

class AppComponents {
  AppComponents._({
    required this.database,
    required this.cache,
    required this.cacheAdmin,
    required this.registry,
  });

  /// Builds the graph. [executor] is injected so tests and the app share one
  /// construction path rather than diverging quietly.
  factory AppComponents.build({required QueryExecutor executor}) {
    final AppDatabase database = AppDatabase(executor);
    final ResponseCache cache = ResponseCache(database);

    // Clamping a source's declared rate limit is recorded where the user can
    // see it, alongside denied capabilities, rather than swallowed
    // (FR-013b, FR-024).
    final RateLimiter limiter = RateLimiter(
      onClamp: (SourceId source, RequestKind kind, LaneRequest asked,
          LanePolicy got) {
        database.into(database.deniedCapabilityEvents).insert(
              DeniedCapabilityEventsCompanion.insert(
                packageId: '$SourceId',
                attempt: 'requested ${asked.maxInFlight} concurrent '
                    '${kind.name} requests, allowed ${got.maxInFlight}',
              ),
            );
      },
    );

    final HostHttpClient client = HostHttpClient(
      dio: Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 30),
        ),
      ),
      limiter: limiter,
      cache: cache,
    );

    return AppComponents._(
      database: database,
      cache: cache,
      cacheAdmin: CacheAdmin(database, cache),
      // Constructed, not fetched. The app is usable the moment this returns.
      registry: SourceRegistry(builtIn: MangaDexSource(client: client)),
    );
  }

  final AppDatabase database;
  final ResponseCache cache;
  final CacheAdmin cacheAdmin;
  final SourceRegistry registry;

  Future<void> dispose() => database.close();
}
