/// What the cache settings screen will call (FR-041).
///
/// Separated from [ResponseCache] on purpose: the cache is on the hot path
/// of every request, and administration is not. Keeping the aggregate
/// queries out of it means nobody is tempted to compute a total size while
/// serving a page.
///
/// This feature owns these operations. The screen that renders them belongs
/// to the later user-interface feature, along with the Principle VI
/// obligations that come with it.
library;

import 'package:drift/drift.dart';

import '../../domain/model/identifiers.dart';
import '../persistence/database.dart';
import 'response_cache.dart';

class SourceUsage {
  const SourceUsage({required this.bytes, required this.entries});

  final int bytes;
  final int entries;
}

class CacheUsage {
  const CacheUsage({required this.totalBytes, required this.bySource});

  final int totalBytes;
  final Map<SourceId, SourceUsage> bySource;
}

class CacheAdmin {
  CacheAdmin(this._db, this._cache);

  final AppDatabase _db;
  final ResponseCache _cache;

  Future<CacheUsage> usage() async {
    final List<CachedResponse> rows =
        await _db.select(_db.cachedResponses).get();
    final Map<SourceId, SourceUsage> bySource = <SourceId, SourceUsage>{};
    int total = 0;
    for (final CachedResponse row in rows) {
      final SourceId source = SourceId(row.sourceId);
      final SourceUsage? existing = bySource[source];
      bySource[source] = SourceUsage(
        bytes: (existing?.bytes ?? 0) + row.payload.length,
        entries: (existing?.entries ?? 0) + 1,
      );
      total += row.payload.length;
    }
    return CacheUsage(totalBytes: total, bySource: bySource);
  }

  Future<void> clearSource(SourceId source) => _cache.clearSource(source);

  Future<void> clearAll() => _cache.clearAll();
}
