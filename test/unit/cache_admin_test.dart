/// Cache administration (FR-041).
///
/// This exists because `/speckit-analyze` found that FR-041 — the user can
/// see how much space the cache uses and clear it — had no owner at all.
/// The screen belongs to the later UI feature; these operations are what it
/// will call, and they are this feature's obligation.
library;

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/data/cache/cache_admin.dart';
import 'package:manga_reader/data/cache/response_cache.dart';
import 'package:manga_reader/data/persistence/database.dart';
import 'package:manga_reader/domain/model/identifiers.dart';

const SourceId sourceA = SourceId('io.example.a');
const SourceId sourceB = SourceId('io.example.b');

void main() {
  late AppDatabase db;
  late ResponseCache cache;
  late CacheAdmin admin;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    cache = ResponseCache(db);
    admin = CacheAdmin(db, cache);
  });
  tearDown(() => db.close());

  test('usage is reported per source and in total', () async {
    await cache.put(sourceA, 'k1', CacheKind.listing, 'x' * 100);
    await cache.put(sourceA, 'k2', CacheKind.details, 'x' * 50);
    await cache.put(sourceB, 'k1', CacheKind.listing, 'x' * 25);

    final CacheUsage usage = await admin.usage();
    expect(usage.totalBytes, 175);
    expect(usage.bySource[sourceA]?.bytes, 150);
    expect(usage.bySource[sourceA]?.entries, 2);
    expect(usage.bySource[sourceB]?.bytes, 25);
  });

  test('clearing one source leaves the others alone', () async {
    await cache.put(sourceA, 'k', CacheKind.listing, 'a');
    await cache.put(sourceB, 'k', CacheKind.listing, 'b');
    await admin.clearSource(sourceA);
    final CacheUsage usage = await admin.usage();
    expect(usage.bySource.containsKey(sourceA), isFalse);
    expect(usage.bySource.containsKey(sourceB), isTrue);
  });

  test('clearing everything empties the cache', () async {
    await cache.put(sourceA, 'k', CacheKind.listing, 'a');
    await cache.put(sourceB, 'k', CacheKind.listing, 'b');
    await admin.clearAll();
    expect((await admin.usage()).totalBytes, 0);
  });

  test('clearing the cache touches nothing the user would miss', () async {
    // The distinction the user actually cares about: clearing a cache must
    // never look like losing a library. Nothing here writes to any table but
    // cached_responses, and this test fails if that ever stops being true.
    await db.into(db.sourcePreferences).insert(
          SourcePreferencesCompanion.insert(
            sourceId: sourceA.value,
            key: 'language',
            value: '"en"',
          ),
        );
    await db.into(db.installedPackages).insert(
          InstalledPackagesCompanion.insert(
            packageId: 'io.example',
            name: 'Example',
            version: '1.0.0',
            requiredHostApi: '1.0.0',
          ),
        );
    await cache.put(sourceA, 'k', CacheKind.listing, 'a');

    await admin.clearAll();

    expect(await db.select(db.sourcePreferences).get(), hasLength(1));
    expect(await db.select(db.installedPackages).get(), hasLength(1));
  });
}
