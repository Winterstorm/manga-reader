/// A source's own settings, drawn from what it declares (T066, FR-028).
///
/// The app knows nothing about any extension's internals here, and that
/// is the whole design. An extension says "I have a setting called
/// `language`, it is a select, here are its options"; this screen draws
/// a control for it without executing the extension, importing its code,
/// or knowing that JavaScript exists. The alternative — an extension
/// supplying its own widget — would put arbitrary source code on screen
/// and end the sandbox at the last possible moment.
///
/// A source that declares nothing gets a screen saying so, rather than
/// an empty page that looks broken.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:manga_reader/data/source/registry/source_registry.dart';
import 'package:manga_reader/data/source/registry/source_settings.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/ui/browse/providers.dart';
import 'package:manga_reader/ui/search/filters.dart';
import 'package:manga_reader/ui/settings/providers.dart';
import 'package:manga_reader/ui/settings/widgets.dart';
import 'package:manga_reader/ui/states/state_renderers.dart';

class SourceSettingsScreen extends ConsumerWidget {
  const SourceSettingsScreen({required this.sourceId, super.key});

  final SourceId sourceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final RegisteredSource? source =
        ref.watch(appComponentsProvider).registry.byId(sourceId);
    final List<SettingDeclaration> declared =
        source?.declaredSettings ?? const <SettingDeclaration>[];
    final AsyncValue<Map<String, Object?>> values =
        ref.watch(sourceSettingValuesProvider(sourceId));

    return SettingsPage(
      title: sourceId.value,
      children: <Widget>[
        if (source == null)
          const SettingsNote(
            'This source is not installed. Its settings are still saved and '
            'will come back if you install it again.',
          )
        else if (declared.isEmpty)
          const SettingsNote('This source has no settings of its own.')
        else
          values.when(
            loading: () => ContentPlaceholder(
              width: double.infinity,
              height: context.tokens.density.minimumTarget,
              rounded: false,
            ),
            error: (Object e, StackTrace s) => const SettingsNote(
              'These settings could not be read. Nothing has been changed.',
            ),
            data: (Map<String, Object?> current) => Column(
              children: <Widget>[
                for (final SettingDeclaration setting in declared)
                  _Setting(
                    declaration: setting,
                    value: current[setting.key],
                    onChanged: (Object? next) async {
                      await ref
                          .read(sourceSettingsProvider)
                          .set(sourceId, setting.key, next);
                      ref.invalidate(sourceSettingValuesProvider(sourceId));
                    },
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Setting extends StatelessWidget {
  const _Setting({
    required this.declaration,
    required this.value,
    required this.onChanged,
  });

  final SettingDeclaration declaration;
  final Object? value;
  final void Function(Object?) onChanged;

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    return switch (declaration.kind) {
      SettingKind.toggle => SettingsSwitch(
          title: declaration.label,
          value: value == true,
          onChanged: (bool next) => onChanged(next),
        ),
      SettingKind.select => Padding(
          padding: EdgeInsets.symmetric(vertical: t.spacing.tight),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SettingsHeading(declaration.label),
              for (final String option in declaration.options)
                SettingsRow(
                  title: option,
                  trailing: value == option
                      ? const Icon(Icons.check)
                      : const SizedBox.shrink(),
                  onTap: () => onChanged(option),
                ),
            ],
          ),
        ),
      SettingKind.multiSelect => Padding(
          padding: EdgeInsets.symmetric(
            horizontal: t.spacing.gutter,
            vertical: t.spacing.snug,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SettingsHeading(declaration.label),
              Wrap(
                spacing: t.spacing.snug,
                runSpacing: t.spacing.tight,
                children: <Widget>[
                  for (final String option in declaration.options)
                    FilterChoice(
                      label: option,
                      selected: _chosen.contains(option),
                      onPressed: () {
                        final Set<String> next = Set<String>.of(_chosen);
                        if (!next.remove(option)) {
                          next.add(option);
                        }
                        onChanged(next.toList(growable: false));
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      SettingKind.text => Padding(
          padding: EdgeInsets.symmetric(
            horizontal: t.spacing.gutter,
            vertical: t.spacing.snug,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                declaration.label,
                style: t.type.label.copyWith(color: t.colour.onSurfaceMuted),
              ),
              SizedBox(height: t.spacing.tight),
              TextFormField(
                initialValue: value is String ? value! as String : '',
                onFieldSubmitted: onChanged,
                style: t.type.body.copyWith(color: t.colour.onSurface),
                decoration: InputDecoration(
                  isDense: true,
                  filled: true,
                  fillColor: t.colour.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(t.radius.soft),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ],
          ),
        ),
    };
  }

  Set<String> get _chosen => switch (value) {
        final List<Object?> list => list.whereType<String>().toSet(),
        final String single => <String>{single},
        _ => const <String>{},
      };
}
