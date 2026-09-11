/// Loading, unloading and removing extension packages.
///
/// The load path is ordered by cost and by risk: read the manifest, validate
/// it, register what it declares — and only then, on first actual use, start
/// an engine. A package declaring two hundred sources must not cost two
/// hundred runtimes at install time (FR-012c), and a package that will be
/// refused must not get to run anything at all before the refusal (FR-008).
library;

import 'dart:async';

import 'package:quickjs_ffi/quickjs_ffi.dart';

import '../../data/source/extension/extension_source_repository.dart';
import '../../domain/model/identifiers.dart';
import '../../domain/model/search_filter.dart';
import '../../domain/repository/source_repository.dart';
import '../hostapi/host_api.dart';
import '../runtime/capability_log.dart';
import 'manifest.dart';

/// Where a package's files come from. An abstraction rather than a path so
/// that an archive, a directory and a test fixture are all the same thing
/// to the loader.
abstract interface class PackageBundle {
  String get manifestJson;
  Future<String> readFile(String path);
}

/// Everything the loader needs that belongs to the app rather than to the
/// engine, passed in so this class constructs no collaborators of its own.
typedef HostApiFactory = HostApi Function(SourceId source, String packageId);

sealed class LoadOutcome {
  const LoadOutcome();
}

final class LoadedPackage extends LoadOutcome {
  LoadedPackage(this.manifest, this.sources);
  final ExtensionManifest manifest;
  final Map<SourceId, LoadedSource> sources;
}

final class LoadRefused extends LoadOutcome {
  const LoadRefused(this.error);
  final ManifestError error;
}

/// A declared source that has not necessarily started an engine yet.
class LoadedSource {
  LoadedSource({
    required this.id,
    required this.declaration,
    required Future<SourceRepository> Function() open,
  }) : _open = open;

  final SourceId id;
  final DeclaredSource declaration;
  final Future<SourceRepository> Function() _open;

  QuickJsRuntime? _runtime;
  Future<SourceRepository>? _opening;

  bool get isStarted => _opening != null;

  /// Starts the engine on first use and reuses it afterwards. Concurrent
  /// callers share one start rather than racing two runtimes into existence.
  Future<SourceRepository> repository() => _opening ??= _open();

  void adoptRuntime(QuickJsRuntime runtime) => _runtime = runtime;

  Future<void> shutdown() async {
    await _runtime?.dispose();
    _runtime = null;
    _opening = null;
  }
}

class PackageLoader {
  PackageLoader({
    required HostApiFactory hostApi,
    required CapabilityLog log,
    Version hostApiVersion = kHostApiVersion,
  })  : _hostApi = hostApi,
        _log = log,
        _hostApiVersion = hostApiVersion;

  final HostApiFactory _hostApi;
  final CapabilityLog _log;
  final Version _hostApiVersion;

  final Map<String, LoadedPackage> _loaded = <String, LoadedPackage>{};

  Iterable<LoadedPackage> get loaded => _loaded.values;

  LoadedPackage? byId(String packageId) => _loaded[packageId];

  /// [takenSourceIds] are identifiers already claimed elsewhere, so a
  /// collision is refused before anything is registered rather than
  /// half-way through (FR-011).
  Future<LoadOutcome> load(
    PackageBundle bundle, {
    Set<SourceId> takenSourceIds = const <SourceId>{},
  }) async {
    final ManifestResult parsed =
        ManifestParser.parse(bundle.manifestJson, hostApi: _hostApiVersion);
    if (parsed is ManifestRejected) {
      return LoadRefused(parsed.error);
    }
    final ExtensionManifest manifest = (parsed as ManifestOk).manifest;

    for (final DeclaredSource declared in manifest.sources) {
      final SourceId id = SourceId(declared.sourceId);
      if (takenSourceIds.contains(id) || _claimed().contains(id)) {
        return LoadRefused(
            BadFieldFormat('sourceId', 'an identifier not already in use'));
      }
    }

    final Map<SourceId, LoadedSource> sources = <SourceId, LoadedSource>{};
    for (final DeclaredSource declared in manifest.sources) {
      final SourceId id = SourceId(declared.sourceId);
      late final LoadedSource source;
      source = LoadedSource(
        id: id,
        declaration: declared,
        open: () => _start(manifest, declared, id, bundle, source),
      );
      sources[id] = source;
    }

    final LoadedPackage result = LoadedPackage(manifest, sources);
    _loaded[manifest.packageId] = result;
    return result;
  }

  Future<SourceRepository> _start(
    ExtensionManifest manifest,
    DeclaredSource declared,
    SourceId id,
    PackageBundle bundle,
    LoadedSource handle,
  ) async {
    final HostApi api = _hostApi(id, manifest.packageId);
    final QuickJsRuntime runtime = await QuickJsRuntime.start(
      onHostCall: (HostRequest request) async {
        final HostAnswer answer = await api.handle(request.op, request.args);
        return answer.accepted
            ? HostReply.ok(answer.json)
            : HostReply.refused(answer.json);
      },
    );
    handle.adoptRuntime(runtime);

    final String code = await bundle.readFile(declared.entry);
    final EvalResult loaded =
        await runtime.eval(code, timeout: const Duration(seconds: 10));
    if (!loaded.isOk) {
      // A package whose entry point fails is not registered in a broken
      // state; the handle is reset so a later attempt starts clean.
      await runtime.dispose();
      handle._runtime = null;
      handle._opening = null;
      await _log.record(manifest.packageId, DeniedKind.unusableResponse,
          detail: 'its code did not load');
      throw StateError('the extension failed to load');
    }

    return ExtensionSourceRepository(
      id: id,
      packageId: manifest.packageId,
      runtime: runtime,
      log: _log,
      supportedFilters: _filtersOf(declared),
      transportFailureProbe: api.takeTransportFailure,
    );
  }

  /// Unloads without forgetting. Engines stop and in-flight work is
  /// cancelled with them, but preferences and saved references survive,
  /// because unloading is not the same as the user being done with a source.
  Future<void> unload(String packageId) async {
    final LoadedPackage? package = _loaded.remove(packageId);
    if (package == null) {
      return;
    }
    for (final LoadedSource source in package.sources.values) {
      await source.shutdown();
    }
  }

  Set<SourceId> _claimed() => <SourceId>{
        for (final LoadedPackage p in _loaded.values) ...p.sources.keys,
      };

  static List<FilterDefinition> _filtersOf(DeclaredSource declared) =>
      <FilterDefinition>[
        for (final PreferenceDeclaration p in declared.preferences)
          FilterDefinition(
            key: p.key,
            kind: switch (p.type) {
              'bool' => FilterKind.toggle,
              'select' => FilterKind.select,
              'multiSelect' => FilterKind.multiSelect,
              _ => FilterKind.text,
            },
            label: p.label,
            options: p.options,
          ),
      ];
}
