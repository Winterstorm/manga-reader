// THROWAWAY (T007). Runs the containment criteria on a real device or
// emulator, where the host test cannot reach. Deleted with the rest of the
// spike once T007 closes.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../spike/quickjs_probe/probe.dart';
import '../spike/quickjs_probe/reference_payload.g.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final Map<String, String> results = <String, String>{};

  tearDownAll(() {
    final StringBuffer b = StringBuffer('\n=== T007 DEVICE RESULTS ===\n');
    results.forEach((String k, String v) => b.writeln('$k: $v'));
    // ignore: avoid_print
    print(b);
  });

  testWidgets('C1 the runtime loads and evaluates on device', (_) async {
    final Probe p = Probe.open(libraryPath: deviceLibraryName());
    final ({int code, String? out}) r = p.eval('1 + 1');
    expect(r.code, kOk);
    expect(r.out, '2');
    p.dispose();
    results['C1'] = 'ok';
  });

  testWidgets('C2 an infinite loop is terminated inside its deadline',
      (_) async {
    final Probe p = Probe.open(libraryPath: deviceLibraryName());
    const int deadlineMs = 5000;
    final Stopwatch sw = Stopwatch()..start();
    final ({int code, String? out}) r =
        p.eval('while (true) {}', timeoutMs: deadlineMs);
    sw.stop();
    p.dispose();
    expect(r.code, kTimeout);
    expect(sw.elapsedMilliseconds, lessThan((deadlineMs * 1.1).round()));
    results['C2'] = 'terminated in ${sw.elapsedMilliseconds} ms of 5500 ms';
  });

  testWidgets('C3 the memory ceiling contains the breach', (_) async {
    final Probe victim = Probe.open(libraryPath: deviceLibraryName());
    final Probe bystander = Probe.open(libraryPath: deviceLibraryName());
    final ({int code, String? out}) r = victim.eval(
      'const a = []; for (;;) { a.push(new Uint8Array(1024 * 256)); }',
      timeoutMs: 20000,
    );
    expect(r.code, anyOf(kOom, kThrew));
    final ({int code, String? out}) after = bystander.eval('40 + 2');
    expect(after.code, kOk);
    expect(after.out, '42');
    victim.dispose();
    bystander.dispose();
    results['C3'] =
        'victim rc=${r.code} (${r.out?.split('\n').first}); neighbour ok';
  });

  testWidgets('C5 the reference payload round-trips inside budget', (_) async {
    final Probe p = Probe.open(libraryPath: deviceLibraryName());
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
    final String encoded = jsonEncode(kReferencePayload);
    final List<int> samples = <int>[];
    for (int i = 0; i < 100; i++) {
      final Stopwatch sw = Stopwatch()..start();
      final ({int code, String? out}) r = p.eval('parseListing($encoded)');
      sw.stop();
      expect(r.code, kOk, reason: r.out);
      if (i == 0) {
        final Map<String, dynamic> decoded =
            jsonDecode(r.out!) as Map<String, dynamic>;
        expect((decoded['items'] as List<dynamic>).length, 20);
      }
      samples.add(sw.elapsedMicroseconds);
    }
    p.dispose();
    samples.sort();
    final double p95 = samples[(samples.length * 0.95).floor()] / 1000.0;
    final double median = samples[samples.length ~/ 2] / 1000.0;
    expect(p95, lessThan(50.0));
    results['C5'] =
        'p95 ${p95.toStringAsFixed(2)} ms, median ${median.toStringAsFixed(2)} ms '
        'over a ${(kReferencePayload.length / 1024).round()} KB payload';
  });
}
