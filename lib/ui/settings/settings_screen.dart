/// Where the five controls feature 001 owns finally live.
///
/// Feature 001 built and tested all five — the adult-content switch,
/// per-source enable and disable, the denied-capability log, cache usage
/// and clearing, and source-declared settings — and then had nowhere to
/// put them. They have existed and worked and been unreachable ever
/// since. This is the debt being paid.
///
/// Ordered by how often a reader will want them, not by how the code is
/// organised: content and appearance first because they are settings
/// people change, storage next because it is the one they come looking
/// for when the phone is full, and the blocked-attempts log last because
/// wanting it means something has already gone wrong.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:manga_reader/data/settings/appearance_store.dart';
import 'package:manga_reader/data/source/registry/source_registry.dart';
import 'package:manga_reader/ui/settings/appearance_settings.dart';
import 'package:manga_reader/ui/settings/providers.dart';
import 'package:manga_reader/ui/settings/widgets.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({
    this.onOpenContent,
    this.onOpenAppearance,
    this.onOpenSources,
    this.onOpenStorage,
    this.onOpenBlocked,
    super.key,
  });

  final VoidCallback? onOpenContent;
  final VoidCallback? onOpenAppearance;
  final VoidCallback? onOpenSources;
  final VoidCallback? onOpenStorage;
  final VoidCallback? onOpenBlocked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<AppearanceChoice> appearance =
        ref.watch(appearanceProvider);
    final AsyncValue<bool> adult = ref.watch(showAdultSourcesProvider);
    ref.watch(sourceRevisionProvider);
    final List<RegisteredSource> all = ref.watch(allSourcesProvider);
    final int enabled =
        all.where((RegisteredSource s) => s.isEnabled).length;

    return SettingsPage(
      title: 'Settings',
      children: <Widget>[
        SettingsRow(
          title: 'Sources',
          subtitle: '$enabled of ${all.length} on',
          onTap: onOpenSources,
        ),
        SettingsRow(
          title: 'Content',
          // The current value on the row, so the reader does not have to
          // open a screen to find out what a setting is set to.
          subtitle: adult.when(
            data: (bool v) => v ? 'Adult sources shown' : 'Adult sources hidden',
            loading: () => 'Reading…',
            error: (Object e, StackTrace s) => 'Unavailable',
          ),
          onTap: onOpenContent,
        ),
        SettingsRow(
          title: 'Appearance',
          subtitle: appearance.when(
            data: labelForAppearance,
            loading: () => 'Reading…',
            error: (Object e, StackTrace s) => 'Following the system',
          ),
          onTap: onOpenAppearance,
        ),
        SettingsRow(
          title: 'Storage',
          subtitle: 'Cached responses, and how to clear them',
          onTap: onOpenStorage,
        ),
        SettingsRow(
          title: 'Blocked attempts',
          subtitle: 'What sources tried to do and were refused',
          onTap: onOpenBlocked,
        ),
      ],
    );
  }
}
