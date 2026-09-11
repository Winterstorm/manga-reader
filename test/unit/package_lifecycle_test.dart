/// Loading, unloading and reloading a package (FR-010, FR-011, FR-012a,
/// FR-012c).
library;

import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/data/cache/response_cache.dart';
import 'package:manga_reader/data/http/host_http_client.dart';
import 'package:manga_reader/data/http/rate_limiter.dart';
import 'package:manga_reader/data/persistence/database.dart';
import 'package:manga_reader/data/persistence/source_preference_dao.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/paged_result.dart';
import 'package:manga_reader/domain/model/source_result.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/domain/repository/source_repository.dart';
import 'package:manga_reader/engine/hostapi/host_api.dart';
import 'package:manga_reader/engine/package/manifest.dart';
import 'package:manga_reader/engine/package/package_loader.dart';
import 'package:manga_reader/engine/runtime/capability_log.dart';

import '../fixtures/fixture_adapter.dart';

class _DirectoryBundle implements PackageBundle {
  _DirectoryBundle(this.root, {String? manifestOverride})
      : manifestJson = manifestOverride ??
            File('$root/manifest.json').readAsStringSync();

  final String root;

  @override
  final String manifestJson;

  @override
  Future<String> readFile(String path) async =>
      File('$root/$path').readAsStringSync();
}

void main() {
  late AppDatabase db;
  late PackageLoader loader;
  late FixtureAdapter adapter;

  setUp(() {
    RateLimiter.resetAll();
    db = AppDatabase(NativeDatabase.memory());
    adapter = FixtureAdapter(<String, String>{
      '/popular': 'reference_listing_p1.json',
      '/latest': 'reference_listing_p1.json',
    });
    loader = PackageLoader(
      log: CapabilityLog(db),
      hostApi: (SourceId source, String packageId) => HostApi(
        source: source,
        packageId: packageId,
        http: HostHttpClient(
          dio: Dio()..httpClientAdapter = adapter,
          limiter: RateLimiter(),
          cache: ResponseCache(db),
        ),
        preferences: SourcePreferenceStore(db),
        log: CapabilityLog(db),
      ),
    );
  });
  tearDown(() => db.close());

  _DirectoryBundle reference({String? manifestOverride}) => _DirectoryBundle(
        'test/fixtures/extensions/reference',
        manifestOverride: manifestOverride,
      );

  test('a package declaring two sources registers both', () async {
    final LoadOutcome outcome = await loader.load(reference());
    final LoadedPackage package = outcome as LoadedPackage;
    expect(package.sources, hasLength(2));
    expect(package.sources.keys.map((SourceId i) => i.value),
        containsAll(<String>['io.example.reference.en',
                             'io.example.reference.ptbr']));
  });

  test('no engine starts until a source is actually used (FR-012c)', () async {
    // A package declaring two hundred sources must not cost two hundred
    // runtimes at install time. This is the assertion that keeps that true.
    final LoadedPackage package = await loader.load(reference()) as LoadedPackage;
    expect(package.sources.values.every((LoadedSource s) => !s.isStarted),
        isTrue);

    final LoadedSource en =
        package.sources[const SourceId('io.example.reference.en')]!;
    await en.repository();

    expect(en.isStarted, isTrue);
    expect(
      package.sources[const SourceId('io.example.reference.ptbr')]!.isStarted,
      isFalse,
      reason: 'using one source started the other as well',
    );
  });

  test('a started source serves content through the contract', () async {
    final LoadedPackage package = await loader.load(reference()) as LoadedPackage;
    final SourceRepository source = await package
        .sources[const SourceId('io.example.reference.en')]!
        .repository();
    final SourceResult<PagedResult<Title>> result = await source.popular();
    expect(result, isA<Ok<PagedResult<Title>>>());
    expect((result as Ok<PagedResult<Title>>).value.items, isNotEmpty);
  });

  test('unloading stops the engines and forgets the package', () async {
    final LoadedPackage package = await loader.load(reference()) as LoadedPackage;
    await package.sources.values.first.repository();
    await loader.unload('io.example.reference');
    expect(loader.byId('io.example.reference'), isNull);
    expect(package.sources.values.every((LoadedSource s) => !s.isStarted),
        isTrue);
  });

  test('preferences survive an unload and a reload', () async {
    // Unloading is not the same as the user being done with a source, so a
    // reload must not lose the language they picked.
    const SourceId en = SourceId('io.example.reference.en');
    final SourcePreferenceStore prefs = SourcePreferenceStore(db);
    await loader.load(reference());
    await prefs.set(en, 'resultsPerPage', '10');

    await loader.unload('io.example.reference');
    await loader.load(reference());

    expect(await prefs.get(en, 'resultsPerPage'), '10');
  });

  test('a second package claiming a taken identifier is refused', () async {
    await loader.load(reference());
    final LoadOutcome second = await loader.load(reference());
    expect(second, isA<LoadRefused>(),
        reason: 'a collision must be refused, never silently resolved');
  });

  test('an identifier taken elsewhere is refused before anything registers',
      () async {
    final LoadOutcome outcome = await loader.load(
      reference(),
      takenSourceIds: <SourceId>{const SourceId('io.example.reference.ptbr')},
    );
    expect(outcome, isA<LoadRefused>());
    expect(loader.byId('io.example.reference'), isNull,
        reason: 'the first source registered before the collision was found');
  });

  test('a package requiring a newer host API never runs its code', () async {
    final String manifest = File(
            'test/fixtures/extensions/reference/manifest.json')
        .readAsStringSync()
        .replaceAll('"requiredHostApi": "1.0.0"', '"requiredHostApi": "9.0.0"');
    final LoadOutcome outcome =
        await loader.load(reference(manifestOverride: manifest));
    expect(outcome, isA<LoadRefused>());
    expect((outcome as LoadRefused).error, isA<HostApiTooNew>());
  });

  test('declared preferences are exposed as data for the interface to draw',
      () async {
    // FR-016: the app renders a source's settings without knowing anything
    // about the extension's internals.
    final LoadedPackage package = await loader.load(reference()) as LoadedPackage;
    final SourceRepository source = await package
        .sources[const SourceId('io.example.reference.en')]!
        .repository();
    expect(source.supportedFilters, hasLength(1));
    expect(source.supportedFilters.single.label, 'Results per page');
    expect(source.supportedFilters.single.options, <String>['3', '10']);
  });
}
