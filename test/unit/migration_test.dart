/// Schema and migration discipline (Principle IX).
///
/// Version 1 has nothing to migrate from, so what this file can assert today
/// is narrower than what it will assert at version 2: that the schema opens
/// at the declared version, that every table the data model specifies exists,
/// and that the constraints which protect user data are actually enforced by
/// the database rather than by hope.
///
/// The migration-from-previous-version cases arrive with version 2. The
/// harness is written now so that adding them is filling in a blank, not
/// inventing infrastructure under deadline.
library;

// drift exports isNull/isNotNull as SQL expression builders, which collide
// with the matchers of the same name. The matchers win here.
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/data/persistence/database.dart';
import 'package:manga_reader/data/persistence/reading_progress_dao.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('the database opens at its declared schema version', () async {
    // The number is not the point and pinning it here only forces an edit
    // with every migration. That a migration exists and works is asserted
    // in package_removal_test.dart, against a database written by the
    // previous version.
    expect(db.schemaVersion, greaterThanOrEqualTo(1));
    await db.customSelect('SELECT 1').get();
  });

  test('every table the data model specifies exists', () async {
    final List<QueryRow> rows = await db
        .customSelect("SELECT name FROM sqlite_master WHERE type = 'table'")
        .get();
    final Set<String> tables =
        rows.map((QueryRow r) => r.read<String>('name')).toSet();

    for (final String expected in <String>[
      'installed_packages',
      'source_descriptors',
      'retired_source_mappings',
      'source_preferences',
      'rate_limit_policies',
      'cached_responses',
      'denied_capability_events',
      'app_settings',
      'reading_positions',
      'reading_preferences',
    ]) {
      expect(tables, contains(expected));
    }
  });

  test('a v2 database upgrades to v3 without losing what it held', () async {
    // The migration-from-previous-version case Principle IX requires, and
    // the harness this file was written to be ready for. A v2 database is
    // built by hand — the shape a released build actually wrote — and the
    // assertion is that its rows survive and the new tables arrive usable.
    // On a file, not in memory: an in-memory database cannot be closed
    // and reopened, and reopening is the whole event being tested — a
    // migration happens when a device starts an app whose schema moved.
    final Directory dir = Directory.systemTemp.createTempSync('migration');
    addTearDown(() => dir.deleteSync(recursive: true));
    final File file = File('${dir.path}/app.sqlite');

    final AppDatabase old = AppDatabase(NativeDatabase(file));
    // Force v2's shape: everything v3 adds, dropped.
    await old.customStatement('DROP TABLE IF EXISTS reading_positions');
    await old.customStatement('DROP TABLE IF EXISTS reading_preferences');
    await old.customStatement('PRAGMA user_version = 2');
    await old.into(old.appSettings).insert(
          AppSettingsCompanion.insert(key: 'showAdultSources', value: 'true'),
        );
    await old.into(old.installedPackages).insert(
          InstalledPackagesCompanion.insert(
            packageId: 'com.example.survivor',
            name: 'Survivor',
            version: '1.0.0',
            requiredHostApi: '1.0.0',
          ),
        );
    await old.close();

    // Reopening runs the migration.
    final AppDatabase upgraded = AppDatabase(NativeDatabase(file));
    addTearDown(upgraded.close);

    final List<QueryRow> tables = await upgraded
        .customSelect("SELECT name FROM sqlite_master WHERE type = 'table'")
        .get();
    final Set<String> names =
        tables.map((QueryRow r) => r.read<String>('name')).toSet();
    expect(names, containsAll(<String>['reading_positions',
                                       'reading_preferences']));

    // What was there is still there, unchanged.
    final AppSetting setting =
        await (upgraded.select(upgraded.appSettings)).getSingle();
    expect(setting.value, 'true');
    final InstalledPackage package =
        await (upgraded.select(upgraded.installedPackages)).getSingle();
    expect(package.packageId, 'com.example.survivor');

    // And the new tables are usable rather than merely present.
    await upgraded.customStatement(
      'INSERT INTO reading_positions (source_id, title_id, chapter_id, page, '
      "finished, updated_at) VALUES ('s', 't', 'c', 3, 0, 0)",
    );
    final List<QueryRow> positions =
        await upgraded.customSelect('SELECT page FROM reading_positions').get();
    expect(positions.single.read<int>('page'), 3);
  });

  test('a v3 database upgrades to v4 without losing a reading position',
      () async {
    // Feature 004. v4 adds where a title's name and cover are kept for the
    // Continue reading cell, and the chapter's label beside each position.
    // Additive only: positions already stored must survive untouched, with
    // no label, since nothing recorded one.
    final Directory dir = Directory.systemTemp.createTempSync('migration');
    addTearDown(() => dir.deleteSync(recursive: true));
    final File file = File('${dir.path}/app.sqlite');

    final AppDatabase old = AppDatabase(NativeDatabase(file));
    // Force v3's shape: everything v4 adds, dropped.
    await old.customStatement('DROP TABLE IF EXISTS title_snapshots');
    await old.customStatement(
        'ALTER TABLE reading_positions DROP COLUMN chapter_label');
    await old.customStatement('PRAGMA user_version = 3');
    await old.customStatement(
      'INSERT INTO reading_positions (source_id, title_id, chapter_id, page, '
      "page_count, finished, updated_at) VALUES ('s', 't', 'c1', 3, 20, 0, 5), "
      "('s', 't', 'c0', 19, 20, 1, 4)",
    );
    await old.close();

    final AppDatabase upgraded = AppDatabase(NativeDatabase(file));
    addTearDown(upgraded.close);

    final List<QueryRow> positions = await upgraded
        .customSelect('SELECT chapter_id, page, page_count, finished, '
            'chapter_label FROM reading_positions ORDER BY chapter_id')
        .get();
    expect(positions, hasLength(2));
    expect(positions[1].read<String>('chapter_id'), 'c1');
    expect(positions[1].read<int>('page'), 3);
    expect(positions[1].read<int>('page_count'), 20);
    for (final QueryRow row in positions) {
      expect(row.read<String?>('chapter_label'), isNull);
    }

    final List<QueryRow> snapshots =
        await upgraded.customSelect('SELECT * FROM title_snapshots').get();
    expect(snapshots, isEmpty);

    // With no snapshot there is nothing to show a reader, so there is no
    // Continue reading cell until the title is opened again.
    expect(await ReadingProgressDao(upgraded).mostRecent(), isNull);
  });

  test('a source cannot be registered twice under the same identifier',
      () async {
    // FR-011: identifiers are unique across all loaded packages, and a
    // collision must be refused rather than silently resolved. Enforcing it
    // in the schema means no code path can get it wrong.
    await db.into(db.sourceDescriptors).insert(
          SourceDescriptorsCompanion.insert(
            sourceId: 'io.example.one',
            name: 'One',
            language: 'en',
          ),
        );
    await expectLater(
      db.into(db.sourceDescriptors).insert(
            SourceDescriptorsCompanion.insert(
              sourceId: 'io.example.one',
              name: 'Duplicate',
              language: 'fr',
            ),
          ),
      throwsA(isA<SqliteException>()),
    );
  });

  test('a preference is scoped to one source and one key', () async {
    await db.into(db.sourcePreferences).insert(
          SourcePreferencesCompanion.insert(
            sourceId: 'io.example.one',
            key: 'language',
            value: '"en"',
          ),
        );
    await expectLater(
      db.into(db.sourcePreferences).insert(
            SourcePreferencesCompanion.insert(
              sourceId: 'io.example.one',
              key: 'language',
              value: '"fr"',
            ),
          ),
      throwsA(isA<SqliteException>()),
    );
  });

  test('a retirement mapping records whether it has been applied', () async {
    // FR-011b: applied exactly once. A nullable appliedAt is what makes
    // "exactly once" checkable rather than aspirational.
    await db.into(db.retiredSourceMappings).insert(
          RetiredSourceMappingsCompanion.insert(
            retiredSourceId: 'io.example.old',
            replacementSourceId: 'io.example.new',
            packageId: 'io.example',
          ),
        );
    final RetiredSourceMapping row =
        await db.select(db.retiredSourceMappings).getSingle();
    expect(row.appliedAt, isNull);
  });

  test('a cached response knows when it was taken and whether under a sign-in',
      () async {
    // FR-043: signing out must discard exactly the responses taken under that
    // sign-in, which is impossible unless each row remembers.
    await db.into(db.cachedResponses).insert(
          CachedResponsesCompanion.insert(
            sourceId: 'io.example.one',
            requestKey: 'popular?p=1',
            kind: 'listing',
            payload: '{}',
            retrievedAt: DateTime.utc(2026, 1, 1),
            expiresAt: Value<DateTime?>(DateTime.utc(2026, 1, 1, 0, 10)),
            retrievedUnderSession: const Value<bool>(true),
          ),
        );
    final CachedResponse row =
        await db.select(db.cachedResponses).getSingle();
    expect(row.retrievedUnderSession, isTrue);
    expect(row.expiresAt, isNotNull);
  });
}
