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
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// Bumped only alongside a migration tested forward against real data
  /// written by the previous version (Principle IX).
  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) => m.createAll(),
        onUpgrade: (Migrator m, int from, int to) async {
          // No upgrade path exists yet. When version 2 arrives, the step goes
          // here and a case goes in test/unit/migration_test.dart; neither is
          // optional.
          throw UnsupportedError('No migration from $from to $to yet.');
        },
        beforeOpen: (OpeningDetails details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}
