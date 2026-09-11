/// Whether the reader has overridden the platform's light/dark choice
/// (FR-003d).
///
/// The default is to follow the platform, and that is not laziness: a
/// reader who has set their phone to turn dark at sunset has already
/// expressed the preference, and asking them to express it again per app
/// is how a settings screen fills up with questions nobody wanted.
///
/// Stored in app settings rather than source preferences, so restoring a
/// backup of a source's configuration cannot change how the app looks.
library;

import '../persistence/database.dart';
import '../persistence/tables.dart';

/// Deliberately not Flutter's `ThemeMode`: this is data, and the data
/// layer does not import widgets.
enum AppearanceChoice { followPlatform, alwaysLight, alwaysDark }

class AppearanceStore {
  const AppearanceStore(this._db);

  static const String _key = 'appearance';

  final AppDatabase _db;

  Future<AppearanceChoice> choice() async {
    final AppSetting? row = await (_db.select(_db.appSettings)
          ..where((AppSettings t) => t.key.equals(_key)))
        .getSingleOrNull();
    return switch (row?.value) {
      'alwaysLight' => AppearanceChoice.alwaysLight,
      'alwaysDark' => AppearanceChoice.alwaysDark,
      // Anything unrecognised, including a value written by a later
      // version, falls back to following the platform rather than to a
      // guess about what it meant.
      _ => AppearanceChoice.followPlatform,
    };
  }

  Future<void> setChoice(AppearanceChoice choice) =>
      _db.into(_db.appSettings).insertOnConflictUpdate(
            AppSettingsCompanion.insert(key: _key, value: choice.name),
          );
}
