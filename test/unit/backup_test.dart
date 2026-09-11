/// What survives moving to a new device, and what must not travel with it
/// (FR-034 to FR-037, SC-011).
library;

import 'dart:convert';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/data/cache/response_cache.dart';
import 'package:manga_reader/data/persistence/backup_contribution.dart';
import 'package:manga_reader/data/persistence/database.dart';
import 'package:manga_reader/data/persistence/source_preference_dao.dart';
import 'package:manga_reader/domain/model/identifiers.dart';

const SourceId enSource = SourceId('io.example.pack.en');

Future<void> seed(AppDatabase db, {bool withPackage = true}) async {
  if (withPackage) {
    await db.into(db.installedPackages).insert(
          InstalledPackagesCompanion.insert(
            packageId: 'io.example.pack',
            name: 'Pack',
            version: '1.2.0',
            requiredHostApi: '1.0.0',
            originRepository:
                const Value<String?>('https://repo.example/index.json'),
          ),
        );
  }
  await db.into(db.sourceDescriptors).insert(
        SourceDescriptorsCompanion.insert(
          sourceId: enSource.value,
          name: 'Pack (EN)',
          language: 'en',
          packageId: const Value<String?>('io.example.pack'),
        ),
      );
  await SourcePreferenceStore(db).set(enSource, 'language', 'pt');
}

void main() {
  late AppDatabase source;

  setUp(() async {
    source = AppDatabase(NativeDatabase.memory());
    await seed(source);
  });
  tearDown(() => source.close());

  test('the export carries what a new device needs', () async {
    final Map<String, Object?> backup = await SourceLayerBackup(source).export();
    expect(backup['version'], kSourceBackupVersion);

    final List<Object?> packages = backup['packages']! as List<Object?>;
    final Map<String, Object?> package =
        (packages.single as Map<Object?, Object?>).cast<String, Object?>();
    expect(package['packageId'], 'io.example.pack');
    expect(package['version'], '1.2.0');
    expect(package['originRepository'], 'https://repo.example/index.json',
        reason: 'without the repository the package cannot be found again');

    final Map<String, Object?> prefs =
        (backup['preferences']! as Map<Object?, Object?>)
            .cast<String, Object?>();
    expect((prefs[enSource.value]! as Map<Object?, Object?>)['language'], 'pt');
  });

  test('no secret and no cached answer is ever in the file', () async {
    // A backup travels: emailed to oneself, left in downloads, synced to a
    // drive. A format that carries secrets turns each of those into a leak.
    await ResponseCache(source)
        .put(enSource, 'popular', CacheKind.listing, '{"secret":"cached"}');

    final String encoded =
        jsonEncode(await SourceLayerBackup(source).export());

    expect(encoded, isNot(contains('cached')));
    expect(encoded.toLowerCase(), isNot(contains('token')));
    expect(encoded.toLowerCase(), isNot(contains('password')));
    expect(encoded.toLowerCase(), isNot(contains('cookie')));
  });

  test('restoring on a fresh device reproduces the configuration (SC-011)',
      () async {
    final Map<String, Object?> backup = await SourceLayerBackup(source).export();

    final AppDatabase fresh = AppDatabase(NativeDatabase.memory());
    addTearDown(fresh.close);
    // The new device has the package installed and the source registered,
    // as it would after reinstalling from the repository the backup names.
    await seed(fresh);
    await SourcePreferenceStore(fresh).clear(enSource);

    final RestoreReport report = await SourceLayerBackup(fresh).import(backup);

    expect(report.isComplete, isTrue);
    expect(report.preferencesRestored, 1);
    expect(await SourcePreferenceStore(fresh).get(enSource, 'language'), 'pt');
  });

  test('a restore completes even when a package cannot be obtained (FR-036)',
      () async {
    final Map<String, Object?> backup = await SourceLayerBackup(source).export();

    final AppDatabase fresh = AppDatabase(NativeDatabase.memory());
    addTearDown(fresh.close);
    await seed(fresh, withPackage: false); // the package is gone

    final RestoreReport report = await SourceLayerBackup(fresh).import(backup);

    expect(report.missingPackages, <String>['io.example.pack'],
        reason: 'the user must be told which sources are waiting');
    expect(report.restoredSources.single.available, isFalse);
    // Settings survive anyway, so reinstalling brings the source back whole
    // rather than back to defaults.
    expect(await SourcePreferenceStore(fresh).get(enSource, 'language'), 'pt');
  });

  test('a backup from a newer app is refused rather than half-read',
      () async {
    final AppDatabase fresh = AppDatabase(NativeDatabase.memory());
    addTearDown(fresh.close);
    expect(
      () => SourceLayerBackup(fresh)
          .import(<String, Object?>{'version': kSourceBackupVersion + 1}),
      throwsA(isA<FormatException>()),
    );
  });

  test('an export survives a round trip through JSON unchanged', () async {
    // The format has to be a file, not an object graph, or none of the
    // above is true of what actually gets written.
    final Map<String, Object?> before =
        await SourceLayerBackup(source).export();
    final Map<String, Object?> after =
        jsonDecode(jsonEncode(before)) as Map<String, Object?>;
    expect(jsonEncode(after), jsonEncode(before));
  });
}
