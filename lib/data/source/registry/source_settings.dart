/// A source's own settings, as data the app can render without knowing
/// anything about the source's internals (FR-016, FR-028).
///
/// This file is the reason the settings screen can exist at all. An
/// extension declares "I have a setting called `language`, it is a
/// select, here are its options" — and the app draws a control for it
/// without ever executing the extension, importing its code, or knowing
/// that JavaScript is involved. The alternative, an extension supplying
/// its own settings widget, would put arbitrary source code on a screen
/// and end the sandbox.
///
/// Written as its own types rather than reusing the manifest's: the
/// manifest is a wire format that will change, and a screen that reads
/// the wire format directly is a screen that breaks when it does.
library;

import '../../../domain/model/identifiers.dart';
import '../../../engine/package/manifest.dart';
import '../../persistence/source_preference_dao.dart';

enum SettingKind { toggle, text, select, multiSelect }

class SettingDeclaration {
  const SettingDeclaration({
    required this.key,
    required this.kind,
    required this.label,
    this.defaultValue,
    this.options = const <String>[],
  });

  final String key;
  final SettingKind kind;
  final String label;
  final Object? defaultValue;
  final List<String> options;

  /// An unknown kind is dropped rather than guessed. A source declaring
  /// a control this version of the app does not have is a source that
  /// will work without it, and rendering the wrong control would let the
  /// reader set a value the source cannot use.
  static SettingDeclaration? fromManifest(PreferenceDeclaration declared) {
    final SettingKind? kind = switch (declared.type) {
      'bool' => SettingKind.toggle,
      'text' => SettingKind.text,
      'select' => SettingKind.select,
      'multiSelect' => SettingKind.multiSelect,
      _ => null,
    };
    if (kind == null) {
      return null;
    }
    return SettingDeclaration(
      key: declared.key,
      kind: kind,
      label: declared.label,
      defaultValue: declared.defaultValue,
      options: declared.options,
    );
  }

  static List<SettingDeclaration> allFromManifest(
    List<PreferenceDeclaration> declared,
  ) =>
      <SettingDeclaration>[
        for (final PreferenceDeclaration d in declared)
          if (fromManifest(d) case final SettingDeclaration s) s,
      ];
}

/// Reads and writes one source's settings.
///
/// Every value is scoped by source at the store, so this class cannot
/// read across sources even by mistake — there is no call that would
/// phrase the question.
class SourceSettings {
  const SourceSettings(this._store);

  final SourcePreferenceStore _store;

  /// Declared values, with anything unset falling back to what the
  /// source said its default was. The screen therefore never has to show
  /// a blank control for a setting that does have a value.
  Future<Map<String, Object?>> current(
    SourceId source,
    List<SettingDeclaration> declared,
  ) async {
    final Map<String, Object?> stored = await _store.all(source);
    return <String, Object?>{
      for (final SettingDeclaration d in declared)
        d.key: stored.containsKey(d.key) ? stored[d.key] : d.defaultValue,
    };
  }

  Future<void> set(SourceId source, String key, Object? value) =>
      _store.set(source, key, value);
}
