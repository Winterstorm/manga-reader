/// The manifest, parsed and checked before any of a package's code runs.
///
/// That ordering is the point. Everything here — identifiers, versions,
/// declared sources, declared limits — is metadata the host needs in order
/// to decide whether to execute the package at all, and reading it by
/// executing the package would defeat the decision.
///
/// Mirrors `contracts/extension-manifest.schema.json`. The schema is the
/// published contract for extension authors; this is its enforcement, and
/// the two must not drift.
library;

import 'dart:convert';

import 'version_gate.dart';

/// Why a package was refused. Sealed so the host cannot forget a case, and
/// phrased so a refusal can be explained later (FR-026, FR-008).
sealed class ManifestError {
  const ManifestError();

  /// Plain language, no field paths, no JSON pointers.
  String get message;
}

final class MalformedManifest extends ManifestError {
  const MalformedManifest(this.detail);
  final String detail;
  @override
  String get message => 'This extension is damaged and cannot be installed.';
}

final class MissingField extends ManifestError {
  const MissingField(this.field);
  final String field;
  @override
  String get message => 'This extension is missing information the app needs.';
}

final class BadFieldFormat extends ManifestError {
  const BadFieldFormat(this.field, this.expected);
  final String field;
  final String expected;
  @override
  String get message => 'This extension declares something the app cannot '
      'understand.';
}

final class HostApiTooNew extends ManifestError {
  const HostApiTooNew(this.required, this.supported);
  final Version required;
  final Version supported;
  @override
  String get message => 'This extension needs a newer version of the app.';
}

/// Semantic version, compared rather than string-matched.
class Version implements Comparable<Version> {
  const Version(this.major, this.minor, this.patch);

  static Version? tryParse(String raw) {
    final RegExp pattern = RegExp(r'^(\d+)\.(\d+)\.(\d+)$');
    final RegExpMatch? m = pattern.firstMatch(raw);
    if (m == null) {
      return null;
    }
    return Version(
      int.parse(m.group(1)!),
      int.parse(m.group(2)!),
      int.parse(m.group(3)!),
    );
  }

  final int major;
  final int minor;
  final int patch;

  @override
  int compareTo(Version other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    return patch.compareTo(other.patch);
  }

  bool operator >(Version other) => compareTo(other) > 0;
  bool operator <(Version other) => compareTo(other) < 0;
  bool operator >=(Version other) => compareTo(other) >= 0;
  bool operator <=(Version other) => compareTo(other) <= 0;

  @override
  bool operator ==(Object other) =>
      other is Version && compareTo(other) == 0;

  @override
  int get hashCode => Object.hash(major, minor, patch);

  @override
  String toString() => '$major.$minor.$patch';
}

class PreferenceDeclaration {
  const PreferenceDeclaration({
    required this.key,
    required this.type,
    required this.label,
    this.defaultValue,
    this.options = const <String>[],
  });

  final String key;
  final String type;
  final String label;
  final Object? defaultValue;
  final List<String> options;
}

class DeclaredLane {
  const DeclaredLane({this.maxInFlight, this.maxPerSecond});
  final int? maxInFlight;
  final double? maxPerSecond;
}

class DeclaredSource {
  const DeclaredSource({
    required this.sourceId,
    required this.name,
    required this.language,
    required this.entry,
    this.icon,
    this.isAdult = false,
    this.metadataLane,
    this.pageImageLane,
    this.preferences = const <PreferenceDeclaration>[],
  });

  final String sourceId;
  final String name;
  final String language;
  final String entry;
  final String? icon;
  final bool isAdult;
  final DeclaredLane? metadataLane;
  final DeclaredLane? pageImageLane;
  final List<PreferenceDeclaration> preferences;
}

class RetiredSource {
  const RetiredSource(this.retiredSourceId, this.replacementSourceId);
  final String retiredSourceId;
  final String replacementSourceId;
}

class ExtensionManifest {
  const ExtensionManifest({
    required this.packageId,
    required this.name,
    required this.version,
    required this.requiredHostApi,
    required this.sources,
    this.retiredSources = const <RetiredSource>[],
  });

  final String packageId;
  final String name;
  final Version version;
  final Version requiredHostApi;
  final List<DeclaredSource> sources;
  final List<RetiredSource> retiredSources;
}

/// The host API version this build implements (FR-025).
const Version kHostApiVersion = Version(1, 0, 0);

sealed class ManifestResult {
  const ManifestResult();
}

final class ManifestOk extends ManifestResult {
  const ManifestOk(this.manifest);
  final ExtensionManifest manifest;
}

final class ManifestRejected extends ManifestResult {
  const ManifestRejected(this.error);
  final ManifestError error;
}

abstract final class ManifestParser {
  static final RegExp _reverseDns =
      RegExp(r'^[a-z0-9]+(\.[a-z0-9-]+)+$');
  static final RegExp _language = RegExp(r'^[a-z]{2}(-[A-Z]{2})?$');

  static ManifestResult parse(
    String source, {
    Version hostApi = kHostApiVersion,
  }) {
    final Object? decoded;
    try {
      decoded = jsonDecode(source);
    } on FormatException catch (e) {
      return ManifestRejected(MalformedManifest(e.message));
    }
    final Map<String, Object?>? root = _object(decoded);
    if (root == null) {
      return const ManifestRejected(
          MalformedManifest('the manifest was not an object'));
    }

    if (root['manifestVersion'] != 1) {
      return const ManifestRejected(
          BadFieldFormat('manifestVersion', 'the number 1'));
    }

    final String? packageId = _string(root['packageId']);
    if (packageId == null) {
      return const ManifestRejected(MissingField('packageId'));
    }
    if (!_reverseDns.hasMatch(packageId)) {
      return const ManifestRejected(
          BadFieldFormat('packageId', 'a reverse-DNS identifier'));
    }

    final String? name = _string(root['name']);
    if (name == null) {
      return const ManifestRejected(MissingField('name'));
    }

    final Version? version = _version(root['version']);
    if (version == null) {
      return const ManifestRejected(BadFieldFormat('version', 'major.minor.patch'));
    }
    final Version? required = _version(root['requiredHostApi']);
    if (required == null) {
      return const ManifestRejected(
          BadFieldFormat('requiredHostApi', 'major.minor.patch'));
    }

    // Checked here rather than at first use, so an incompatible package
    // registers nothing at all instead of half-working (FR-026). The rule
    // itself lives in VersionGate, so there is one place to get it wrong.
    if (!VersionGate.check(required, implemented: hostApi).isSupported) {
      return ManifestRejected(HostApiTooNew(required, hostApi));
    }

    final Object? rawSources = root['sources'];
    if (rawSources is! List<Object?> || rawSources.isEmpty) {
      return const ManifestRejected(MissingField('sources'));
    }

    final List<DeclaredSource> sources = <DeclaredSource>[];
    final Set<String> seen = <String>{};
    for (final Object? raw in rawSources) {
      final Map<String, Object?>? entry = _object(raw);
      if (entry == null) {
        return const ManifestRejected(BadFieldFormat('sources', 'a list of objects'));
      }
      final String? sourceId = _string(entry['sourceId']);
      if (sourceId == null || !_reverseDns.hasMatch(sourceId)) {
        return const ManifestRejected(
            BadFieldFormat('sourceId', 'a reverse-DNS identifier'));
      }
      // A package colliding with itself is a packaging mistake, and it is
      // cheaper to catch here than after half its sources are registered.
      if (!seen.add(sourceId)) {
        return const ManifestRejected(
            BadFieldFormat('sourceId', 'a unique identifier within the package'));
      }
      final String? sourceName = _string(entry['name']);
      final String? language = _string(entry['language']);
      final String? entryPoint = _string(entry['entry']);
      if (sourceName == null) {
        return const ManifestRejected(MissingField('sources[].name'));
      }
      if (language == null || !_language.hasMatch(language)) {
        return const ManifestRejected(
            BadFieldFormat('language', 'a language tag such as en or pt-BR'));
      }
      if (entryPoint == null) {
        return const ManifestRejected(MissingField('sources[].entry'));
      }
      sources.add(
        DeclaredSource(
          sourceId: sourceId,
          name: sourceName,
          language: language,
          entry: entryPoint,
          icon: _string(entry['icon']),
          isAdult: entry['isAdult'] == true,
          metadataLane: _lane(_object(entry['rateLimits'])?['metadata']),
          pageImageLane: _lane(_object(entry['rateLimits'])?['pageImage']),
          preferences: _preferences(entry['preferences']),
        ),
      );
    }

    return ManifestOk(
      ExtensionManifest(
        packageId: packageId,
        name: name,
        version: version,
        requiredHostApi: required,
        sources: sources,
        retiredSources: _retired(root['retiredSources']),
      ),
    );
  }

  static Map<String, Object?>? _object(Object? raw) => raw
          is Map<Object?, Object?>
      ? raw.map((Object? k, Object? v) => MapEntry<String, Object?>('$k', v))
      : null;

  static String? _string(Object? raw) =>
      raw is String && raw.isNotEmpty ? raw : null;

  static Version? _version(Object? raw) {
    final String? text = _string(raw);
    return text == null ? null : Version.tryParse(text);
  }

  static DeclaredLane? _lane(Object? raw) {
    final Map<String, Object?>? map = _object(raw);
    if (map == null) {
      return null;
    }
    return DeclaredLane(
      maxInFlight: map['maxInFlight'] is int ? map['maxInFlight']! as int : null,
      maxPerSecond:
          map['maxPerSecond'] is num ? (map['maxPerSecond']! as num).toDouble() : null,
    );
  }

  static List<PreferenceDeclaration> _preferences(Object? raw) {
    if (raw is! List<Object?>) {
      return const <PreferenceDeclaration>[];
    }
    const Set<String> kinds = <String>{'bool', 'text', 'select', 'multiSelect'};
    final List<PreferenceDeclaration> out = <PreferenceDeclaration>[];
    for (final Object? item in raw) {
      final Map<String, Object?>? entry = _object(item);
      if (entry == null) {
        continue;
      }
      final String? key = _string(entry['key']);
      final String? type = _string(entry['type']);
      final String? label = _string(entry['label']);
      // A malformed preference is dropped rather than fatal: the source can
      // still serve content without one of its settings, and refusing the
      // whole package over a cosmetic field would be disproportionate.
      if (key == null || label == null || type == null || !kinds.contains(type)) {
        continue;
      }
      out.add(
        PreferenceDeclaration(
          key: key,
          type: type,
          label: label,
          defaultValue: entry['default'],
          options: entry['options'] is List<Object?>
              ? (entry['options']! as List<Object?>).whereType<String>().toList()
              : const <String>[],
        ),
      );
    }
    return out;
  }

  static List<RetiredSource> _retired(Object? raw) {
    if (raw is! List<Object?>) {
      return const <RetiredSource>[];
    }
    final List<RetiredSource> out = <RetiredSource>[];
    for (final Object? item in raw) {
      final Map<String, Object?>? entry = _object(item);
      final String? from = _string(entry?['retiredSourceId']);
      final String? to = _string(entry?['replacementSourceId']);
      if (from != null && to != null) {
        out.add(RetiredSource(from, to));
      }
    }
    return out;
  }
}
