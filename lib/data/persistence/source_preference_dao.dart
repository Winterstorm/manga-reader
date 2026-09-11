/// Preferences, scoped to one source and reachable from nowhere else
/// (FR-015).
///
/// Scoping is enforced by the key rather than by discipline: every method
/// takes the source, and there is no call that reads across sources. An
/// extension asking for another's settings does not get an empty answer by
/// luck — there is no way to phrase the question.
library;

import 'dart:convert';

import 'package:drift/drift.dart';

import '../../domain/model/identifiers.dart';
import 'database.dart';
import 'tables.dart';

class SourcePreferenceStore {
  const SourcePreferenceStore(this._db);

  final AppDatabase _db;

  Future<Object?> get(SourceId source, String key) async {
    final SourcePreference? row = await (_db.select(_db.sourcePreferences)
          ..where((SourcePreferences t) =>
              t.sourceId.equals(source.value) & t.key.equals(key)))
        .getSingleOrNull();
    if (row == null) {
      return null;
    }
    try {
      return jsonDecode(row.value);
    } on FormatException {
      // Stored by an older version, or corrupted. Absent beats wrong.
      return null;
    }
  }

  Future<void> set(SourceId source, String key, Object? value) =>
      _db.into(_db.sourcePreferences).insertOnConflictUpdate(
            SourcePreferencesCompanion.insert(
              sourceId: source.value,
              key: key,
              value: jsonEncode(value),
            ),
          );

  /// Everything one source has stored. Used by the backup (FR-034) and by
  /// the settings screen the UI feature will draw.
  Future<Map<String, Object?>> all(SourceId source) async {
    final List<SourcePreference> rows = await (_db.select(_db.sourcePreferences)
          ..where((SourcePreferences t) => t.sourceId.equals(source.value)))
        .get();
    return <String, Object?>{
      for (final SourcePreference row in rows)
        row.key: _decodeOrNull(row.value),
    };
  }

  /// Survives unload and reload of the owning package, and is deliberately
  /// not cleared when a package is removed — reinstalling a source should
  /// not silently lose the language the reader chose.
  Future<void> clear(SourceId source) =>
      (_db.delete(_db.sourcePreferences)
            ..where((SourcePreferences t) => t.sourceId.equals(source.value)))
          .go();

  static Object? _decodeOrNull(String raw) {
    try {
      return jsonDecode(raw);
    } on FormatException {
      return null;
    }
  }
}
