/// Which sources exist, and which of them the app will use.
///
/// Principle III lives here as much as anywhere: the built-in source is
/// registered synchronously at construction, from the binary, with no
/// network and no database read on the path. A first launch that had to
/// fetch something before it could show anything would already have failed
/// the principle, whatever the screen said afterwards.
library;

import '../../../domain/model/identifiers.dart';
import '../../../domain/repository/source_repository.dart';
import 'source_settings.dart';

class RegisteredSource {
  const RegisteredSource({
    required this.repository,
    required this.isBuiltIn,
    required this.isEnabled,
    required this.isAdult,
    this.packageId,
    this.declaredSettings = const <SettingDeclaration>[],
  });

  final SourceRepository repository;
  final bool isBuiltIn;
  final bool isEnabled;
  final bool isAdult;

  /// Null for the built-in source, which belongs to no package.
  final String? packageId;

  /// What this source says it can be configured with, as data. The
  /// settings screen renders exactly this and nothing else, which is
  /// what keeps an extension's internals off the screen.
  final List<SettingDeclaration> declaredSettings;

  SourceId get id => repository.id;

  RegisteredSource copyWith({bool? isEnabled}) => RegisteredSource(
        repository: repository,
        isBuiltIn: isBuiltIn,
        isEnabled: isEnabled ?? this.isEnabled,
        isAdult: isAdult,
        packageId: packageId,
        declaredSettings: declaredSettings,
      );
}

class SourceRegistry {
  /// [builtIn] is the source that ships in the binary.
  ///
  /// Nullable, and that is a statement about the current state of the
  /// project rather than a design choice. Settled decision 5 requires a
  /// default source embedded and active from first launch, and there
  /// is not one: MangaDex was removed because it does not answer, and
  /// its replacement is not built. Modelling the gap as null makes the
  /// app render an honest empty state instead of throwing on start-up,
  /// and makes the gap visible in the type rather than hidden in a
  /// `firstWhere` that happens to throw.
  SourceRegistry({SourceRepository? builtIn}) {
    if (builtIn != null) {
      _sources[builtIn.id] = RegisteredSource(
        repository: builtIn,
        isBuiltIn: true,
        isEnabled: true,
        isAdult: false,
      );
    }
  }

  final Map<SourceId, RegisteredSource> _sources =
      <SourceId, RegisteredSource>{};

  /// Insertion order, with the built-in source first because it is the one
  /// that always works.
  List<RegisteredSource> get all =>
      List<RegisteredSource>.unmodifiable(_sources.values);

  /// What the app may actually browse right now. Adult sources are excluded
  /// unless the user has turned them on (FR-009a); the decision is passed in
  /// rather than read here, so this class never reaches for a setting.
  List<RegisteredSource> usable({required bool showAdult}) => _sources.values
      .where((RegisteredSource s) => s.isEnabled && (showAdult || !s.isAdult))
      .toList(growable: false);

  RegisteredSource? byId(SourceId id) => _sources[id];

  /// The source used when the user has expressed no preference.
  ///
  /// The embedded one if there is one, otherwise the first enabled
  /// source an installed package brought — and null when there is
  /// nothing at all, which is a state the app has to render rather than
  /// crash on.
  RegisteredSource? get defaultSource {
    for (final RegisteredSource source in _sources.values) {
      if (source.isBuiltIn) {
        return source;
      }
    }
    for (final RegisteredSource source in _sources.values) {
      if (source.isEnabled) {
        return source;
      }
    }
    return null;
  }

  /// Returns false when the identifier is already taken. A collision is
  /// refused and reported, never silently resolved (FR-011).
  bool register(RegisteredSource source) {
    if (_sources.containsKey(source.id)) {
      return false;
    }
    _sources[source.id] = source;
    return true;
  }

  /// Per-source, even for sources that arrived together in one package
  /// (FR-012a). The built-in source cannot be disabled: doing so would
  /// recreate exactly the empty first launch Principle III exists to prevent.
  bool setEnabled(SourceId id, {required bool enabled}) {
    final RegisteredSource? existing = _sources[id];
    if (existing == null || (existing.isBuiltIn && !enabled)) {
      return false;
    }
    _sources[id] = existing.copyWith(isEnabled: enabled);
    return true;
  }
}
