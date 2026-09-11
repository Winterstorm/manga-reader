/// What the user is told before a package disappears (FR-012b, FR-043), and
/// what stays hidden until they ask for it (FR-009a to FR-009c).
library;

import 'dart:io';

// drift's isNull/isNotNull collide with the matchers of the same name.
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/data/cache/response_cache.dart';
import 'package:manga_reader/data/persistence/database.dart';
import 'package:manga_reader/data/persistence/source_preference_dao.dart';
import 'package:manga_reader/data/source/registry/content_visibility.dart';
import 'package:manga_reader/data/source/registry/removal_impact.dart';
import 'package:manga_reader/domain/model/identifiers.dart';

const SourceId enSource = SourceId('io.example.pack.en');
const SourceId ptSource = SourceId('io.example.pack.pt');

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.into(db.installedPackages).insert(
          InstalledPackagesCompanion.insert(
            packageId: 'io.example.pack',
            name: 'Pack',
            version: '1.0.0',
            requiredHostApi: '1.0.0',
          ),
        );
    for (final (SourceId id, String name) in <(SourceId, String)>[
      (enSource, 'Pack (EN)'),
      (ptSource, 'Pack (PT)'),
    ]) {
      await db.into(db.sourceDescriptors).insert(
            SourceDescriptorsCompanion.insert(
              sourceId: id.value,
              name: name,
              language: 'en',
              packageId: const Value<String?>('io.example.pack'),
            ),
          );
    }
  });
  tearDown(() => db.close());

  group('removal impact', () {
    test('names every source the package provides', () async {
      final RemovalImpact impact =
          await RemovalImpactReporter(db).forPackage('io.example.pack');
      expect(impact.sources, hasLength(2));
      expect(impact.sources.map((AffectedSource s) => s.name),
          containsAll(<String>['Pack (EN)', 'Pack (PT)']));
    });

    test('reports which sources would lose settings', () async {
      await SourcePreferenceStore(db).set(enSource, 'language', 'en');
      final RemovalImpact impact =
          await RemovalImpactReporter(db).forPackage('io.example.pack');
      final AffectedSource en =
          impact.sources.firstWhere((AffectedSource s) => s.id == enSource);
      final AffectedSource pt =
          impact.sources.firstWhere((AffectedSource s) => s.id == ptSource);
      expect(en.hasPreferences, isTrue);
      expect(pt.hasPreferences, isFalse);
      expect(impact.isSignificant, isTrue);
    });

    test('counts cached entries so the user knows what is being discarded',
        () async {
      final ResponseCache cache = ResponseCache(db);
      await cache.put(enSource, 'a', CacheKind.listing, '{}');
      await cache.put(enSource, 'b', CacheKind.listing, '{}');
      final RemovalImpact impact =
          await RemovalImpactReporter(db).forPackage('io.example.pack');
      expect(
        impact.sources.firstWhere((AffectedSource s) => s.id == enSource)
            .cachedEntries,
        2,
      );
    });
  });

  group('adult content', () {
    test('is hidden until the user turns it on', () async {
      // A default that reveals and then apologises is the wrong way round.
      final ContentVisibility visibility = ContentVisibility(db);
      expect(await visibility.showAdultSources(), isFalse);
      await visibility.setShowAdultSources(show: true);
      expect(await visibility.showAdultSources(), isTrue);
    });

    test('the choice is remembered, so it is asked once at most', () async {
      final ContentVisibility visibility = ContentVisibility(db);
      await visibility.setShowAdultSources(show: true);
      // A second reader of the same database sees the same answer: nothing
      // re-prompts because nothing forgot.
      expect(await ContentVisibility(db).showAdultSources(), isTrue);
    });
  });

  test('a version 1 database upgrades to version 2 with its data intact',
      () async {
    // Principle IX, exercised for real: a database written by the previous
    // version is opened by this one and must arrive complete. An in-memory
    // database cannot test this, because each connection starts empty.
    final Directory dir = Directory.systemTemp.createTempSync('mr_migrate');
    final File file = File(p.join(dir.path, 'v1.sqlite'));
    addTearDown(() => dir.deleteSync(recursive: true));

    // A database as version 1 left it: the v1 tables, no app_settings, and
    // a row a user would care about losing.
    final sqlite.Database raw = sqlite.sqlite3.open(file.path);
    raw
      ..execute('CREATE TABLE source_preferences (source_id TEXT NOT NULL, '
          'key TEXT NOT NULL, value TEXT NOT NULL, '
          'PRIMARY KEY (source_id, key))')
      ..execute('INSERT INTO source_preferences VALUES '
          '(?, ?, ?)', <Object?>[
        'io.example.pack.en',
        'language',
        '"en"',
      ])
      ..execute('PRAGMA user_version = 1')
      ..close();

    final AppDatabase upgraded = AppDatabase(NativeDatabase(file));
    addTearDown(upgraded.close);

    // The migration ran: what version 2 added exists...
    await ContentVisibility(upgraded).setShowAdultSources(show: true);
    expect(await ContentVisibility(upgraded).showAdultSources(), isTrue);

    // ...and what version 1 held survived it.
    expect(
      await SourcePreferenceStore(upgraded)
          .get(const SourceId('io.example.pack.en'), 'language'),
      'en',
    );
  });
}
