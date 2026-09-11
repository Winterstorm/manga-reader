import 'package:drift/drift.dart';

import 'tables.dart';

part 'database.g.dart';

@DriftDatabase(
  tables: <Type>[
    InstalledPackages,
    SourceDescriptors,
    RetiredSourceMappings,
    SourcePreferences,
    RateLimitPolicies,
    CachedResponses,
    DeniedCapabilityEvents,
    AppSettings,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// Bumped only alongside a migration tested forward against real data
  /// written by the previous version (Principle IX).
  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) => m.createAll(),
        onUpgrade: (Migrator m, int from, int to) async {
          // Steps are cumulative and individually tested, so an upgrade from
          // any older version walks the same path a user's device will.
          if (from < 2) {
            // v2 gave app-level settings a home of their own, so that
            // restoring a backup of source preferences cannot alter the
            // user's app-wide choices.
            await m.createTable(appSettings);
          }
        },
        beforeOpen: (OpeningDetails details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}
