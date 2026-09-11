/// Words for the actions feature 001 names but deliberately does not label.
///
/// The catalogue gives each situation a headline, a body and a list of
/// actions by intent — `retry`, `switchSource`, `openDownloads`. Turning an
/// intent into a button's words is a presentation decision, which is why it
/// lives here and not in the domain.
///
/// Every label is a verb the reader can act on. None mentions a source, a
/// cache, an extension or a repository unless the reader already knows what
/// one is from the screen they are looking at.
library;

import 'package:manga_reader/domain/messages/source_messages.dart';

String labelFor(RecoveryAction action) => switch (action) {
      RecoveryAction.retry => 'Try again',
      RecoveryAction.switchSource => 'Use another source',
      RecoveryAction.openDownloads => 'Open downloads',
      RecoveryAction.clearSearch => 'Clear search',
      RecoveryAction.adjustFilters => 'Change filters',
      RecoveryAction.openSourceSettings => 'Source settings',
      RecoveryAction.checkForAppUpdate => 'Check for an update',
      RecoveryAction.removeExtension => 'Remove it',
      RecoveryAction.signIn => 'Sign in',
      RecoveryAction.completeVerification => 'Continue',
      RecoveryAction.waitAutomatically => 'Waiting',
      RecoveryAction.openContentSetting => 'Content settings',
      RecoveryAction.findReplacementSource => 'Find a replacement',
    };

/// `waitAutomatically` is the one action that is not something to press:
/// the app is already doing it, and offering a button would invite the
/// reader to do work the app has taken on.
bool isPressable(RecoveryAction action) =>
    action != RecoveryAction.waitAutomatically;
