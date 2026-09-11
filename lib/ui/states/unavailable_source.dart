/// A source a restore could not obtain (T060).
///
/// The case: someone restores a backup on a new device and one of the
/// extensions it referenced no longer exists anywhere. What they saved
/// from it is still theirs and still listed — marked unavailable, not
/// deleted. Silently dropping it would make a backup lossy in a way the
/// reader only discovers by missing something.
library;

import 'package:flutter/material.dart';
import 'package:manga_reader/domain/messages/source_messages.dart';
import 'package:manga_reader/ui/states/state_renderers.dart';

class UnavailableSourceView extends StatelessWidget {
  const UnavailableSourceView({
    required this.sourceName,
    this.onFindReplacement,
    super.key,
  });

  /// Named, always. "A source isn't available" tells the reader nothing
  /// they can act on; the name is what lets them look for a replacement.
  final String sourceName;

  final VoidCallback? onFindReplacement;

  @override
  Widget build(BuildContext context) => StateMessageView(
        message: SourceMessages.forEmpty(
          EmptySituation.restoredPackageUnavailable,
        ),
        sourceName: sourceName,
        onAction: onFindReplacement == null
            ? null
            : (RecoveryAction action) => onFindReplacement!(),
      );
}
