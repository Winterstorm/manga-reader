/// Composition root. The only place that knows which concrete classes exist.
///
/// Everything above this file receives a [SourceRepository] or a
/// [SourceRegistry] and cannot name an implementation — which is what makes
/// FR-033 true in practice: swapping the engine, or adding a second one,
/// edits this file and nothing else.
library;

import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:drift/drift.dart';

import '../data/cache/cache_admin.dart';
import '../data/cache/response_cache.dart';
import '../data/http/host_http_client.dart';
import '../data/http/rate_limiter.dart';
import '../data/persistence/database.dart';
import '../data/persistence/source_preference_dao.dart';
import '../design/theme/app_theme.dart';
import '../design/theme/treatments.dart';
import '../design/tokens/density_tokens.dart';
import '../domain/model/identifiers.dart';
import '../domain/repository/source_repository.dart';
import '../data/source/installed_packages.dart';
import '../data/source/registry/source_registry.dart';
import '../engine/hostapi/host_api.dart';
import '../engine/package/package_loader.dart';
import '../engine/runtime/capability_log.dart';

class AppComponents {
  AppComponents._({
    required this.database,
    required this.cache,
    required this.cacheAdmin,
    required this.registry,
    required this.httpClient,
    required this.treatments,
    required this.preferences,
    required this.restorer,
  });

  /// Builds the graph. [executor] is injected so tests and the app share one
  /// construction path rather than diverging quietly.
  /// [transport] exists for the same reason [executor] does: a test must
  /// be able to build the real graph without the real network. Left null
  /// it builds the production client, so nothing in the app has to know
  /// the seam is there.
  /// [builtIn] is the source that ships in the binary.
  ///
  /// There is currently none, and that is recorded rather than papered
  /// over. MangaDex was removed — it does not answer, and the project
  /// decided to stop spending rounds on it — and its replacement is
  /// not written. Until one exists, production starts with an empty
  /// registry and the app says so; `lib/main_demo.dart` passes one in
  /// so the interface can be worked on.
  factory AppComponents.build({
    required QueryExecutor executor,
    Treatments treatments = Treatments.ambient,
    Dio? transport,
    SourceRepository? builtIn,
    Directory? packageRoot,
  }) {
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
      dio: transport ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 30),
            ),
          ),
      limiter: limiter,
      cache: cache,
    );

    // Constructed, not fetched. The app is usable the moment this
    // returns; installed packages are brought back separately, before
    // the first frame, by whoever owns the start-up sequence.
    final SourceRegistry registry = SourceRegistry(builtIn: builtIn);
    final CapabilityLog log = CapabilityLog(database);
    final SourcePreferenceStore preferences = SourcePreferenceStore(database);

    return AppComponents._(
      database: database,
      cache: cache,
      httpClient: client,
      treatments: treatments,
      cacheAdmin: CacheAdmin(database, cache),
      registry: registry,
      preferences: preferences,
      restorer: PackageRestorer(
        database: database,
        registry: registry,
        // Off the working directory when nowhere else is given, which
        // is what a test wants and what production never uses.
        root: packageRoot ?? Directory('packages'),
        loader: PackageLoader(
          log: log,
          hostApi: (SourceId source, String packageId) => HostApi(
            source: source,
            packageId: packageId,
            // The same client, and therefore the same rate limiter, as
            // everything else. An extension given its own would be an
            // extension outside the ceilings.
            http: client,
            preferences: preferences,
            log: log,
          ),
        ),
      ),
    );
  }

  final AppDatabase database;
  final ResponseCache cache;

  /// One store, shared. Two instances would be two caches of the same
  /// rows, disagreeing the first time either is written to.
  final SourcePreferenceStore preferences;

  /// Brings installed packages back at start-up. Nothing called this
  /// before it existed, which is why an extension installed on Monday
  /// was gone on Tuesday.
  final PackageRestorer restorer;
  final CacheAdmin cacheAdmin;
  final SourceRegistry registry;

  /// The one client every network request goes through, images included.
  /// Exposed here because the cover widget needs it and must not be given
  /// the chance to make its own (research R7).
  final HostHttpClient httpClient;

  /// The visual direction, as data. Changing it is a value change here and
  /// nothing else — which is what FR-003b promises and SC-003a checks.
  final Treatments treatments;

  ThemeData themeFor(Brightness brightness, {DensityProfile? density}) =>
      AppTheme.build(
        brightness: brightness,
        treatments: treatments,
        density: density ?? DensityProfile.touch,
      );

  Future<void> dispose() => database.close();
}
