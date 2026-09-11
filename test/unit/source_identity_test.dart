/// Identifiers, renames and the saved data that hangs off them
/// (FR-011, FR-011a to FR-011c, SC-010).
library;

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/data/cache/response_cache.dart';
import 'package:manga_reader/data/persistence/database.dart';
import 'package:manga_reader/data/persistence/source_preference_dao.dart';
import 'package:manga_reader/data/source/registry/retired_source_mapper.dart';
import 'package:manga_reader/data/source/registry/source_identity.dart';
import 'package:manga_reader/domain/model/identifiers.dart';

void main() {
  late AppDatabase db;
  late SourceIdentityRegistry identity;
  late RetiredSourceMapper mapper;
  late SourcePreferenceStore prefs;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    identity = SourceIdentityRegistry(db);
    mapper = RetiredSourceMapper(db);
    prefs = SourcePreferenceStore(db);
  });
  tearDown(() => db.close());

  Future<IdentityOutcome> registerSource(String id,
          {String pkg = 'io.example'}) =>
      identity.register(
        id: SourceId(id),
        name: id,
        language: 'en',
        packageId: pkg,
      );

  group('identity', () {
    test('a source from another package cannot take a held identifier',
        () async {
      await registerSource('io.example.one');
      final IdentityOutcome outcome = await identity.register(
        id: const SourceId('io.example.one'),
        name: 'Impostor',
        language: 'fr',
        packageId: 'io.other',
      );
      expect(outcome, isA<IdentityConflict>());
      expect((outcome as IdentityConflict).heldBy, 'io.example');
    });

    test('the same package re-registering is an update, not a conflict',
        () async {
      // The ordinary case of upgrading a package must not look like an
      // attack, or every update would be refused.
      await registerSource('io.example.one');
      expect(await registerSource('io.example.one'), isA<IdentityAccepted>());
    });

    test('a source whose package is gone stays known but unavailable',
        () async {
      await registerSource('io.example.one');
      await identity.markUnavailable(const SourceId('io.example.one'));
      expect(await identity.isKnown(const SourceId('io.example.one')), isTrue,
          reason: 'deleting the row turns "unavailable" into "never existed"');
      expect(await identity.isAvailable(const SourceId('io.example.one')),
          isFalse);
    });
  });

  group('retirement mappings', () {
    test('a declared rename moves the settings and is recorded as applied',
        () async {
      await registerSource('io.example.new');
      await prefs.set(const SourceId('io.example.old'), 'language', 'pt');
      await mapper.declare('io.example',
          <String, String>{'io.example.old': 'io.example.new'});

      final MappingReport report = await mapper.applyPending();
      expect(report.outcomes['io.example.old'], MappingResult.applied);
      expect(await prefs.get(const SourceId('io.example.new'), 'language'),
          'pt');
      expect(await prefs.get(const SourceId('io.example.old'), 'language'),
          isNull);
    });

    test('applying twice does nothing the second time', () async {
      // FR-011b says exactly once. Applying again would move data that has
      // already moved, on top of whatever is there now.
      await registerSource('io.example.new');
      await prefs.set(const SourceId('io.example.old'), 'k', 'first');
      await mapper.declare('io.example',
          <String, String>{'io.example.old': 'io.example.new'});
      await mapper.applyPending();

      await prefs.set(const SourceId('io.example.new'), 'k', 'changed');
      final MappingReport second = await mapper.applyPending();

      expect(second.outcomes['io.example.old'], MappingResult.alreadyApplied);
      expect(await prefs.get(const SourceId('io.example.new'), 'k'), 'changed',
          reason: 'a second application overwrote newer data');
    });

    test('a chain across several renames resolves to its end', () async {
      await registerSource('io.example.third');
      await prefs.set(const SourceId('io.example.first'), 'k', 'v');
      await mapper.declare('io.example', <String, String>{
        'io.example.first': 'io.example.second',
        'io.example.second': 'io.example.third',
      });
      await mapper.applyPending();
      expect(await prefs.get(const SourceId('io.example.third'), 'k'), 'v');
    });

    test('a cycle is refused and the data is left where it is', () async {
      await prefs.set(const SourceId('io.example.a'), 'k', 'v');
      await mapper.declare('io.example', <String, String>{
        'io.example.a': 'io.example.b',
        'io.example.b': 'io.example.a',
      });
      final MappingReport report = await mapper.applyPending();
      expect(report.outcomes['io.example.a'], MappingResult.cycle);
      expect(await prefs.get(const SourceId('io.example.a'), 'k'), 'v',
          reason: 'orphaned data can be recovered; misplaced data cannot');
    });

    test('a replacement that does not exist is refused, not invented',
        () async {
      await prefs.set(const SourceId('io.example.old'), 'k', 'v');
      await mapper.declare('io.example',
          <String, String>{'io.example.old': 'io.example.ghost'});
      final MappingReport report = await mapper.applyPending();
      expect(
          report.outcomes['io.example.old'], MappingResult.replacementUnknown);
      expect(await prefs.get(const SourceId('io.example.old'), 'k'), 'v');
    });

    test('cached responses are discarded rather than transplanted', () async {
      // A cache entry keyed to one source's request is not meaningful under
      // another source's name.
      await registerSource('io.example.new');
      final ResponseCache cache = ResponseCache(db);
      await cache.put(const SourceId('io.example.old'), 'k',
          CacheKind.listing, '{}');
      await mapper.declare('io.example',
          <String, String>{'io.example.old': 'io.example.new'});
      await mapper.applyPending();
      expect(await cache.get(const SourceId('io.example.old'), 'k'), isNull);
      expect(await cache.get(const SourceId('io.example.new'), 'k'), isNull);
    });

    test('nothing is ever deleted by a refused mapping', () async {
      // SC-010: zero saved references lost. A refusal must leave the world
      // exactly as it found it.
      await prefs.set(const SourceId('io.example.old'), 'k', 'v');
      await mapper.declare('io.example',
          <String, String>{'io.example.old': 'io.example.ghost'});
      await mapper.applyPending();
      await mapper.applyPending();
      final Map<String, Object?> remaining =
          await prefs.all(const SourceId('io.example.old'));
      expect(remaining, hasLength(1));
    });
  });
}
