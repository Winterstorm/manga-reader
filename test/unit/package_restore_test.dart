/// Installed packages come back on the next launch.
///
/// This is the step that was missing between features 001 and 002, and
/// it went missing in the way gaps between features usually do: 001
/// built the loader, tested it thoroughly and recorded every install in
/// the database; 002 drew the screens; and nothing owned the sentence
/// "and then, at start-up, load them". An extension installed on Monday
/// was gone on Tuesday and no test failed, because no test was about
/// the boundary.
library;

import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/data/cache/response_cache.dart';
import 'package:manga_reader/data/http/host_http_client.dart';
import 'package:manga_reader/data/http/rate_limiter.dart';
import 'package:manga_reader/data/persistence/database.dart';
import 'package:manga_reader/data/persistence/source_preference_dao.dart';
import 'package:manga_reader/data/source/installed_packages.dart';
import 'package:manga_reader/data/source/registry/source_registry.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/engine/hostapi/host_api.dart';
import 'package:manga_reader/engine/package/package_loader.dart';
import 'package:manga_reader/engine/runtime/capability_log.dart';

import '../fixtures/fake_source.dart';
import '../fixtures/fixture_adapter.dart';

void main() {
  late AppDatabase db;
  late SourceRegistry registry;
  late Directory root;
  late PackageRestorer restorer;

  /// Copies the reference extension in as if it had been installed.
  void install(String packageId) {
    final Directory dir = Directory('${root.path}/$packageId')
      ..createSync(recursive: true);
    for (final FileSystemEntity entity
        in Directory('test/fixtures/extensions/reference').listSync()) {
      if (entity is File) {
        entity.copySync('${dir.path}/${entity.uri.pathSegments.last}');
      }
    }
  }

  Future<void> record(String packageId, {String state = 'loaded'}) =>
      db.into(db.installedPackages).insert(InstalledPackagesCompanion.insert(
            packageId: packageId,
            name: 'Reference',
            version: '1.0.0',
            requiredHostApi: '1.0.0',
            state: Value<String>(state),
          ));

  setUp(() {
    RateLimiter.resetAll();
    db = AppDatabase(NativeDatabase.memory());
    registry = SourceRegistry();
    root = Directory.systemTemp.createTempSync('packages');
    final HostHttpClient client = HostHttpClient(
      dio: Dio()
        ..httpClientAdapter = FixtureAdapter(<String, String>{
          '/popular': 'reference_listing_p1.json',
        }),
      limiter: const RateLimiter(),
      cache: ResponseCache(db),
    );
    restorer = PackageRestorer(
      database: db,
      registry: registry,
      root: root,
      loader: PackageLoader(
        log: CapabilityLog(db),
        hostApi: (SourceId source, String packageId) => HostApi(
          source: source,
          packageId: packageId,
          http: client,
          preferences: SourcePreferenceStore(db),
          log: CapabilityLog(db),
        ),
      ),
    );
  });
  tearDown(() async {
    await db.close();
    root.deleteSync(recursive: true);
  });

  test('an installed package is registered again on the next launch',
      () async {
    install('io.example.reference');
    await record('io.example.reference');

    final List<RestoreOutcome> outcomes = await restorer.restoreAll();

    expect(outcomes.single, isA<Restored>());
    expect(registry.all.map((RegisteredSource s) => s.id.value),
        containsAll(<String>[
          'io.example.reference.en',
          'io.example.reference.ptbr',
        ]));
  });

  test('no engine starts just because a package was restored', () async {
    // FR-012c on the start-up path. A hundred installed extensions must
    // cost a hundred map entries at launch, not a hundred QuickJS
    // runtimes — and the only moment that can go wrong is this one.
    install('io.example.reference');
    await record('io.example.reference');

    final Stopwatch clock = Stopwatch()..start();
    await restorer.restoreAll();
    clock.stop();

    // Starting two runtimes and evaluating their entry points would not
    // fit in this, on any machine.
    expect(clock.elapsedMilliseconds, lessThan(200));
    // And the filters a sleeping source reports are empty rather than
    // guessed from its manifest, which would offer the reader a filter
    // the extension might not implement.
    final RegisteredSource source =
        registry.byId(const SourceId('io.example.reference.en'))!;
    expect(source.repository.supportedFilters, isEmpty);
  });

  test('a package whose files are gone is recorded, not dropped silently',
      () async {
    // The restore-onto-a-new-device case. The row survives with its
    // reason, so the settings screen can say what happened instead of
    // the source simply being absent.
    await record('io.example.missing');

    final List<RestoreOutcome> outcomes = await restorer.restoreAll();

    expect(outcomes.single, isA<RestoreFailed>());
    expect((outcomes.single as RestoreFailed).reason,
        contains('no longer on this device'));

    final InstalledPackage row =
        await (db.select(db.installedPackages)).getSingle();
    expect(row.state, 'refused');
    expect(row.refusalReason, isNotNull);
  });

  test('one broken package does not stop the others loading', () async {
    // A start-up path that gives up on the first failure is a start-up
    // path where one bad extension costs the reader all of them.
    install('io.example.good');
    await record('io.example.good');
    await record('io.example.gone');

    final List<RestoreOutcome> outcomes = await restorer.restoreAll();

    expect(outcomes.whereType<Restored>(), hasLength(1));
    expect(outcomes.whereType<RestoreFailed>(), hasLength(1));
    expect(registry.all, isNotEmpty);
  });

  test('a package already unloaded is left alone', () async {
    install('io.example.reference');
    await record('io.example.reference', state: 'unloaded');

    expect(await restorer.restoreAll(), isEmpty);
    expect(registry.all, isEmpty);
  });

  test('a source id already taken is refused rather than overwriting',
      () async {
    // FR-011. The built-in source claims its identifier first, and a
    // package arriving later with the same one must lose.
    registry.register(RegisteredSource(
      repository: FakeSource(id: const SourceId('io.example.reference.en')),
      isBuiltIn: false,
      isEnabled: true,
      isAdult: false,
    ));
    install('io.example.reference');
    await record('io.example.reference');

    final List<RestoreOutcome> outcomes = await restorer.restoreAll();

    expect(outcomes.single, isA<RestoreFailed>());
    expect(
      registry.byId(const SourceId('io.example.reference.en'))!.repository,
      isA<FakeSource>(),
      reason: 'The later package took over an identifier already in use.',
    );
  });

  test('a bundled package installs once and is not reinstated', () async {
    // Settled decision 5 through the ordinary path: the source that
    // ships in the binary is installed like any other, which is what
    // makes the extension format proved by the app's own default
    // rather than by a fixture.
    Future<String> asset(String file) async =>
        File('test/fixtures/extensions/reference/$file').readAsStringSync();

    expect(
      await restorer.installBundled(
        packageId: 'io.example.bundled',
        files: const <String>['manifest.json', 'main.js'],
        readAsset: asset,
      ),
      isTrue,
    );
    await restorer.restoreAll();
    expect(registry.all, isNotEmpty);

    // A reader who removes it should not find it back tomorrow, so a
    // second call must not record a second install.
    expect(
      await restorer.installBundled(
        packageId: 'io.example.bundled',
        files: const <String>['manifest.json', 'main.js'],
        readAsset: asset,
      ),
      isFalse,
    );
  });

  test('the settings a source declares survive the restart', () async {
    install('io.example.reference');
    await record('io.example.reference');
    await restorer.restoreAll();

    final RegisteredSource source =
        registry.byId(const SourceId('io.example.reference.en'))!;
    // Whatever the reference extension declares, it has to arrive as
    // data the settings screen can draw without running anything.
    expect(source.declaredSettings, isNotNull);
    expect(source.packageId, 'io.example.reference');
  });
}
