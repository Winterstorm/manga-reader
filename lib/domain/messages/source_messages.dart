/// Every dead end has an exit (Principle III).
///
/// This is data, not widgets. The feature that draws these screens does not
/// exist yet, and the wording must not wait for it — the empty-state table in
/// the specification is a requirement, and a requirement that lives only in a
/// design file gets softened the first time a layout is awkward.
///
/// Two rules hold for every entry, and `source_message_test` enforces both:
/// at least one concrete action, and no status code, exception name or stack
/// trace anywhere in what a person reads.
library;

import '../model/source_failure.dart';

/// Something the user can actually do next. Named by intent, not by widget,
/// so the UI feature decides whether it is a button, a link or a menu item.
enum RecoveryAction {
  retry,
  switchSource,
  openDownloads,
  clearSearch,
  adjustFilters,
  openSourceSettings,
  checkForAppUpdate,
  removeExtension,
  signIn,
  completeVerification,
  waitAutomatically,
  openContentSetting,
  findReplacementSource,
}

class UserMessage {
  const UserMessage({
    required this.headline,
    required this.body,
    required this.actions,
  });

  /// Short, and about the user's situation rather than the system's state.
  final String headline;
  final String body;
  final List<RecoveryAction> actions;
}

/// Situations that are not failures: an empty shelf is not an error.
enum EmptySituation {
  noResultsForQuery,
  noResultsForFilters,
  everySourceHiddenByContentSetting,
  restoredPackageUnavailable,

  /// A chapter that exists and has nothing in it.
  ///
  /// Common rather than exotic: a chapter often appears in a listing
  /// before its pages are uploaded. It is emphatically not a failure,
  /// and showing it as one would tell a reader a source is broken when
  /// it is simply early.
  chapterHasNoPages,

  /// The end of the last chapter a source has.
  ///
  /// Not an error and not an empty result: the reader has arrived
  /// somewhere, and needs to be told so rather than finding that
  /// nothing happens.
  endOfLastChapter,

  /// Nothing to browse at all: no embedded source and nothing
  /// installed.
  ///
  /// Settled decision 5 says this should be unreachable — a default
  /// source ships in the binary — and for a while it was. It became
  /// reachable when the embedded source was removed for not
  /// answering, and it stays reachable afterwards because a reader can
  /// legitimately disable or remove everything. A state that is
  /// supposed to be impossible still needs words the day it happens.
  noSourcesAvailable,
}

abstract final class SourceMessages {
  /// The `{source}` placeholder is substituted by the UI, so the catalogue
  /// stays free of string concatenation and stays translatable later.
  static UserMessage forFailure(SourceFailure failure) => switch (failure) {
        NoConnectivity() => const UserMessage(
            headline: "You're offline",
            body: 'New titles need a connection. What you already downloaded '
                'is still here.',
            actions: <RecoveryAction>[
              RecoveryAction.retry,
              RecoveryAction.openDownloads,
            ],
          ),
        SourceUnreachable() => const UserMessage(
            headline: "{source} isn't responding",
            body: 'The source may be down for everyone, or just for now.',
            actions: <RecoveryAction>[
              RecoveryAction.retry,
              RecoveryAction.switchSource,
              RecoveryAction.openSourceSettings,
            ],
          ),
        Throttled() => const UserMessage(
            headline: '{source} is asking us to slow down',
            body: 'Waiting a moment before trying again. Nothing is broken.',
            actions: <RecoveryAction>[
              RecoveryAction.waitAutomatically,
              RecoveryAction.switchSource,
            ],
          ),
        HumanVerificationRequired() => const UserMessage(
            headline: "{source} wants to check you're a person",
            body: 'It only takes a moment, and it happens rarely.',
            actions: <RecoveryAction>[
              RecoveryAction.completeVerification,
              RecoveryAction.switchSource,
            ],
          ),
        SignInRequired() => const UserMessage(
            headline: '{source} needs you to sign in',
            body: 'This source only shows this content to people with an '
                'account.',
            actions: <RecoveryAction>[
              RecoveryAction.signIn,
              RecoveryAction.switchSource,
            ],
          ),
        SignInExpired() => const UserMessage(
            headline: 'Your sign-in for {source} has expired',
            body: 'Signing in again will bring your content back.',
            actions: <RecoveryAction>[
              RecoveryAction.signIn,
              RecoveryAction.switchSource,
            ],
          ),
        // Deliberately says nothing about parsing, schemas or validation.
        // From where the user stands this is the source misbehaving, and
        // that is all they can act on.
        UnusableResponse() => const UserMessage(
            headline: "{source} sent something we couldn't read",
            body: 'This usually means the source changed and needs an update.',
            actions: <RecoveryAction>[
              RecoveryAction.retry,
              RecoveryAction.switchSource,
              RecoveryAction.openSourceSettings,
            ],
          ),
        // Cancellation is the user's own doing, so it gets no scolding and
        // no alarm — but it still gets a way forward.
        Cancelled() => const UserMessage(
            headline: 'Stopped',
            body: 'That request was cancelled.',
            actions: <RecoveryAction>[RecoveryAction.retry],
          ),
      };

  static UserMessage forEmpty(EmptySituation situation) => switch (situation) {
        EmptySituation.noResultsForQuery => const UserMessage(
            headline: 'No titles match that search',
            body: 'Different sources carry different catalogues.',
            actions: <RecoveryAction>[
              RecoveryAction.clearSearch,
              RecoveryAction.switchSource,
            ],
          ),
        EmptySituation.noResultsForFilters => const UserMessage(
            headline: 'No titles match those filters',
            body: 'Loosening one of them usually helps.',
            actions: <RecoveryAction>[
              RecoveryAction.adjustFilters,
              RecoveryAction.clearSearch,
            ],
          ),
        EmptySituation.everySourceHiddenByContentSetting => const UserMessage(
            headline: 'Your sources are hidden',
            body: 'You have sources installed, but your content setting is '
                'hiding them.',
            actions: <RecoveryAction>[
              RecoveryAction.openContentSetting,
            ],
          ),
        EmptySituation.chapterHasNoPages => const UserMessage(
            headline: 'This chapter has no pages yet',
            body: 'Chapters sometimes appear before their pages are '
                'uploaded. It may be worth checking again later.',
            actions: <RecoveryAction>[
              RecoveryAction.retry,
              RecoveryAction.switchSource,
            ],
          ),
        EmptySituation.endOfLastChapter => const UserMessage(
            headline: "You're up to date",
            body: 'This is the end of the last chapter {source} has.',
            actions: <RecoveryAction>[
              RecoveryAction.retry,
            ],
          ),
        EmptySituation.noSourcesAvailable => const UserMessage(
            headline: 'No sources are set up',
            body: 'Sources are where titles come from, and this app needs '
                'at least one to show you anything.',
            actions: <RecoveryAction>[
              RecoveryAction.openSourceSettings,
            ],
          ),
        EmptySituation.restoredPackageUnavailable => const UserMessage(
            headline: "{source} isn't available any more",
            body: 'The titles you saved from it are still here, marked '
                'unavailable.',
            actions: <RecoveryAction>[
              RecoveryAction.findReplacementSource,
            ],
          ),
      };
}
