/// Turning sources on and off (T065, FR-027).
///
/// Two things this screen is careful about.
///
/// One package can bring several sources, and disabling one of them must
/// not disable the others — a repository that ships five language
/// variants of one site is five sources, and the reader wants one. So
/// sources are grouped by the package they came from, and the control is
/// on the source.
///
/// The built-in source cannot be turned off. That is not a restriction
/// for its own sake: it is the guarantee that the app always has
/// something to show, which is what makes "managing extensions is
/// advanced, never mandatory" true rather than aspirational.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:manga_reader/data/source/registry/source_registry.dart';
import 'package:manga_reader/ui/browse/providers.dart';
import 'package:manga_reader/ui/settings/providers.dart';
import 'package:manga_reader/ui/settings/widgets.dart';

class SourcesScreen extends ConsumerWidget {
  const SourcesScreen({this.onOpenSource, super.key});

  final void Function(RegisteredSource source)? onOpenSource;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watched so the list redraws when a switch is flipped: the registry
    // is mutable and reports nothing of its own.
    ref.watch(sourceRevisionProvider);
    final List<RegisteredSource> sources = ref.watch(allSourcesProvider);

    final Map<String, List<RegisteredSource>> byPackage =
        <String, List<RegisteredSource>>{};
    for (final RegisteredSource source in sources) {
      byPackage
          .putIfAbsent(source.packageId ?? _builtInGroup, () => <RegisteredSource>[])
          .add(source);
    }

    return SettingsPage(
      title: 'Sources',
      children: <Widget>[
        for (final MapEntry<String, List<RegisteredSource>> group
            in byPackage.entries) ...<Widget>[
          SettingsHeading(
            group.key == _builtInGroup ? 'Built in' : group.key,
          ),
          for (final RegisteredSource source in group.value)
            _SourceRow(
              source: source,
              onOpen: onOpenSource,
              onToggle: (bool enabled) {
                ref
                    .read(appComponentsProvider)
                    .registry
                    .setEnabled(source.id, enabled: enabled);
                ref.read(sourceRevisionProvider.notifier).bump();
              },
            ),
        ],
      ],
    );
  }

  static const String _builtInGroup = '';
}

class _SourceRow extends StatelessWidget {
  const _SourceRow({
    required this.source,
    required this.onToggle,
    this.onOpen,
  });

  final RegisteredSource source;
  final ValueChanged<bool> onToggle;
  final void Function(RegisteredSource source)? onOpen;

  @override
  Widget build(BuildContext context) {
    final bool hasSettings = source.declaredSettings.isNotEmpty;
    return Column(
      children: <Widget>[
        SettingsSwitch(
          title: source.id.value,
          subtitle: source.isBuiltIn
              // Said plainly, rather than leaving a switch that silently
              // refuses to move.
              ? 'Built in, and always available.'
              : (source.isEnabled ? 'On' : 'Off'),
          value: source.isEnabled,
          onChanged: source.isBuiltIn ? null : onToggle,
        ),
        if (hasSettings)
          SettingsRow(
            title: 'Settings for ${source.id.value}',
            subtitle: '${source.declaredSettings.length} declared by this '
                'source',
            onTap: onOpen == null ? null : () => onOpen!(source),
          ),
      ],
    );
  }
}
