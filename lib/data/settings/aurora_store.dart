/// Whether the Aurora backdrop is drawn (feature 004).
///
/// An app-wide choice, so it lives in `AppSettings` beside the appearance
/// choice and, like it, is not part of the backup: restoring a backup does
/// not change how the app looks.
library;

import '../persistence/database.dart';
import '../persistence/tables.dart';

class AuroraStore {
  const AuroraStore(this._db);

  static const String _key = 'aurora';

  final AppDatabase _db;

  /// On unless it was turned off. Anything unrecognised, including a value
  /// a later version wrote, reads as on: the default, not a guess.
  Future<bool> enabled() async {
    final AppSetting? row = await (_db.select(_db.appSettings)
          ..where((AppSettings t) => t.key.equals(_key)))
        .getSingleOrNull();
    return row?.value != 'false';
  }

  Future<void> setEnabled(bool enabled) =>
      _db.into(_db.appSettings).insertOnConflictUpdate(
            AppSettingsCompanion.insert(key: _key, value: '$enabled'),
          );
}
