/// What sources tried to do and were not allowed to (T068, FR-030).
///
/// Containment that is silent is unfalsifiable. If nothing is written
/// down, "the sandbox held" is a belief rather than an observation, and
/// a reader who suspects a source of misbehaving has no way to check.
/// This screen is the only place that belief becomes checkable.
///
/// The wording of every entry comes from feature 001, which phrases them
/// itself and never quotes the extension: a hostile package would
/// otherwise be writing the log entries that describe its own behaviour.
///
/// An empty log is the expected state and says so. "Nothing to report"
/// is information; a blank screen is a bug.
library;

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:manga_reader/data/persistence/database.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/ui/settings/providers.dart';
import 'package:manga_reader/ui/settings/widgets.dart';
import 'package:manga_reader/ui/states/state_renderers.dart';

class CapabilityLogScreen extends ConsumerWidget {
  const CapabilityLogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<DeniedCapabilityEvent>> events =
        ref.watch(deniedEventsProvider);

    return SettingsPage(
      title: 'Blocked attempts',
      children: <Widget>[
        const SettingsNote(
          'When a source asks for something it is not allowed, the app '
          'refuses and records it here. Sources cannot write to this list.',
        ),
        events.when(
          loading: () => ContentPlaceholder(
            width: double.infinity,
            height: context.tokens.density.minimumTarget,
            rounded: false,
          ),
          error: (Object e, StackTrace s) =>
              const SettingsNote('This list could not be read.'),
          data: (List<DeniedCapabilityEvent> rows) => rows.isEmpty
              ? const SettingsNote('Nothing has been blocked.')
              : Column(
                  children: <Widget>[
                    for (final DeniedCapabilityEvent event in rows)
                      SettingsRow(
                        // Which source, what it tried, and when: the
                        // three things a reader needs to decide whether
                        // to keep it installed.
                        title: event.packageId,
                        subtitle: '${event.attempt} · ${formatWhen(event.at)}',
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

/// Dates a person reads. A log that says "2026-09-11T08:14:02.331Z" is a
/// log written for whoever wrote the code.
String formatWhen(DateTime at, {DateTime? now}) {
  final Duration ago = (now ?? clock.now()).difference(at);
  if (ago.inMinutes < 1) {
    return 'just now';
  }
  if (ago.inHours < 1) {
    return '${ago.inMinutes} minutes ago';
  }
  if (ago.inDays < 1) {
    return '${ago.inHours} hours ago';
  }
  return '${ago.inDays} days ago';
}
