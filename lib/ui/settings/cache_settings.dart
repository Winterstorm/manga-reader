/// What the cache is using, and how to get it back (T067, FR-029).
///
/// The sentence that matters on this screen is the one saying that
/// clearing the cache does not touch anything the reader saved. Without
/// it, "Clear cache · 184 MB" reads as "delete my downloads", and the
/// reader with a full phone either does nothing or does something they
/// regret. It is stated before the buttons, not in a confirmation after
/// them, because a warning that arrives after the decision is a warning
/// that arrives too late.
///
/// Per source as well as in total, because one misbehaving source
/// hoarding a hundred megabytes is a different problem from a hundred
/// megabytes spread evenly, and only one of them has an obvious fix.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:manga_reader/data/cache/cache_admin.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/ui/settings/providers.dart';
import 'package:manga_reader/ui/settings/widgets.dart';
import 'package:manga_reader/ui/states/state_renderers.dart';

/// Sizes a person reads, not sizes a machine reports.
String formatBytes(int bytes) {
  if (bytes < 1024) {
    return '$bytes B';
  }
  if (bytes < 1024 * 1024) {
    return '${(bytes / 1024).toStringAsFixed(0)} KB';
  }
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

class CacheSettingsScreen extends ConsumerWidget {
  const CacheSettingsScreen({super.key});

  static const String safetyNote =
      'Clearing this removes saved responses only. Anything you have '
      'downloaded to read offline stays where it is.';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<CacheUsage> usage = ref.watch(cacheUsageProvider);

    return SettingsPage(
      title: 'Storage',
      children: <Widget>[
        // Before the buttons. A reader deciding whether to press
        // something needs this while they are deciding.
        const SettingsNote(safetyNote),
        usage.when(
          loading: () => ContentPlaceholder(
            width: double.infinity,
            height: context.tokens.density.minimumTarget,
            rounded: false,
          ),
          error: (Object e, StackTrace s) => const SettingsNote(
            'The amount in use could not be read. Nothing has been cleared.',
          ),
          data: (CacheUsage data) => Column(
            children: <Widget>[
              SettingsRow(
                title: 'Clear everything',
                subtitle: formatBytes(data.totalBytes),
                onTap: () async {
                  await ref.read(cacheAdminProvider).clearAll();
                  ref.invalidate(cacheUsageProvider);
                },
              ),
              if (data.bySource.isNotEmpty) ...<Widget>[
                const SettingsHeading('By source'),
                for (final MapEntry<SourceId, SourceUsage> entry
                    in data.bySource.entries)
                  SettingsRow(
                    title: entry.key.value,
                    subtitle: '${formatBytes(entry.value.bytes)} · '
                        '${entry.value.entries} saved responses',
                    onTap: () async {
                      await ref
                          .read(cacheAdminProvider)
                          .clearSource(entry.key);
                      ref.invalidate(cacheUsageProvider);
                    },
                  ),
              ] else
                const SettingsNote('Nothing is cached right now.'),
            ],
          ),
        ),
      ],
    );
  }
}
