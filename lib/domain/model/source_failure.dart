/// Why an operation did not succeed.
///
/// This is a sealed hierarchy rather than an exception with a message, because
/// FR-005 requires callers to act on the *kind* of failure without parsing
/// text. Sealing it means the compiler, not a code review, is what notices
/// when a new case is added and a caller forgets to handle it.
library;

import 'package:meta/meta.dart';

@immutable
sealed class SourceFailure {
  const SourceFailure();
}

/// The device cannot reach the network at all. Distinct from the source being
/// broken, because the recovery the user is offered is different.
final class NoConnectivity extends SourceFailure {
  const NoConnectivity();
}

/// The source answered with something unusable, or did not answer.
final class SourceUnreachable extends SourceFailure {
  const SourceUnreachable({this.cause});

  /// For the diagnostic log only. Never shown to a user (FR-004 of the spec's
  /// empty-state rules: no status codes, no exception names).
  final String? cause;
}

/// The source asked us to slow down. Not a failure of the source and not of
/// the user; the app waits.
final class Throttled extends SourceFailure {
  const Throttled({required this.retryAfter});

  final Duration retryAfter;
}

/// A person must complete a verification check before this source will answer.
/// Produced from Phase 1; its resolution flow arrives in the deferred Phase 4.
final class HumanVerificationRequired extends SourceFailure {
  const HumanVerificationRequired();
}

/// The source requires an account. Phase 4 resolves it; until then it is
/// surfaced honestly rather than disguised as a generic error.
final class SignInRequired extends SourceFailure {
  const SignInRequired();
}

/// There was a stored sign-in and it no longer works.
final class SignInExpired extends SourceFailure {
  const SignInExpired();
}

/// The response reached us but failed validation at the boundary, so it never
/// became domain data (FR-023).
final class UnusableResponse extends SourceFailure {
  const UnusableResponse({required this.detail});

  /// Diagnostic only.
  final String detail;
}

/// The caller cancelled. Not an error; callers usually ignore it.
final class Cancelled extends SourceFailure {
  const Cancelled();
}
