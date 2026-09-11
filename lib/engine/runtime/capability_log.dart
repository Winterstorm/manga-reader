/// A record of what extensions tried to do and were not allowed to
/// (FR-024, FR-013b).
///
/// The log exists because containment that is silent is unfalsifiable. If
/// nothing is written down, "the sandbox held" is a belief rather than an
/// observation, and a user who suspects a source of misbehaving has no way
/// to check.
///
/// Entries are phrased for a person to read. What they must never contain is
/// text the extension chose: a hostile package would otherwise write the log
/// entries describing its own behaviour.
library;

import 'package:drift/drift.dart';

import '../../data/persistence/database.dart';
import '../../data/persistence/tables.dart';

enum DeniedKind {
  /// Reached for a capability the host does not expose (FR-017, FR-020).
  forbiddenCapability,

  /// Declared a rate limit above the host ceiling and was cut down
  /// (FR-013b).
  rateLimitClamped,

  /// Returned something that failed validation at the boundary (FR-023).
  unusableResponse,

  /// Exceeded its execution deadline (FR-021).
  deadlineExceeded,

  /// Exceeded its memory ceiling (FR-021).
  memoryCeilingExceeded,
}

class CapabilityLog {
  const CapabilityLog(this._db);

  final AppDatabase _db;

  Future<void> record(
    String packageId,
    DeniedKind kind, {
    String? detail,
  }) async {
    await _db.into(_db.deniedCapabilityEvents).insert(
          DeniedCapabilityEventsCompanion.insert(
            packageId: packageId,
            attempt: _phrase(kind, detail),
          ),
        );
  }

  Future<List<DeniedCapabilityEvent>> recent({int limit = 100}) =>
      (_db.select(_db.deniedCapabilityEvents)
            ..orderBy(<OrderClauseGenerator<DeniedCapabilityEvents>>[
              (DeniedCapabilityEvents t) => OrderingTerm.desc(t.at),
            ])
            ..limit(limit))
          .get();

  Future<int> countFor(String packageId) async {
    final List<DeniedCapabilityEvent> rows =
        await (_db.select(_db.deniedCapabilityEvents)
              ..where((DeniedCapabilityEvents t) =>
                  t.packageId.equals(packageId)))
            .get();
    return rows.length;
  }

  Future<void> clear() => _db.delete(_db.deniedCapabilityEvents).go();

  /// Detail is a short, host-authored classification, never the extension's
  /// own words.
  static String _phrase(DeniedKind kind, String? detail) {
    final String base = switch (kind) {
      DeniedKind.forbiddenCapability => 'tried to use something it is not '
          'allowed to use',
      DeniedKind.rateLimitClamped => 'asked to make requests faster than '
          'allowed, and was slowed down',
      DeniedKind.unusableResponse => 'sent back something the app could not '
          'read',
      DeniedKind.deadlineExceeded => 'took too long and was stopped',
      DeniedKind.memoryCeilingExceeded => 'used too much memory and was '
          'stopped',
    };
    return detail == null ? base : '$base ($detail)';
  }
}
