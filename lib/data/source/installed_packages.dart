/// Bringing installed packages back on every launch.
///
/// This is the step that was missing between features 001 and 002, and
/// it is missing in a way that hides well: feature 001 built the loader,
/// tested it thoroughly, and recorded each install in the database —
/// and nothing ever called it at start-up. An extension installed on
/// Monday was gone on Tuesday, and nothing in either feature's task
/// list owned the gap, so nothing failed.
///
/// Two rules it follows, both from feature 001's own decisions rather
/// than invented here.
///
/// **A package that will not load is recorded, not dropped.** Its row
/// keeps the reason, and the sources it used to provide become
/// unavailable rather than absent — a reader who saved from it sees
/// what happened instead of a hole.
///
/// **No engine starts here.** The loader hands back sources that open a
/// runtime on first use, and start-up must not pay for a package
/// nobody opens today (FR-012c). Registering a hundred sources costs a
/// hundred map entries, not a hundred QuickJS runtimes.
library;

import 'dart:io';

import 'package:drift/drift.dart';

import '../../domain/model/cancellation.dart';
import '../../domain/model/chapter.dart';
import '../../domain/model/identifiers.dart';
import '../../domain/model/page_reference.dart';
import '../../domain/model/paged_result.dart';
import '../../domain/model/search_filter.dart';
import '../../domain/model/source_result.dart';
import '../../domain/model/title.dart';
import '../../domain/repository/source_repository.dart';
import '../../engine/package/manifest.dart';
import '../../engine/package/package_loader.dart';
import '../persistence/database.dart';
import 'registry/source_registry.dart';
import 'registry/source_settings.dart';

/// A package unpacked into a directory on disk.
class DirectoryBundle implements PackageBundle {
  DirectoryBundle(this.root)
      : manifestJson = File('$root/manifest.json').readAsStringSync();

  final String root;

  @override
  final String manifestJson;

  @override
  Future<String> readFile(String path) =>
      File('$root/$path').readAsString();
}

/// What one package's restoration did, so the result can be reported
/// rather than inferred from whether a source appeared.
sealed class RestoreOutcome {
  const RestoreOutcome(this.packageId);

  final String packageId;
}

final class Restored extends RestoreOutcome {
  const Restored(super.packageId, this.sourceIds);

  final List<SourceId> sourceIds;
}

final class RestoreFailed extends RestoreOutcome {
  const RestoreFailed(super.packageId, this.reason);

  /// Phrased for the log and the settings screen, never quoting the
  /// package: a hostile one would otherwise write the sentence
  /// describing its own failure.
  final String reason;
}

class PackageRestorer {
  PackageRestorer({
    required AppDatabase database,
    required PackageLoader loader,
    required SourceRegistry registry,
    required Directory root,
  })  : _db = database,
        _loader = loader,
        _registry = registry,
        _root = root;

  final AppDatabase _db;
  final PackageLoader _loader;
  final SourceRegistry _registry;

  /// Where package directories live, one per package id.
  final Directory _root;

  Directory directoryFor(String packageId) =>
      Directory('${_root.path}/$packageId');

  /// Puts a package that ships inside the app on disk, once, and
  /// records it as installed.
  ///
  /// This is how settled decision 5 — a source embedded and active from
  /// first launch — is met without a second code path. The bundled
  /// source is not special: it is written, loaded, sandboxed and rate
  /// limited exactly like one a reader installs later, which means the
  /// extension format is validated by the app's own default rather
  /// than by a fixture. It is also the reason a bug in the loader
  /// cannot hide: it would take the default source down first.
  ///
  /// [readAsset] is passed in rather than reaching for an asset bundle,
  /// so this layer keeps knowing nothing about how the app packages
  /// itself.
  Future<bool> installBundled({
    required String packageId,
    required List<String> files,
    required Future<String> Function(String file) readAsset,
  }) async {
    final Directory dir = directoryFor(packageId);
    final bool alreadyOnDisk = dir.existsSync();
    if (!alreadyOnDisk) {
      dir.createSync(recursive: true);
      for (final String file in files) {
        File('${dir.path}/$file').writeAsStringSync(await readAsset(file));
      }
    }

    // Recorded even when the files were already there, because the row
    // is what `restoreAll` reads and a reader who refused this package
    // once should not have it reinstated on every launch.
    final InstalledPackage? existing = await (_db.select(_db.installedPackages)
          ..where(($InstalledPackagesTable t) =>
              t.packageId.equals(packageId)))
        .getSingleOrNull();
    if (existing != null) {
      return false;
    }
    await _db.into(_db.installedPackages).insert(
          InstalledPackagesCompanion.insert(
            packageId: packageId,
            name: packageId,
            version: '0.0.0',
            requiredHostApi: '1.0.0',
          ),
        );
    return true;
  }

  /// Loads every package the database says is installed and registers
  /// its sources.
  ///
  /// Never throws. A start-up path that can throw is a start-up path
  /// that can leave the app with no screen at all, and a broken package
  /// is a thing the app has to survive rather than a thing it may die
  /// of.
  Future<List<RestoreOutcome>> restoreAll() async {
    final List<InstalledPackage> rows = await (_db.select(
      _db.installedPackages,
    )..where(($InstalledPackagesTable t) => t.state.equals('loaded')))
        .get();

    final List<RestoreOutcome> outcomes = <RestoreOutcome>[];
    for (final InstalledPackage row in rows) {
      outcomes.add(await _restore(row.packageId));
    }
    return outcomes;
  }

  Future<RestoreOutcome> _restore(String packageId) async {
    final Directory dir = directoryFor(packageId);
    if (!dir.existsSync()) {
      return _refuse(packageId, 'its files are no longer on this device');
    }

    final LoadOutcome outcome;
    try {
      outcome = await _loader.load(
        DirectoryBundle(dir.path),
        takenSourceIds: _registry.all.map((RegisteredSource s) => s.id).toSet(),
      );
    } on Object {
      // Any failure reading or parsing the package. The specific cause
      // is the package's business; what the app owes the reader is that
      // the other packages still load.
      return _refuse(packageId, 'its files could not be read');
    }

    if (outcome is LoadRefused) {
      return _refuse(packageId, _explain(outcome.error));
    }

    final LoadedPackage package = outcome as LoadedPackage;
    final List<SourceId> registered = <SourceId>[];
    for (final MapEntry<SourceId, LoadedSource> entry
        in package.sources.entries) {
      final DeclaredSource declared = entry.value.declaration;
      final bool ok = _registry.register(RegisteredSource(
        // Lazy: asking for the repository is what starts an engine, and
        // this wrapper defers that to the first actual call.
        repository: _DeferredSource(entry.key, entry.value),
        isBuiltIn: false,
        isEnabled: true,
        isAdult: declared.isAdult,
        packageId: packageId,
        // Per source, not per package: two sources from one repository
        // legitimately configure differently.
        declaredSettings:
            SettingDeclaration.allFromManifest(declared.preferences),
      ));
      if (ok) {
        registered.add(entry.key);
      }
    }
    return Restored(packageId, registered);
  }

  Future<RestoreOutcome> _refuse(String packageId, String reason) async {
    await (_db.update(_db.installedPackages)
          ..where(($InstalledPackagesTable t) =>
              t.packageId.equals(packageId)))
        .write(InstalledPackagesCompanion(
      state: const Value<String>('refused'),
      refusalReason: Value<String>(reason),
    ));
    return RestoreFailed(packageId, reason);
  }

  static String _explain(ManifestError error) => switch (error) {
        HostApiTooNew() => 'it needs a newer version of the app',
        MalformedManifest() ||
        MissingField() ||
        BadFieldFormat() =>
          'its description could not be read',
      };
}

/// A source whose engine has not started yet.
///
/// Every call goes through [LoadedSource.repository], which starts the
/// runtime once and reuses it. Registering a package therefore costs
/// nothing until somebody browses one of its sources — which is
/// FR-012c, and the difference between a hundred installed extensions
/// being free and being a hundred runtimes at launch.
class _DeferredSource implements SourceRepository {
  _DeferredSource(this.id, this._loaded);

  @override
  final SourceId id;

  final LoadedSource _loaded;

  SourceRepository? _resolved;

  Future<SourceRepository> get _real async =>
      _resolved ??= await _loaded.repository();

  /// Empty until the engine has started, and the source's own list
  /// afterwards.
  ///
  /// The contract declares this synchronously and a sleeping extension
  /// cannot answer synchronously — the filters it supports are
  /// something its code says, not something its manifest says. Rather
  /// than start a runtime to draw a filter row, an unused source offers
  /// no filters and gains them the first time it is actually browsed.
  /// Guessing from the manifest would be worse: the app would offer a
  /// filter the extension might not implement.
  @override
  List<FilterDefinition> get supportedFilters =>
      _resolved?.supportedFilters ?? const <FilterDefinition>[];

  @override
  Future<SourceResult<PagedResult<Title>>> popular({
    PageCursor? cursor,
    CancellationToken? cancel,
  }) async =>
      (await _real).popular(cursor: cursor, cancel: cancel);

  @override
  Future<SourceResult<PagedResult<Title>>> latest({
    PageCursor? cursor,
    CancellationToken? cancel,
  }) async =>
      (await _real).latest(cursor: cursor, cancel: cancel);

  @override
  Future<SourceResult<PagedResult<Title>>> search({
    required String query,
    List<FilterValue> filters = const <FilterValue>[],
    PageCursor? cursor,
    CancellationToken? cancel,
  }) async =>
      (await _real).search(
        query: query,
        filters: filters,
        cursor: cursor,
        cancel: cancel,
      );

  @override
  Future<SourceResult<Title>> details(TitleId id,
          {CancellationToken? cancel}) async =>
      (await _real).details(id, cancel: cancel);

  @override
  Future<SourceResult<List<Chapter>>> chapters(TitleId id,
          {CancellationToken? cancel}) async =>
      (await _real).chapters(id, cancel: cancel);

  @override
  Future<SourceResult<List<PageReference>>> pages(ChapterId id,
          {CancellationToken? cancel}) async =>
      (await _real).pages(id, cancel: cancel);
}
