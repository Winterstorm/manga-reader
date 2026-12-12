/// Light, dark, or whatever the platform says (T064a, FR-003d).
///
/// Not one of feature 001's five: this is this feature's own setting,
/// and it was missing until the analysis pass that found the other five
/// went looking for what the design system itself needed a home for.
///
/// Following the platform is the default and stays the default. A reader
/// whose phone turns dark at sunset has already expressed the
/// preference; asking them to express it again, per app, is how a
/// settings screen fills up with questions nobody wanted to answer.
library;

import 'package:flutter/material.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:manga_reader/data/settings/appearance_store.dart';
import 'package:manga_reader/ui/settings/providers.dart';
import 'package:manga_reader/ui/settings/widgets.dart';
import 'package:manga_reader/ui/states/state_renderers.dart';

String labelForAppearance(AppearanceChoice choice) => switch (choice) {
      AppearanceChoice.followPlatform => 'Follow the system',
      AppearanceChoice.alwaysLight => 'Always light',
      AppearanceChoice.alwaysDark => 'Always dark',
    };

class AppearanceSettingsScreen extends ConsumerWidget {
  const AppearanceSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<AppearanceChoice> current =
        ref.watch(appearanceProvider);

    return SettingsPage(
      title: 'Appearance',
      children: <Widget>[
        current.when(
          loading: () => ContentPlaceholder(
            width: double.infinity,
            height: context.tokens.density.minimumTarget,
            rounded: false,
          ),
          error: (Object e, StackTrace s) => const SettingsNote(
            'This setting could not be read. The system setting is being '
            'followed.',
          ),
          data: (AppearanceChoice choice) => Column(
            children: <Widget>[
              for (final AppearanceChoice option in AppearanceChoice.values)
                SettingsRow(
                  title: labelForAppearance(option),
                  trailing: option == choice
                      ? const Icon(Icons.check)
                      : const SizedBox.shrink(),
                  onTap: () async {
                    await ref
                        .read(appearanceStoreProvider)
                        .setChoice(option);
                    ref.invalidate(appearanceProvider);
                  },
                ),
            ],
          ),
        ),
        ref.watch(auroraEnabledProvider).when(
              loading: () => ContentPlaceholder(
                width: double.infinity,
                height: context.tokens.density.minimumTarget,
                rounded: false,
              ),
              error: (Object e, StackTrace s) => const SettingsNote(
                'This setting could not be read. It has not been changed.',
              ),
              data: (bool value) => SettingsSwitch(
                title: 'Aurora',
                subtitle: 'Soft colour from the featured cover behind the '
                    'screen',
                value: value,
                onChanged: (bool next) async {
                  await ref.read(auroraStoreProvider).setEnabled(next);
                  ref.invalidate(auroraEnabledProvider);
                },
              ),
            ),
      ],
    );
  }
}
