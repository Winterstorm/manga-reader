/// A failure that replaces the region that failed, and nothing else
/// (FR-023, T061).
///
/// The alternative — one error screen for the whole app — throws away
/// everything that *did* work. A reader whose "recently updated" shelf
/// failed still has a popular shelf to browse, and a reader whose
/// chapter list failed can still see which title they opened and go
/// back from it. Replacing the screen turns one bad request into a dead
/// end.
///
/// The region keeps the height it was given, so a failure lands in the
/// space its content would have occupied and nothing below it jumps
/// (FR-013). That matters most on the surface where failures are most
/// likely: a shelf, with more shelves beneath it.
library;

import 'package:flutter/material.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/domain/messages/source_messages.dart';
import 'package:manga_reader/domain/model/source_failure.dart';
import 'package:manga_reader/ui/states/state_renderers.dart';

class FailureRegion extends StatelessWidget {
  const FailureRegion({
    required this.failure,
    this.sourceName,
    this.onAction,
    this.height,
    super.key,
  });

  final SourceFailure failure;

  /// Substituted into the catalogue's `{source}` placeholder.
  final String? sourceName;

  final void Function(RecoveryAction action)? onAction;

  /// The height the content would have taken. Null where the region has
  /// no fixed size of its own, such as a whole scroll view.
  final double? height;

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    final Widget message = StateMessageView(
      message: SourceMessages.forFailure(failure),
      sourceName: sourceName,
      onAction: onAction,
    );

    if (height == null) {
      return message;
    }
    return SizedBox(
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: t.colour.surfaceSunken,
          borderRadius: BorderRadius.circular(t.radius.soft),
        ),
        // Scrollable because the largest message plus its actions can be
        // taller than a shelf, and a message clipped in half is a dead
        // end wearing an explanation's clothes.
        child: SingleChildScrollView(child: message),
      ),
    );
  }
}

/// The same, for a situation that is not a failure.
///
/// Kept separate from [FailureRegion] because the distinction is the one
/// thing feature 001's catalogue is most careful about: an empty shelf is
/// not an error, and a screen that draws both the same way has thrown
/// that distinction away at the last possible moment.
class EmptyRegion extends StatelessWidget {
  const EmptyRegion({
    required this.situation,
    this.sourceName,
    this.onAction,
    this.height,
    super.key,
  });

  final EmptySituation situation;
  final String? sourceName;
  final void Function(RecoveryAction action)? onAction;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final Widget message = StateMessageView(
      message: SourceMessages.forEmpty(situation),
      sourceName: sourceName,
      onAction: onAction,
    );
    return height == null
        ? message
        : SizedBox(
            height: height,
            child: SingleChildScrollView(child: message),
          );
  }
}
