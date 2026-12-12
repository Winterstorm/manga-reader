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
    ReadingPositions,
    ReadingPreferences,
    TitleSnapshots,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// Bumped only alongside a migration tested forward against real data
  /// written by the previous version (Principle IX).
  @override
  int get schemaVersion => 4;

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
          if (from < 3) {
            // v3 gave reading its own storage. Additive only: no existing
            // table is touched, so a v2 database upgrades by gaining two
            // empty tables and losing nothing.
            await m.createTable(readingPositions);
            await m.createTable(readingPreferences);
          }
          if (from < 4) {
            // v4 lets Browse say where reading stopped without the
            // network. Additive: one new table and one nullable column, so
            // every stored position survives with no label.
            await m.createTable(titleSnapshots);
            if (from >= 3) {
              // A v2 database just created reading_positions above, from
              // the current definition, so it already has the column.
              await m.addColumn(readingPositions, readingPositions.chapterLabel);
            }
          }
        },
        beforeOpen: (OpeningDetails details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}
