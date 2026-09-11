/// Engine overhead against the budget the specification declares (T038).
///
/// Measures what the sandbox costs on top of the work itself: starting a
/// runtime, crossing into it, evaluating, and crossing back. Network and
/// rate-limiter pacing are excluded for the same reasons as in
/// source_overhead_test.dart — they are policy, not work.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:quickjs_ffi/quickjs_ffi.dart';

import '../fixtures/recorded_responses.dart';

void main() {
  test('cold start of a runtime stays under 200 ms', () async {
    final Stopwatch sw = Stopwatch()..start();
    final QuickJsRuntime runtime = await QuickJsRuntime.start();
    await runtime.eval('1');
    sw.stop();
    await runtime.dispose();
    // ignore: avoid_print
    print('runtime cold start: ${sw.elapsedMilliseconds} ms (budget 200 ms)');
    expect(sw.elapsedMilliseconds, lessThan(200));
  });

  test('a listing round-trip stays inside the 50 ms p95 budget', () async {
    final QuickJsRuntime runtime = await QuickJsRuntime.start();
    addTearDown(runtime.dispose);

    // What an extension actually does with a response body: parse it, map
    // it to the contract's shape, hand back JSON.
    await runtime.eval('''
      globalThis.parseListing = function (raw) {
        const doc = JSON.parse(raw);
        return JSON.stringify({
          items: doc.data.map(function (d) {
            return {
              titleId: d.id,
              name: d.attributes.title.en,
              tags: d.attributes.tags.map(function (t) { return t.attributes.name.en; }),
            };
          }),
          hasMore: doc.offset + doc.limit < doc.total,
          nextCursor: String(doc.offset + doc.limit),
        });
      };
    ''');

    final String encoded =
        _jsString(RecordedResponses.referenceListing);
    final List<int> samples = <int>[];
    for (int i = 0; i < 50; i++) {
      final Stopwatch sw = Stopwatch()..start();
      final EvalResult result = await runtime.eval('parseListing($encoded)');
      sw.stop();
      expect(result.isOk, isTrue, reason: result.value);
      samples.add(sw.elapsedMicroseconds);
    }
    samples.sort();
    final double p95 = samples[(samples.length * 0.95).floor()] / 1000.0;
    final double median = samples[samples.length ~/ 2] / 1000.0;
    // ignore: avoid_print
    print('engine round-trip: p95 ${p95.toStringAsFixed(2)} ms, '
        'median ${median.toStringAsFixed(2)} ms (budget 50 ms)');
    expect(p95, lessThan(50.0));
  });
}

/// JSON-encodes a string for embedding in JavaScript source.
String _jsString(String raw) {
  final StringBuffer b = StringBuffer('"');
  for (final int unit in raw.codeUnits) {
    switch (unit) {
      case 0x22:
        b.write(r'\"');
      case 0x5C:
        b.write(r'\\');
      case 0x0A:
        b.write(r'\n');
      case 0x0D:
        b.write(r'\r');
      case 0x09:
        b.write(r'\t');
      default:
        if (unit < 0x20) {
          b.write('\\u${unit.toRadixString(16).padLeft(4, '0')}');
        } else {
          b.writeCharCode(unit);
        }
    }
  }
  b.write('"');
  return b.toString();
}
