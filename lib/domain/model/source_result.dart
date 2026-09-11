/// The result of a source operation: a value or a typed failure, never a
/// thrown exception for an expected condition.
library;

import 'package:meta/meta.dart';

import 'source_failure.dart';

@immutable
sealed class SourceResult<T> {
  const SourceResult();

  /// Convenience for callers that only care about the happy path; returns null
  /// on failure rather than throwing.
  T? get valueOrNull => switch (this) {
        Ok<T>(:final T value) => value,
        Failed<T>() => null,
      };
}

final class Ok<T> extends SourceResult<T> {
  const Ok(this.value);

  final T value;
}

final class Failed<T> extends SourceResult<T> {
  const Failed(this.failure);

  final SourceFailure failure;
}
