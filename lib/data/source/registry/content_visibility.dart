/// Whether adult sources are shown (FR-009a to FR-009c).
///
/// One setting, off by default, applied once and remembered. Three things
/// this deliberately does not do, each of which the specification forbids:
///
///   - it is never asked during onboarding, because Principle III forbids a
///     mandatory configuration step;
///   - it warns once at most, at the moment of turning it on, and never
///     again — a confirmation the user has already given is noise;
///   - it does not filter individual results from ordinary sources. That is
///     out of scope, and pretending otherwise would promise a kind of
///     safety this feature cannot deliver.
library;


import '../../persistence/database.dart';
import '../../persistence/tables.dart';

class ContentVisibility {
  const ContentVisibility(this._db);

  static const String _key = 'showAdultSources';

  final AppDatabase _db;

  /// Hidden until the user says otherwise. A default that reveals and then
  /// apologises is the wrong way round.
  Future<bool> showAdultSources() async {
    final AppSetting? row = await (_db.select(_db.appSettings)
          ..where((AppSettings t) => t.key.equals(_key)))
        .getSingleOrNull();
    return row?.value == 'true';
  }

  Future<void> setShowAdultSources({required bool show}) =>
      _db.into(_db.appSettings).insertOnConflictUpdate(
            AppSettingsCompanion.insert(key: _key, value: '$show'),
          );
}
