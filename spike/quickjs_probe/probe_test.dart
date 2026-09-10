// THROWAWAY. This file exists to answer T007 and is deleted afterwards.
// It is not the design of the runtime; it is the evidence that the design is
// possible. Nothing here should be copied into lib/ without being rewritten.
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';

import 'package:ffi/ffi.dart';
import 'package:flutter_test/flutter_test.dart';

const int kOk = 0, kThrew = 1, kTimeout = 2, kOom = 3;
const int kMemoryLimit = 32 * 1024 * 1024;
const int kStackSize = 1024 * 1024;

typedef _NewC = Pointer<Void> Function(Size, Size);
typedef _NewD = Pointer<Void> Function(int, int);
typedef _FreeC = Void Function(Pointer<Void>);
typedef _FreeD = void Function(Pointer<Void>);
typedef _EvalC = Int32 Function(
    Pointer<Void>, Pointer<Utf8>, Int64, Pointer<Pointer<Utf8>>);
typedef _EvalD = int Function(
    Pointer<Void>, Pointer<Utf8>, int, Pointer<Pointer<Utf8>>);
typedef _FreeStrC = Void Function(Pointer<Utf8>);
typedef _FreeStrD = void Function(Pointer<Utf8>);

class Probe {
  Probe._(this._lib, this._box);

  factory Probe.open({int memoryLimit = kMemoryLimit}) {
    final lib = DynamicLibrary.open(_libraryPath());
    final make = lib.lookupFunction<_NewC, _NewD>('qjs_new');
    final box = make(memoryLimit, kStackSize);
    if (box == nullptr) throw StateError('runtime creation failed');
    return Probe._(lib, box);
  }

  final DynamicLibrary _lib;
  final Pointer<Void> _box;

  static String _libraryPath() {
    final base = 'spike/quickjs_probe/build/libqjsprobe';
    if (Platform.isMacOS) return '$base.dylib';
    if (Platform.isWindows) return 'spike/quickjs_probe/build/qjsprobe.dll';
    return '$base.so';
  }

  ({int code, String? out}) eval(String code, {int timeoutMs = 0}) {
    final evalFn = _lib.lookupFunction<_EvalC, _EvalD>('qjs_eval');
    final freeStr = _lib.lookupFunction<_FreeStrC, _FreeStrD>('qjs_free_str');
    final codePtr = code.toNativeUtf8();
    final outPtr = calloc<Pointer<Utf8>>();
    try {
      final rc = evalFn(_box, codePtr, timeoutMs, outPtr);
      String? out;
      if (outPtr.value != nullptr) {
        out = outPtr.value.toDartString();
        freeStr(outPtr.value);
      }
      return (code: rc, out: out);
    } finally {
      calloc.free(codePtr);
      calloc.free(outPtr);
    }
  }

  void dispose() => _lib.lookupFunction<_FreeC, _FreeD>('qjs_free')(_box);
}

void main() {
  final results = <String, String>{};

  tearDownAll(() {
    final buffer = StringBuffer('\n=== T007 SPIKE RESULTS (${Platform.operatingSystem}) ===\n');
    results.forEach((k, v) => buffer.writeln('$k: $v'));
    // ignore: avoid_print
    print(buffer);
  });

  test('C1 the runtime loads and evaluates', () {
    final p = Probe.open();
    final r = p.eval('1 + 1');
    expect(r.code, kOk);
    expect(r.out, '2');
    p.dispose();
    results['C1 load+eval'] = 'ok';
  });

  test('C2 an infinite loop is terminated inside 110% of its deadline', () {
    final p = Probe.open();
    const deadlineMs = 5000;
    final sw = Stopwatch()..start();
    final r = p.eval('while (true) {}', timeoutMs: deadlineMs);
    sw.stop();
    p.dispose();

    expect(r.code, kTimeout, reason: 'expected the interrupt handler to fire');
    expect(sw.elapsedMilliseconds, lessThan((deadlineMs * 1.1).round()));
    results['C2 deadline'] =
        'terminated in ${sw.elapsedMilliseconds} ms (budget ${(deadlineMs * 1.1).round()} ms)';
  });

  test('C3 breaching the memory ceiling kills one runtime, not its neighbour',
      () {
    final victim = Probe.open();
    final bystander = Probe.open();

    final before = bystander.eval('40 + 2');
    expect(before.code, kOk);

    // Grow until the 32 MB ceiling refuses.
    final r = victim.eval(
      'const a = []; for (;;) { a.push(new Uint8Array(1024 * 256)); }',
      timeoutMs: 20000,
    );
    expect(r.code, anyOf(kOom, kThrew),
        reason: 'the ceiling must refuse the allocation, not the OS');

    final after = bystander.eval('40 + 2');
    expect(after.code, kOk, reason: 'the neighbour must be untouched');
    expect(after.out, '42');

    victim.dispose();
    bystander.dispose();
    results['C3 memory ceiling'] =
        'victim rc=${r.code} (${r.out?.split('\n').first}); neighbour still answered 42';
  });

  test('C4 a hostile loop on another isolate does not stall this one',
      () async {
    // Proxy for the frame budget: a real frame measurement needs a running
    // app and belongs to T038. What this proves is the precondition — the
    // hostile loop runs somewhere that cannot block the UI isolate.
    const budgetMs = 16.6;
    final receive = ReceivePort();
    final done = Isolate.spawn(_hostileLoop, receive.sendPort);

    final gaps = <int>[];
    final sw = Stopwatch()..start();
    var last = 0;
    while (sw.elapsedMilliseconds < 10000) {
      await Future<void>.delayed(const Duration(milliseconds: 16));
      final now = sw.elapsedMilliseconds;
      gaps.add(now - last);
      last = now;
    }
    sw.stop();
    receive.close();
    (await done).kill(priority: Isolate.immediate);

    // Timer granularity means gaps cluster just above 16 ms; what would show a
    // stall is a gap far beyond the budget.
    final overBudget = gaps.where((g) => g > budgetMs * 3).length;
    expect(overBudget, 0,
        reason: 'the hostile isolate stalled the measuring isolate');
    final worst = gaps.reduce((a, b) => a > b ? a : b);
    results['C4 isolate isolation (proxy)'] =
        '${gaps.length} ticks over 10 s, worst gap ${worst} ms, '
        '0 beyond 3x the ${budgetMs} ms budget';
  });

  test('C5 the reference payload round-trips inside the 50 ms p95 budget', () {
    final payload =
        File('test/fixtures/recorded/listing_reference.json').readAsStringSync();
    expect(payload.length, greaterThan(50 * 1024 - 2048));

    final p = Probe.open();
    // What an extension actually does: receive a body, parse it, map it to the
    // contract's shape, hand back JSON.
    p.eval('''
      globalThis.parseListing = function (raw) {
        const doc = JSON.parse(raw);
        return JSON.stringify({
          items: doc.data.map(function (d) {
            return {
              titleId: d.id,
              name: d.title,
              coverRef: d.coverUrl,
              tags: d.tags,
              status: d.status,
            };
          }),
          hasMore: doc.offset + doc.limit < doc.total,
          nextCursor: doc.offset + doc.limit,
        });
      };
    ''');

    final encoded = jsonEncode(payload);
    final samples = <int>[];
    for (var i = 0; i < 100; i++) {
      final sw = Stopwatch()..start();
      final r = p.eval('parseListing($encoded)');
      sw.stop();
      expect(r.code, kOk, reason: r.out);
      if (i == 0) {
        final decoded = jsonDecode(r.out!) as Map<String, dynamic>;
        expect((decoded['items'] as List<dynamic>).length, 20);
        expect(decoded['hasMore'], isTrue);
      }
      samples.add(sw.elapsedMicroseconds);
    }
    p.dispose();

    samples.sort();
    final p95 = samples[(samples.length * 0.95).floor()] / 1000.0;
    final median = samples[samples.length ~/ 2] / 1000.0;
    expect(p95, lessThan(50.0));
    results['C5 overhead'] =
        'p95 ${p95.toStringAsFixed(2)} ms, median ${median.toStringAsFixed(2)} ms '
        'over 100 iterations of a ${(payload.length / 1024).round()} KB payload '
        '(budget 50 ms)';
  });
}

void _hostileLoop(SendPort port) {
  final probe = Probe.open();
  probe.eval('while (true) {}', timeoutMs: 12000);
  probe.dispose();
}
