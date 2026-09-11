/// Host-enforced rate limiting (FR-013a to FR-013d).
///
/// This lives below anything an extension can reach. The host API hands an
/// extension a `get`, never a client, so there is no object it could hold to
/// route around this class — and the ceilings below are absolute, so a
/// manifest cannot raise them either.
///
/// Lanes are per source *and* per request kind because the two have opposite
/// shapes. A search is one expensive, occasional call to a service that will
/// ban us for hammering it. A chapter is twenty images that must arrive
/// nearly at once or the reader misses its preload budget. One number cannot
/// serve both without being wrong for one of them.
library;

import 'dart:async';
import 'dart:collection';

// clock.now() rather than DateTime.now(), so the spacing logic can be tested
// on virtual time. Timing code that can only be tested by really waiting
// gets deleted the first time someone is in a hurry.
import 'package:clock/clock.dart';

import '../../domain/model/identifiers.dart';

enum RequestKind { metadata, pageImage }

enum PolicyOrigin { byDefault, declared, clamped }

/// What a source asks for in its manifest.
class LaneRequest {
  const LaneRequest({required this.maxInFlight, required this.maxPerSecond});

  final int maxInFlight;
  final double maxPerSecond;
}

/// What the host actually enforces.
class LanePolicy {
  const LanePolicy({
    required this.maxInFlight,
    required this.maxPerSecond,
    required this.origin,
  });

  final int maxInFlight;
  final double maxPerSecond;
  final PolicyOrigin origin;

  Duration get minimumInterval => maxPerSecond <= 0
      ? Duration.zero
      : Duration(microseconds: (1000000 / maxPerSecond).round());
}

/// Reported whenever a declared limit is cut down to the ceiling, so the user
/// can see it happened (FR-013b).
typedef ClampListener = void Function(
  SourceId source,
  RequestKind kind,
  LaneRequest asked,
  LanePolicy applied,
);

class RateLimiter {
  const RateLimiter({ClampListener? onClamp}) : _onClamp = onClamp;

  final ClampListener? _onClamp;

  /// Conservative, because being banned by a source costs every user of the
  /// app and being slightly slow costs one page turn.
  static const Map<RequestKind, LanePolicy> _defaults =
      <RequestKind, LanePolicy>{
    RequestKind.metadata: LanePolicy(
      maxInFlight: 2,
      maxPerSecond: 1,
      origin: PolicyOrigin.byDefault,
    ),
    RequestKind.pageImage: LanePolicy(
      maxInFlight: 6,
      maxPerSecond: 12,
      origin: PolicyOrigin.byDefault,
    ),
  };

  /// Absolute. No manifest, and no sequence of manifests, gets past these.
  static const Map<RequestKind, LaneRequest> _ceilings =
      <RequestKind, LaneRequest>{
    RequestKind.metadata: LaneRequest(maxInFlight: 4, maxPerSecond: 2),
    RequestKind.pageImage: LaneRequest(maxInFlight: 8, maxPerSecond: 20),
  };

  static final Map<SourceId, Map<RequestKind, LanePolicy>> _policies =
      <SourceId, Map<RequestKind, LanePolicy>>{};
  static final Map<SourceId, Map<RequestKind, _Lane>> _lanes =
      <SourceId, Map<RequestKind, _Lane>>{};
  static final Map<SourceId, DateTime> _pausedUntil = <SourceId, DateTime>{};

  /// Test seam: forget every source's state.
  static void resetAll() {
    _policies.clear();
    _lanes.clear();
    _pausedUntil.clear();
  }

  LanePolicy policyFor(SourceId source, RequestKind kind) =>
      _policies[source]?[kind] ?? _defaults[kind]!;

  /// Applies a source's declared limits, clamped to the ceiling.
  void declare(SourceId source, RequestKind kind, LaneRequest asked) {
    final LaneRequest ceiling = _ceilings[kind]!;
    final bool clamped = asked.maxInFlight > ceiling.maxInFlight ||
        asked.maxPerSecond > ceiling.maxPerSecond;
    final LanePolicy applied = LanePolicy(
      maxInFlight: asked.maxInFlight.clamp(1, ceiling.maxInFlight),
      maxPerSecond: asked.maxPerSecond <= 0
          ? ceiling.maxPerSecond
          : (asked.maxPerSecond > ceiling.maxPerSecond
              ? ceiling.maxPerSecond
              : asked.maxPerSecond),
      origin: clamped ? PolicyOrigin.clamped : PolicyOrigin.declared,
    );
    (_policies[source] ??= <RequestKind, LanePolicy>{})[kind] = applied;
    _lanes[source]?.remove(kind);
    if (clamped) {
      _onClamp?.call(source, kind, asked, applied);
    }
  }

  /// Honours a source's throttling response. Only this source waits
  /// (FR-013c).
  void pause(SourceId source, Duration penalty) {
    final DateTime until = clock.now().add(penalty);
    final DateTime? existing = _pausedUntil[source];
    if (existing == null || until.isAfter(existing)) {
      _pausedUntil[source] = until;
    }
  }

  /// Runs [action] when its lane allows it.
  Future<T> run<T>(
    SourceId source,
    RequestKind kind,
    Future<T> Function() action,
  ) {
    final _Lane lane = (_lanes[source] ??= <RequestKind, _Lane>{})
        .putIfAbsent(kind, () => _Lane(() => policyFor(source, kind)));
    return lane.add(action, () => _pausedUntil[source]);
  }
}

/// One source's one kind of request: a concurrency gate and a minimum
/// spacing, serviced in arrival order.
class _Lane {
  _Lane(this._policy);

  final LanePolicy Function() _policy;
  final Queue<void Function()> _waiting = Queue<void Function()>();
  int _active = 0;
  DateTime? _lastStart;

  Future<T> add<T>(
    Future<T> Function() action,
    DateTime? Function() pausedUntil,
  ) {
    final Completer<T> completer = Completer<T>();
    _waiting.add(() {
      _active++;
      action().then(completer.complete).catchError((Object e, StackTrace s) {
        completer.completeError(e, s);
      }).whenComplete(() {
        _active--;
        _pump(pausedUntil);
      });
    });
    _pump(pausedUntil);
    return completer.future;
  }

  void _pump(DateTime? Function() pausedUntil) {
    if (_waiting.isEmpty) {
      return;
    }
    final LanePolicy policy = _policy();
    if (_active >= policy.maxInFlight) {
      return;
    }

    final DateTime now = clock.now();

    final DateTime? paused = pausedUntil();
    if (paused != null && paused.isAfter(now)) {
      _scheduleRetry(paused.difference(now), pausedUntil);
      return;
    }

    final DateTime? last = _lastStart;
    if (last != null) {
      final Duration since = now.difference(last);
      if (since < policy.minimumInterval) {
        _scheduleRetry(policy.minimumInterval - since, pausedUntil);
        return;
      }
    }

    _lastStart = now;
    _waiting.removeFirst()();
    // More may be admissible immediately if the lane allows concurrency.
    _pump(pausedUntil);
  }

  bool _retryScheduled = false;

  void _scheduleRetry(Duration delay, DateTime? Function() pausedUntil) {
    if (_retryScheduled) {
      return;
    }
    _retryScheduled = true;
    Timer(delay, () {
      _retryScheduled = false;
      _pump(pausedUntil);
    });
  }
}
