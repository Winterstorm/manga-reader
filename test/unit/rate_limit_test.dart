/// The host's rate limiting, which extensions cannot reach around (FR-013d).
///
/// These run on virtual time. A test that really waits a second per request
/// gets deleted the first time someone is in a hurry, and then the only thing
/// standing between the project and a banned IP is a comment.
library;

import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/data/http/rate_limiter.dart';
import 'package:manga_reader/domain/model/identifiers.dart';

const SourceId sourceA = SourceId('io.example.a');
const SourceId sourceB = SourceId('io.example.b');

void main() {
  // Lane state is process-wide, because a source's budget is a property of
  // the source and not of whoever happens to hold a client.
  setUp(RateLimiter.resetAll);

  group('defaults', () {
    test('metadata allows 2 in flight and 1 per second', () {
      final LanePolicy policy =
          const RateLimiter().policyFor(sourceA, RequestKind.metadata);
      expect(policy.maxInFlight, 2);
      expect(policy.maxPerSecond, 1);
      expect(policy.origin, PolicyOrigin.byDefault);
    });

    test('page images get a wider lane so preload is reachable', () {
      final LanePolicy policy =
          const RateLimiter().policyFor(sourceA, RequestKind.pageImage);
      expect(policy.maxInFlight, 6);
      expect(policy.maxInFlight, greaterThanOrEqualTo(4),
          reason: 'the reader preloads 3 forward and 1 back');
    });
  });

  group('concurrency', () {
    test('never more than maxInFlight run at once', () {
      fakeAsync((FakeAsync async) {
        final RateLimiter limiter = RateLimiter();
        int active = 0;
        int peak = 0;
        for (int i = 0; i < 10; i++) {
          limiter.run<void>(sourceA, RequestKind.metadata, () async {
            active++;
            peak = peak > active ? peak : active;
            await Future<void>.delayed(const Duration(milliseconds: 100));
            active--;
          });
        }
        async.elapse(const Duration(seconds: 30));
        expect(peak, lessThanOrEqualTo(2));
      });
    });

    test('page images and metadata do not compete for the same lane', () {
      fakeAsync((FakeAsync async) {
        final RateLimiter limiter = RateLimiter();
        int imagesDone = 0;
        // Saturate metadata first; images must not be stuck behind it.
        for (int i = 0; i < 6; i++) {
          limiter.run<void>(sourceA, RequestKind.metadata,
              () => Future<void>.delayed(const Duration(seconds: 5)));
        }
        for (int i = 0; i < 6; i++) {
          limiter.run<void>(sourceA, RequestKind.pageImage, () async {
            await Future<void>.delayed(const Duration(milliseconds: 50));
            imagesDone++;
          });
        }
        async.elapse(const Duration(milliseconds: 600));
        expect(imagesDone, 6,
            reason: 'images waited behind the metadata lane');
      });
    });
  });

  group('rate', () {
    test('metadata requests are spaced at least a second apart', () {
      fakeAsync((FakeAsync async) {
        final RateLimiter limiter = RateLimiter();
        // clock.now(), not a Stopwatch: fake_async virtualises the zone
        // clock, but a Stopwatch keeps measuring real time, which under
        // virtual time makes every request look simultaneous.
        final DateTime origin = clock.now();
        final List<Duration> starts = <Duration>[];
        for (int i = 0; i < 4; i++) {
          limiter.run<void>(sourceA, RequestKind.metadata, () async {
            starts.add(clock.now().difference(origin));
          });
        }
        async.elapse(const Duration(seconds: 10));
        expect(starts.length, 4);
        for (int i = 1; i < starts.length; i++) {
          expect(
            (starts[i] - starts[i - 1]).inMilliseconds,
            greaterThanOrEqualTo(1000),
            reason: 'request $i started too soon after ${i - 1}',
          );
        }
      });
    });
  });

  group('isolation between sources', () {
    test('throttling one source does not slow another', () {
      fakeAsync((FakeAsync async) {
        final RateLimiter limiter = RateLimiter();
        limiter.pause(sourceA, const Duration(seconds: 30));
        bool bDone = false;
        limiter.run<void>(sourceB, RequestKind.metadata, () async {
          bDone = true;
        });
        async.elapse(const Duration(seconds: 2));
        expect(bDone, isTrue, reason: 'source B paid for source A\'s penalty');
      });
    });

    test('a paused source resumes only after its penalty', () {
      fakeAsync((FakeAsync async) {
        final RateLimiter limiter = RateLimiter();
        limiter.pause(sourceA, const Duration(seconds: 30));
        bool done = false;
        limiter.run<void>(sourceA, RequestKind.metadata, () async {
          done = true;
        });
        async.elapse(const Duration(seconds: 29));
        expect(done, isFalse);
        async.elapse(const Duration(seconds: 2));
        expect(done, isTrue);
      });
    });
  });

  group('declared limits', () {
    test('a source may ask for less', () {
      final RateLimiter limiter = RateLimiter();
      limiter.declare(
        sourceA,
        RequestKind.metadata,
        const LaneRequest(maxInFlight: 1, maxPerSecond: 0.5),
      );
      final LanePolicy policy = limiter.policyFor(sourceA, RequestKind.metadata);
      expect(policy.maxInFlight, 1);
      expect(policy.maxPerSecond, 0.5);
      expect(policy.origin, PolicyOrigin.declared);
    });

    test('a source asking for more is clamped, and the clamp is recorded', () {
      // FR-013b: never silently honoured. An extension that asks for 100 in
      // flight is either mistaken or hostile, and both cases are worth a line
      // in a log the user can read.
      final List<String> clamps = <String>[];
      final RateLimiter limiter = RateLimiter(
        onClamp: (SourceId s, RequestKind k, LaneRequest asked, LanePolicy got) =>
            clamps.add('$s $k asked ${asked.maxInFlight}, got ${got.maxInFlight}'),
      );
      limiter.declare(
        sourceA,
        RequestKind.metadata,
        const LaneRequest(maxInFlight: 100, maxPerSecond: 1000),
      );
      final LanePolicy policy = limiter.policyFor(sourceA, RequestKind.metadata);
      expect(policy.maxInFlight, lessThanOrEqualTo(4));
      expect(policy.maxPerSecond, lessThanOrEqualTo(2));
      expect(policy.origin, PolicyOrigin.clamped);
      expect(clamps, hasLength(1));
    });

    test('the ceiling is absolute: repeated declarations cannot climb it', () {
      final RateLimiter limiter = RateLimiter();
      for (int i = 0; i < 5; i++) {
        limiter.declare(
          sourceA,
          RequestKind.metadata,
          const LaneRequest(maxInFlight: 50, maxPerSecond: 50),
        );
      }
      expect(
        limiter.policyFor(sourceA, RequestKind.metadata).maxInFlight,
        lessThanOrEqualTo(4),
      );
    });
  });
}
