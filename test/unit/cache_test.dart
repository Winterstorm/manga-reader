/// Response cache behaviour (FR-038 to FR-043).
///
/// The expiry numbers here are not decoration: they were vague prose in the
/// specification until clarification A1 pinned them down, precisely so this
/// file could assert something instead of nodding along.
library;

import 'package:clock/clock.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/data/cache/response_cache.dart';
import 'package:manga_reader/data/persistence/database.dart';
import 'package:manga_reader/domain/model/identifiers.dart';

const SourceId sourceA = SourceId('io.example.a');
const SourceId sourceB = SourceId('io.example.b');

void main() {
  late AppDatabase db;
  late ResponseCache cache;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    cache = ResponseCache(db);
  });
  tearDown(() => db.close());

  group('expiry is fixed per kind', () {
    test('the declared lifetimes are exactly what A1 settled', () {
      expect(ResponseCache.lifetimeOf(CacheKind.listing),
          const Duration(minutes: 10));
      expect(ResponseCache.lifetimeOf(CacheKind.search),
          const Duration(minutes: 10));
      expect(ResponseCache.lifetimeOf(CacheKind.chapters),
          const Duration(hours: 1));
      expect(ResponseCache.lifetimeOf(CacheKind.details),
          const Duration(hours: 24));
      expect(ResponseCache.lifetimeOf(CacheKind.cover), isNull,
          reason: 'covers do not expire');
    });

    test('a listing is served before 10 minutes and stale after', () async {
      final DateTime t0 = DateTime.utc(2026, 1, 1, 12);
      await withClock(Clock.fixed(t0), () async {
        await cache.put(sourceA, 'popular?p=1', CacheKind.listing, '{"a":1}');
      });

      await withClock(Clock.fixed(t0.add(const Duration(minutes: 9))),
          () async {
        final CacheEntry? hit = await cache.get(sourceA, 'popular?p=1');
        expect(hit, isNotNull);
        expect(hit!.isStale, isFalse);
      });

      await withClock(Clock.fixed(t0.add(const Duration(minutes: 11))),
          () async {
        final CacheEntry? hit = await cache.get(sourceA, 'popular?p=1');
        // Still returned, because offline it is better than a blank screen —
        // but marked, so the user is told rather than misled (FR-040).
        expect(hit, isNotNull);
        expect(hit!.isStale, isTrue);
      });
    });

    test('a cover never becomes stale', () async {
      final DateTime t0 = DateTime.utc(2026, 1, 1);
      await withClock(Clock.fixed(t0), () async {
        await cache.put(sourceA, 'cover/1', CacheKind.cover, 'bytes-ref');
      });
      await withClock(Clock.fixed(t0.add(const Duration(days: 400))),
          () async {
        final CacheEntry? hit = await cache.get(sourceA, 'cover/1');
        expect(hit!.isStale, isFalse);
      });
    });
  });

  group('a source may shorten its lifetimes but never lengthen them', () {
    test('a shorter declaration is honoured', () async {
      cache.declareLifetime(
          sourceA, CacheKind.listing, const Duration(minutes: 2));
      expect(cache.effectiveLifetime(sourceA, CacheKind.listing),
          const Duration(minutes: 2));
    });

    test('a longer declaration is refused and the default stands', () async {
      cache.declareLifetime(
          sourceA, CacheKind.listing, const Duration(hours: 5));
      expect(cache.effectiveLifetime(sourceA, CacheKind.listing),
          const Duration(minutes: 10),
          reason: 'a source must not be able to keep stale data alive longer');
    });
  });

  test('an explicit refresh bypasses and replaces the entry (FR-038a)',
      () async {
    final DateTime t0 = DateTime.utc(2026, 1, 1, 12);
    await withClock(Clock.fixed(t0), () async {
      await cache.put(sourceA, 'chapters/x', CacheKind.chapters, 'old');
      // One minute later, well inside the hour, the user pulls to refresh.
      await withClock(Clock.fixed(t0.add(const Duration(minutes: 1))),
          () async {
        expect(await cache.shouldFetch(sourceA, 'chapters/x'), isFalse);
        expect(
          await cache.shouldFetch(sourceA, 'chapters/x', refresh: true),
          isTrue,
        );
        await cache.put(sourceA, 'chapters/x', CacheKind.chapters, 'new');
        final CacheEntry? hit = await cache.get(sourceA, 'chapters/x');
        expect(hit!.payload, 'new');
      });
    });
  });

  test('a fresh hit means no fetch, so it costs no rate budget (FR-039)',
      () async {
    await cache.put(sourceA, 'popular?p=1', CacheKind.listing, '{}');
    expect(await cache.shouldFetch(sourceA, 'popular?p=1'), isFalse);
  });

  group('eviction', () {
    test('the cache stays under its ceiling, dropping least-recently-used',
        () async {
      final ResponseCache small = ResponseCache(db, maxBytes: 300);
      for (int i = 0; i < 10; i++) {
        await small.put(sourceA, 'key-$i', CacheKind.listing, 'x' * 100);
      }
      expect(await small.sizeInBytes(), lessThanOrEqualTo(300));
      // The oldest went first; the newest survived.
      expect(await small.get(sourceA, 'key-0'), isNull);
      expect(await small.get(sourceA, 'key-9'), isNotNull);
    });
  });

  group('discarding', () {
    test('removing a package discards its sources cached responses (FR-043)',
        () async {
      await cache.put(sourceA, 'k', CacheKind.listing, 'a');
      await cache.put(sourceB, 'k', CacheKind.listing, 'b');
      await cache.clearSource(sourceA);
      expect(await cache.get(sourceA, 'k'), isNull);
      expect(await cache.get(sourceB, 'k'), isNotNull,
          reason: 'clearing one source must not touch another');
    });

    test('signing out discards exactly what was taken under that sign-in',
        () async {
      await cache.put(sourceA, 'public', CacheKind.listing, 'a');
      await cache.put(sourceA, 'private', CacheKind.listing, 'b',
          underSession: true);
      await cache.clearSessionScoped(sourceA);
      expect(await cache.get(sourceA, 'public'), isNotNull);
      expect(await cache.get(sourceA, 'private'), isNull);
    });
  });
}
