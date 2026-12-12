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
import 'package:manga_reader/data/persistence/reading_progress_dao.dart';
import 'package:manga_reader/domain/model/reading.dart';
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

  group('reading joins the export', () {
    test('positions and preferences are exported', () async {
      final ReadingProgressDao dao = ReadingProgressDao(source);
      const SourceId example = SourceId('io.example');
      final TitleId title = TitleId(example, 't1');
      await dao.recordPage(ChapterId(title, 'c1'), page: 7, pageCount: 20);
      await dao.setPreference(title, direction: ReadingDirection.leftToRight);

      final Map<String, Object?> backup = await SourceLayerBackup(source).export();
      final List<Object?> positions =
          backup['readingPositions']! as List<Object?>;
      expect(positions, hasLength(1));
      expect((positions.single as Map<String, Object?>)['page'], 7);
      expect(backup['readingPreferences'], hasLength(1));
    });

    test('a backup written before reading existed still restores', () async {
      // Version 1 files have none of these sections. Refusing them would
      // punish a reader for having backed up early.
      await SourceLayerBackup(source).restoreReading(<String, Object?>{
        'version': 1,
        'packages': <Object?>[],
        'sources': <Object?>[],
        'preferences': <String, Object?>{},
      });
      // Nothing thrown, and nothing invented.
      final List<QueryRow> rows =
          await source.customSelect('SELECT * FROM reading_positions').get();
      expect(rows, isEmpty);
    });

    test('a restored position comes back intact', () async {
      await SourceLayerBackup(source).restoreReading(<String, Object?>{
        'readingPositions': <Object?>[
          <String, Object?>{
            'sourceId': 'io.example',
            'titleId': 't1',
            'chapterId': 'c9',
            'page': 12,
            'pageCount': 30,
            'finished': true,
            'updatedAt': '2026-09-11T12:00:00.000Z',
          },
        ],
      });

      final ReadingPosition restored = (await ReadingProgressDao(source)
          .positionFor(ChapterId(
              TitleId(const SourceId('io.example'), 't1'), 'c9')))!;
      expect(restored.page, 12);
      expect(restored.finished, isTrue);
    });
  });

  group('Continue reading joins the export (feature 004)', () {
    test('snapshots and chapter labels survive a round trip', () async {
      final ReadingProgressDao dao = ReadingProgressDao(source);
      final TitleId title = TitleId(const SourceId('io.example'), 't1');
      await dao.recordTitle(title, name: 'Tideglass Harbour', coverRef: 'c');
      await dao.recordPage(ChapterId(title, 'c1'),
          page: 3, pageCount: 20, chapterLabel: 'Chapter 1');
      await dao.recordNext(ChapterId(title, 'c2'), label: 'Chapter 2');

      final Map<String, Object?> backup =
          jsonDecode(jsonEncode(await SourceLayerBackup(source).export()))
              as Map<String, Object?>;
      expect(backup['version'], 3);

      final AppDatabase fresh = AppDatabase(NativeDatabase.memory());
      addTearDown(fresh.close);
      await SourceLayerBackup(fresh).restoreReading(backup);

      final (ReadingPosition, TitleSnapshot)? recent =
          await ReadingProgressDao(fresh).mostRecent();
      expect(recent!.$1.chapterLabel, 'Chapter 1');
      expect(recent.$2.name, 'Tideglass Harbour');
      expect(recent.$2.coverRef, 'c');
      expect(recent.$2.nextChapter, ChapterId(title, 'c2'));
      expect(recent.$2.nextChapterLabel, 'Chapter 2');
    });

    test('a version-2 backup, without either, still restores', () async {
      await SourceLayerBackup(source).restoreReading(<String, Object?>{
        'version': 2,
        'readingPositions': <Object?>[
          <String, Object?>{
            'sourceId': 'io.example',
            'titleId': 't1',
            'chapterId': 'c9',
            'page': 12,
            'pageCount': 30,
            'finished': false,
            'updatedAt': '2026-09-11T12:00:00.000Z',
          },
        ],
      });
      final ReadingPosition restored = (await ReadingProgressDao(source)
          .positionFor(ChapterId(
              TitleId(const SourceId('io.example'), 't1'), 'c9')))!;
      expect(restored.page, 12);
      expect(restored.chapterLabel, isNull);
    });
  });
}
