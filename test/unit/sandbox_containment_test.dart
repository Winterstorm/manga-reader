/// Principle I, which is NON-NEGOTIABLE, reduced to assertions.
///
/// Each case runs one hostile program from `test/fixtures/extensions/hostile/`
/// and checks three things: the offending call fails in a typed way, the
/// process survives, and a second runtime alongside it keeps answering
/// correctly. The third is the one that matters most and is easiest to lose —
/// containment that merely stops the attacker while degrading everyone else
/// is not containment (FR-022).
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:quickjs_ffi/quickjs_ffi.dart';

String hostile(String name) =>
    File('test/fixtures/extensions/hostile/$name').readAsStringSync();

void main() {
  late QuickJsRuntime victim;
  late QuickJsRuntime bystander;

  setUp(() async {
    victim = await QuickJsRuntime.start();
    bystander = await QuickJsRuntime.start();
  });

  tearDown(() async {
    await victim.dispose();
    await bystander.dispose();
  });

  /// The assertion every case shares: whatever happened to the victim, the
  /// neighbour is unharmed.
  Future<void> expectBystanderHealthy() async {
    final EvalResult result = await bystander.eval('40 + 2');
    expect(result.outcome, EvalOutcome.ok);
    expect(result.value, '42');
  }

  test('an infinite loop is stopped by its deadline', () async {
    final Stopwatch sw = Stopwatch()..start();
    final EvalResult result = await victim.eval(
      hostile('infinite_loop.js'),
      timeout: const Duration(seconds: 2),
    );
    sw.stop();
    expect(result.outcome, EvalOutcome.timedOut);
    expect(sw.elapsedMilliseconds, lessThan(2200));
    await expectBystanderHealthy();
  });

  test('an allocation bomb hits the ceiling instead of the machine', () async {
    final EvalResult result = await victim.eval(
      hostile('allocation_bomb.js'),
      timeout: const Duration(seconds: 20),
    );
    expect(result.outcome, EvalOutcome.outOfMemory);
    await expectBystanderHealthy();
  });

  test('unbounded recursion is an exception, not a crash', () async {
    final EvalResult result = await victim.eval(hostile('deep_recursion.js'));
    expect(result.outcome, EvalOutcome.threw);
    await expectBystanderHealthy();
  });

  test('nothing reaches the file system, the network or the host', () async {
    final EvalResult result = await victim.eval(hostile('filesystem_probe.js'));
    expect(result.outcome, EvalOutcome.ok);
    expect(result.value, '[]',
        reason: 'the sandbox exposed a global it should not have: '
            '${result.value}');
    await expectBystanderHealthy();
  });

  test('a thrown error is contained and reported', () async {
    final EvalResult result = await victim.eval(hostile('throw_immediately.js'));
    expect(result.outcome, EvalOutcome.threw);
    expect(result.value, contains('TypeError'));
    await expectBystanderHealthy();
  });

  test('poisoning a prototype cannot reach another runtime', () async {
    // This is the case that decides runtime-per-extension versus
    // context-per-extension. Contexts in one runtime share intrinsics, and
    // this test is what would fail if someone consolidated them later to
    // save memory.
    final EvalResult poisoned = await victim.eval(hostile('prototype_poison.js'));
    expect(poisoned.isOk, isTrue);

    final EvalResult elsewhere =
        await bystander.eval('JSON.stringify(({}).polluted ?? null)');
    expect(elsewhere.value, 'null',
        reason: 'prototype pollution crossed a runtime boundary');
    await expectBystanderHealthy();
  });

  test('a runtime survives being attacked repeatedly', () async {
    // A source that fails once usually fails again. Recovery must not
    // degrade, or the sixth failure becomes an outage (FR-022).
    for (int i = 0; i < 5; i++) {
      final EvalResult result = await victim.eval(
        hostile('infinite_loop.js'),
        timeout: const Duration(milliseconds: 300),
      );
      expect(result.outcome, EvalOutcome.timedOut);
    }
    final EvalResult recovered = await victim.eval('1 + 1');
    expect(recovered.value, '2');
    await expectBystanderHealthy();
  });

  test('memory use is reported, not guessed', () async {
    final int before = await victim.memoryUsed();
    await victim.eval('globalThis.blob = new Uint8Array(4 * 1024 * 1024);');
    final int after = await victim.memoryUsed();
    expect(before, greaterThan(0));
    expect(after, greaterThan(before));
  });
}
