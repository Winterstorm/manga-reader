/// A source backed by extension code, presented as an ordinary
/// [SourceRepository].
///
/// Everything above this class is unable to tell that JavaScript is
/// involved, which is the whole of Principle II and the premise of SC-002.
/// Nothing here leaks an engine type upward: the runtime's outcomes become
/// [SourceFailure]s at this boundary and never travel further.
library;

import 'dart:convert';

import 'package:quickjs_ffi/quickjs_ffi.dart';

import '../../../domain/model/cancellation.dart';
import '../../../domain/model/chapter.dart';
import '../../../domain/model/identifiers.dart';
import '../../../domain/model/page_reference.dart';
import '../../../domain/model/paged_result.dart';
import '../../../domain/model/search_filter.dart';
import '../../../domain/model/source_failure.dart';
import '../../../domain/model/source_result.dart';
import '../../../domain/model/title.dart';
import '../../../domain/repository/source_repository.dart';
import '../../../engine/runtime/capability_log.dart';
import 'response_validator.dart';

class ExtensionSourceRepository implements SourceRepository {
  ExtensionSourceRepository({
    required this.id,
    required this.packageId,
    required QuickJsRuntime runtime,
    required CapabilityLog log,
    this.supportedFilters = const <FilterDefinition>[],
    this.callTimeout = const Duration(seconds: 15),
    SourceFailure? Function()? transportFailureProbe,
  })  : _runtime = runtime,
        _log = log,
        _transportFailure = transportFailureProbe,
        _validate = ResponseValidator(id);

  @override
  final SourceId id;

  final String packageId;

  @override
  final List<FilterDefinition> supportedFilters;

  final QuickJsRuntime _runtime;
  final CapabilityLog _log;
  final ResponseValidator _validate;
  final Duration callTimeout;

  /// Asks the host what actually went wrong, rather than inferring it from
  /// whatever the extension let escape.
  final SourceFailure? Function()? _transportFailure;

  /// The tail of the calls already admitted, so the next one waits for it.
  ///
  /// The host remembers one transport failure per extension, not one per
  /// call. Clearing it, evaluating, and reading it back must therefore
  /// happen without another call in between: otherwise a call that starts
  /// while an earlier one's failure is on its way back clears it, and the
  /// earlier call reports a network problem as an unreadable response.
  /// The runtime already runs one evaluation at a time, so queuing here
  /// spends no concurrency that existed.
  Future<void> _turn = Future<void>.value();

  @override
  Future<SourceResult<PagedResult<Title>>> popular({
    PageCursor? cursor,
    CancellationToken? cancel,
  }) =>
      _listing('popular', <String, Object?>{'cursor': cursor?.value}, cancel);

  @override
  Future<SourceResult<PagedResult<Title>>> latest({
    PageCursor? cursor,
    CancellationToken? cancel,
  }) =>
      _listing('latest', <String, Object?>{'cursor': cursor?.value}, cancel);

  @override
  Future<SourceResult<PagedResult<Title>>> search({
    required String query,
    List<FilterValue> filters = const <FilterValue>[],
    PageCursor? cursor,
    CancellationToken? cancel,
  }) =>
      _listing(
        'search',
        <String, Object?>{
          'query': query,
          'cursor': cursor?.value,
          'filters': <String, Object?>{
            for (final FilterValue f in filters) f.key: f.value,
          },
        },
        cancel,
      );

  Future<SourceResult<PagedResult<Title>>> _listing(
    String method,
    Map<String, Object?> args,
    CancellationToken? cancel,
  ) async =>
      _call<PagedResult<Title>>(method, args, cancel, _validate.titles);

  @override
  Future<SourceResult<Title>> details(
    TitleId id, {
    CancellationToken? cancel,
  }) async {
    final SourceResult<PagedResult<Title>> wrapped =
        await _call<PagedResult<Title>>(
      'details',
      <String, Object?>{'titleId': id.value},
      cancel,
      // Reuses the listing validator by wrapping a single entity, so one
      // set of rules governs both rather than two that can drift apart.
      (Object? raw) => _validate.titles(<String, Object?>{
        'items': <Object?>[raw],
        'hasMore': false,
      }),
    );
    return switch (wrapped) {
      Ok<PagedResult<Title>>(:final PagedResult<Title> value) =>
        value.items.isEmpty
            ? const Failed<Title>(
                UnusableResponse(detail: 'no title in the response'))
            : Ok<Title>(value.items.single),
      Failed<PagedResult<Title>>(:final SourceFailure failure) =>
        Failed<Title>(failure),
    };
  }

  @override
  Future<SourceResult<List<Chapter>>> chapters(
    TitleId id, {
    CancellationToken? cancel,
  }) =>
      _call<List<Chapter>>(
        'chapters',
        <String, Object?>{'titleId': id.value},
        cancel,
        (Object? raw) => _validate.chapters(raw, id),
      );

  @override
  Future<SourceResult<List<PageReference>>> pages(
    ChapterId id, {
    CancellationToken? cancel,
  }) =>
      _call<List<PageReference>>(
        'pages',
        <String, Object?>{'chapterId': id.value},
        cancel,
        _validate.pages,
      );

  /// The single path in and out of the sandbox.
  ///
  /// Cancellation is checked on both sides of the call: an already-cancelled
  /// token never enters the engine, and one cancelled while the engine was
  /// working discards the answer. Interrupting mid-execution is the
  /// deadline's job, not cancellation's — a user leaving a screen should not
  /// be able to tear down a runtime other calls are sharing.
  Future<SourceResult<T>> _call<T>(
    String method,
    Map<String, Object?> args,
    CancellationToken? cancel,
    SourceResult<T> Function(Object? decoded) validate,
  ) {
    final Future<SourceResult<T>> result = _turn.then(
      (_) => _callAlone<T>(method, args, cancel, validate),
    );
    _turn = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  /// One call with the sandbox to itself; only [_call] may invoke it.
  Future<SourceResult<T>> _callAlone<T>(
    String method,
    Map<String, Object?> args,
    CancellationToken? cancel,
    SourceResult<T> Function(Object? decoded) validate,
  ) async {
    if (cancel?.isCancelled ?? false) {
      return const Failed<Never>(Cancelled()) as SourceResult<T>;
    }
    _transportFailure?.call(); // clear anything left by a previous call

    final String expression =
        '__source.$method(${jsonEncode(jsonEncode(args))} === undefined '
        '? {} : JSON.parse(${jsonEncode(jsonEncode(args))}))'
        '.then(function (r) { return JSON.stringify(r); })';

    final EvalResult result =
        await _runtime.eval(expression, timeout: callTimeout);

    if (cancel?.isCancelled ?? false) {
      return const Failed<Never>(Cancelled()) as SourceResult<T>;
    }

    switch (result.outcome) {
      case EvalOutcome.ok:
        break;
      case EvalOutcome.timedOut:
        await _log.record(packageId, DeniedKind.deadlineExceeded);
        return const Failed<Never>(SourceUnreachable(cause: 'deadline'))
            as SourceResult<T>;
      case EvalOutcome.outOfMemory:
        await _log.record(packageId, DeniedKind.memoryCeilingExceeded);
        return const Failed<Never>(SourceUnreachable(cause: 'memory'))
            as SourceResult<T>;
      case EvalOutcome.stalled:
        return const Failed<Never>(SourceUnreachable(cause: 'stalled'))
            as SourceResult<T>;
      case EvalOutcome.threw:
        // A rejected request is a transport problem wearing an exception's
        // clothes. Reporting it as an unreadable response would tell an
        // offline user their source is broken.
        final SourceFailure? transport = _transportFailure?.call();
        if (transport != null) {
          return Failed<T>(transport);
        }
        await _log.record(packageId, DeniedKind.unusableResponse);
        return Failed<T>(
            const UnusableResponse(detail: 'the source failed while working'));
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(result.value ?? 'null');
    } on FormatException {
      await _log.record(packageId, DeniedKind.unusableResponse);
      return Failed<T>(
          const UnusableResponse(detail: 'the response was not readable'));
    }

    final SourceResult<T> validated = validate(decoded);
    if (validated is Failed<T>) {
      await _log.record(packageId, DeniedKind.unusableResponse);
    }
    return validated;
  }
}
