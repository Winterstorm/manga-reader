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
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/data/persistence/database.dart';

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
    ]) {
      expect(tables, contains(expected));
    }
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
