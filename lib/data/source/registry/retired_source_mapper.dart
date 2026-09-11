/// Moving saved references when a source is renamed (FR-011b, SC-010).
///
/// A package may declare that one identifier replaced another. The host
/// applies each such mapping exactly once and records that it did, because
/// applying twice would move data that has already moved, and applying
/// silently would leave nobody able to explain where a title went.
///
/// Three cases get refused rather than guessed at: a replacement that does
/// not exist, a chain that loops, and a mapping already applied. Refusing
/// is safe here — an unapplied mapping leaves references orphaned but
/// intact, and orphaned data can be recovered later while moved-wrongly
/// data usually cannot.
library;

import 'package:drift/drift.dart';

import '../../persistence/database.dart';
import '../../persistence/tables.dart';

enum MappingResult {
  applied,

  /// Already applied on an earlier run. Not an error.
  alreadyApplied,

  /// The identifier it points at is not registered.
  replacementUnknown,

  /// Following the chain came back to where it started.
  cycle,
}

class MappingReport {
  const MappingReport(this.outcomes);

  final Map<String, MappingResult> outcomes;

  Iterable<String> get applied => outcomes.entries
      .where((MapEntry<String, MappingResult> e) =>
          e.value == MappingResult.applied)
      .map((MapEntry<String, MappingResult> e) => e.key);

  bool get allResolved => outcomes.values.every((MappingResult r) =>
      r == MappingResult.applied || r == MappingResult.alreadyApplied);
}

class RetiredSourceMapper {
  const RetiredSourceMapper(this._db);

  final AppDatabase _db;

  /// Records a package's declared mappings. Recording is separate from
  /// applying so that a mapping survives the app closing mid-upgrade.
  Future<void> declare(
    String packageId,
    Map<String, String> retiredToReplacement,
  ) async {
    for (final MapEntry<String, String> entry
        in retiredToReplacement.entries) {
      await _db.into(_db.retiredSourceMappings).insertOnConflictUpdate(
            RetiredSourceMappingsCompanion.insert(
              retiredSourceId: entry.key,
              replacementSourceId: entry.value,
              packageId: packageId,
            ),
          );
    }
  }

  Future<MappingReport> applyPending() async {
    final List<RetiredSourceMapping> pending =
        await (_db.select(_db.retiredSourceMappings)
              ..where((RetiredSourceMappings t) => t.appliedAt.isNull()))
            .get();

    final Map<String, String> edges = <String, String>{
      for (final RetiredSourceMapping m
          in await _db.select(_db.retiredSourceMappings).get())
        m.retiredSourceId: m.replacementSourceId,
    };

    final Map<String, MappingResult> outcomes = <String, MappingResult>{};
    for (final RetiredSourceMapping mapping in pending) {
      final String? destination =
          _resolve(mapping.retiredSourceId, edges);
      if (destination == null) {
        outcomes[mapping.retiredSourceId] = MappingResult.cycle;
        continue;
      }
      final bool exists = await _isRegistered(destination);
      if (!exists) {
        outcomes[mapping.retiredSourceId] = MappingResult.replacementUnknown;
        continue;
      }
      await _move(mapping.retiredSourceId, destination);
      await (_db.update(_db.retiredSourceMappings)
            ..where((RetiredSourceMappings t) =>
                t.retiredSourceId.equals(mapping.retiredSourceId)))
          .write(RetiredSourceMappingsCompanion(
              appliedAt: Value<DateTime?>(DateTime.now().toUtc())));
      outcomes[mapping.retiredSourceId] = MappingResult.applied;
    }

    for (final RetiredSourceMapping m
        in await _db.select(_db.retiredSourceMappings).get()) {
      outcomes.putIfAbsent(
          m.retiredSourceId,
          () => m.appliedAt == null
              ? MappingResult.replacementUnknown
              : MappingResult.alreadyApplied);
    }
    return MappingReport(outcomes);
  }

  /// Follows a chain of renames to its end. Returns null on a cycle, which
  /// is the one case where guessing would be worse than doing nothing.
  static String? _resolve(String from, Map<String, String> edges) {
    final Set<String> seen = <String>{from};
    String current = from;
    while (edges.containsKey(current)) {
      final String next = edges[current]!;
      if (!seen.add(next)) {
        return null;
      }
      current = next;
    }
    return current == from ? null : current;
  }

  Future<bool> _isRegistered(String sourceId) async =>
      await (_db.select(_db.sourceDescriptors)
                ..where((SourceDescriptors t) => t.sourceId.equals(sourceId)))
              .getSingleOrNull() !=
          null;

  /// Moves what this feature persists. Preferences move; cached responses
  /// are discarded rather than transplanted, because a cache entry keyed to
  /// one source's request is not meaningful under another's name.
  Future<void> _move(String from, String to) async {
    final List<SourcePreference> prefs = await (_db.select(_db.sourcePreferences)
          ..where((SourcePreferences t) => t.sourceId.equals(from)))
        .get();
    for (final SourcePreference pref in prefs) {
      await _db.into(_db.sourcePreferences).insertOnConflictUpdate(
            SourcePreferencesCompanion.insert(
              sourceId: to,
              key: pref.key,
              value: pref.value,
            ),
          );
    }
    await (_db.delete(_db.sourcePreferences)
          ..where((SourcePreferences t) => t.sourceId.equals(from)))
        .go();
    await (_db.delete(_db.cachedResponses)
          ..where((CachedResponses t) => t.sourceId.equals(from)))
        .go();
  }
}
