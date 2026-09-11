/// The response cache (FR-038 to FR-043).
///
/// Two decisions here are worth stating, because both look like bugs until
/// you know why.
///
/// A stale entry is still returned, marked stale, rather than treated as a
/// miss. Offline, the alternative to slightly old data is a blank screen,
/// and Principle III forbids dead ends. The caller decides whether to
/// refetch; the cache only reports what it has and how old it is.
///
/// A source may shorten its lifetimes and never lengthen them. Shortening is
/// a source telling the truth about how fast its data moves. Lengthening
/// would let a source keep the app showing content the source itself has
/// already replaced, which is a lever no extension should hold.
library;

import 'package:clock/clock.dart';
import 'package:drift/drift.dart';

import '../../domain/model/identifiers.dart';
import '../persistence/database.dart';
import '../persistence/tables.dart';

enum CacheKind { listing, search, details, chapters, cover }

class CacheEntry {
  const CacheEntry({
    required this.payload,
    required this.retrievedAt,
    required this.isStale,
  });

  final String payload;
  final DateTime retrievedAt;

  /// Usable, but the user must be told how old it is (FR-040).
  final bool isStale;
}

class ResponseCache {
  ResponseCache(this._db, {this.maxBytes = _defaultMaxBytes});

  static const int _defaultMaxBytes = 200 * 1024 * 1024;

  /// Settled by clarification A1. Null means "never expires".
  static const Map<CacheKind, Duration?> _lifetimes = <CacheKind, Duration?>{
    CacheKind.listing: Duration(minutes: 10),
    CacheKind.search: Duration(minutes: 10),
    CacheKind.chapters: Duration(hours: 1),
    CacheKind.details: Duration(hours: 24),
    CacheKind.cover: null,
  };

  static Duration? lifetimeOf(CacheKind kind) => _lifetimes[kind];

  final AppDatabase _db;
  final int maxBytes;
  final Map<SourceId, Map<CacheKind, Duration>> _declared =
      <SourceId, Map<CacheKind, Duration>>{};

  /// A source declaring how fast its data moves. Only shortening is accepted.
  void declareLifetime(SourceId source, CacheKind kind, Duration lifetime) {
    final Duration? ceiling = _lifetimes[kind];
    if (ceiling == null || lifetime > ceiling) {
      return;
    }
    (_declared[source] ??= <CacheKind, Duration>{})[kind] = lifetime;
  }

  Duration? effectiveLifetime(SourceId source, CacheKind kind) =>
      _declared[source]?[kind] ?? _lifetimes[kind];

  Future<void> put(
    SourceId source,
    String requestKey,
    CacheKind kind,
    String payload, {
    bool underSession = false,
  }) async {
    final DateTime now = clock.now();
    final Duration? lifetime = effectiveLifetime(source, kind);
    await _db.into(_db.cachedResponses).insertOnConflictUpdate(
          CachedResponsesCompanion.insert(
            sourceId: source.value,
            requestKey: requestKey,
            kind: kind.name,
            payload: payload,
            retrievedAt: now,
            expiresAt: Value<DateTime?>(
              lifetime == null ? null : now.add(lifetime),
            ),
            retrievedUnderSession: Value<bool>(underSession),
          ),
        );
    await _evictIfOverCeiling();
  }

  Future<CacheEntry?> get(SourceId source, String requestKey) async {
    final CachedResponse? row = await (_db.select(_db.cachedResponses)
          ..where((CachedResponses t) =>
              t.sourceId.equals(source.value) &
              t.requestKey.equals(requestKey)))
        .getSingleOrNull();
    if (row == null) {
      return null;
    }
    final DateTime? expires = row.expiresAt;
    return CacheEntry(
      payload: row.payload,
      retrievedAt: row.retrievedAt,
      isStale: expires != null && clock.now().isAfter(expires),
    );
  }

  /// Whether the caller should go to the network. A fresh hit means no
  /// request, so it consumes no rate budget (FR-039).
  Future<bool> shouldFetch(
    SourceId source,
    String requestKey, {
    bool refresh = false,
  }) async {
    if (refresh) {
      return true; // FR-038a: an explicit refresh always goes out.
    }
    final CacheEntry? entry = await get(source, requestKey);
    return entry == null || entry.isStale;
  }

  Future<int> sizeInBytes() async {
    final List<CachedResponse> rows =
        await _db.select(_db.cachedResponses).get();
    return rows.fold<int>(0, (int sum, CachedResponse r) => sum + r.payload.length);
  }

  Future<void> clearSource(SourceId source) async {
    await (_db.delete(_db.cachedResponses)
          ..where((CachedResponses t) => t.sourceId.equals(source.value)))
        .go();
  }

  /// Signing out (FR-043). Only what the sign-in unlocked is discarded;
  /// public content the user could have seen anyway survives.
  Future<void> clearSessionScoped(SourceId source) async {
    await (_db.delete(_db.cachedResponses)
          ..where((CachedResponses t) =>
              t.sourceId.equals(source.value) &
              t.retrievedUnderSession.equals(true)))
        .go();
  }

  Future<void> clearAll() async => _db.delete(_db.cachedResponses).go();

  Future<void> _evictIfOverCeiling() async {
    int size = await sizeInBytes();
    if (size <= maxBytes) {
      return;
    }
    final List<CachedResponse> rows = await (_db.select(_db.cachedResponses)
          ..orderBy(<OrderClauseGenerator<CachedResponses>>[
            (CachedResponses t) => OrderingTerm.asc(t.retrievedAt),
          ]))
        .get();
    for (final CachedResponse row in rows) {
      if (size <= maxBytes) {
        return;
      }
      await (_db.delete(_db.cachedResponses)
            ..where((CachedResponses t) =>
                t.sourceId.equals(row.sourceId) &
                t.requestKey.equals(row.requestKey)))
          .go();
      size -= row.payload.length;
    }
  }
}
