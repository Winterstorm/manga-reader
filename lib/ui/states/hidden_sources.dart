/// "You have sources, and a setting of yours is hiding them" (T060).
///
/// This is the empty state most likely to be mistaken for a broken app.
/// Every other empty state has an obvious cause on screen; this one is
/// caused by something the reader turned on, possibly months ago, on a
/// screen they are not looking at. So the message names the setting and
/// offers the way to it, rather than saying "nothing here".
library;

import 'package:flutter/material.dart';
import 'package:manga_reader/domain/messages/source_messages.dart';
import 'package:manga_reader/ui/states/state_renderers.dart';

class HiddenSourcesView extends StatelessWidget {
  const HiddenSourcesView({this.onOpenContentSetting, super.key});

  /// The only action the catalogue offers here, and it must actually go
  /// somewhere: an explanation that names a setting and cannot reach it
  /// is worse than no explanation, because it proves the reader is one
  /// screen away and does not say which.
  final VoidCallback? onOpenContentSetting;

  @override
  Widget build(BuildContext context) => StateMessageView(
        message: SourceMessages.forEmpty(
          EmptySituation.everySourceHiddenByContentSetting,
        ),
        onAction: onOpenContentSetting == null
            ? null
            : (RecoveryAction action) => onOpenContentSetting!(),
      );
}
