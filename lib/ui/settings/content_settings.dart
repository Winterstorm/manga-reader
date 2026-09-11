/// The adult-content switch (T064, FR-026).
///
/// One setting, off by default, asked once and never again. Three things
/// this deliberately does not do, each because feature 001's
/// `ContentVisibility` already decided it and re-deciding it here would
/// create a second answer:
///
///   - it is never asked during onboarding, because a mandatory
///     configuration step before a first read breaks Principle III;
///   - it warns at most once, when it is turned on, and never again — a
///     confirmation the reader has already given is noise;
///   - it hides whole sources and does not filter results within an
///     ordinary one, because pretending otherwise would promise a kind
///     of safety this app cannot deliver.
///
/// The third is stated on the screen. A switch whose scope the reader
/// guesses wrongly is worse than no switch.
library;

import 'package:flutter/material.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:manga_reader/ui/settings/providers.dart';
import 'package:manga_reader/ui/settings/widgets.dart';
import 'package:manga_reader/ui/states/state_renderers.dart';

class ContentSettingsScreen extends ConsumerWidget {
  const ContentSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<bool> show = ref.watch(showAdultSourcesProvider);

    return SettingsPage(
      title: 'Content',
      children: <Widget>[
        show.when(
          // A switch of unknown state is worse than a switch that is not
          // there yet: the reader would read its default as their answer.
          loading: () => ContentPlaceholder(
            width: double.infinity,
            height: context.tokens.density.minimumTarget,
            rounded: false,
          ),
          error: (Object e, StackTrace s) => const SettingsNote(
            'This setting could not be read. It has not been changed.',
          ),
          data: (bool value) => SettingsSwitch(
            title: 'Show adult sources',
            subtitle: value
                ? 'Sources marked adult appear in your source list.'
                : 'Sources marked adult are hidden.',
            value: value,
            onChanged: (bool next) async {
              await ref
                  .read(contentVisibilityProvider)
                  .setShowAdultSources(show: next);
              ref.invalidate(showAdultSourcesProvider);
            },
          ),
        ),
        const SettingsNote(
          'This shows or hides whole sources. It does not filter individual '
          'titles within a source, and turning it off will not remove '
          'anything you have already saved.',
        ),
      ],
    );
  }
}
