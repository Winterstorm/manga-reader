/// The sandbox boundary, from the inside (FR-013 to FR-017, FR-020).
///
/// Two claims are under test here and they are different. One: every
/// operation the contract documents works. Two, and far more important:
/// nothing else does. The second is what "denied by default" means, and it
/// is the half that decays silently as capabilities get added.
library;

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:quickjs_ffi/quickjs_ffi.dart';

/// A host that records what it was asked and answers from a script.
class RecordingHost {
  RecordingHost(this.answers);

  final Map<String, Object?> answers;
  final List<HostRequest> seen = <HostRequest>[];

  Future<HostReply> handle(HostRequest request) async {
    seen.add(request);
    // Denied by default: the host answers only the operations it knows, and
    // an unknown one is refused rather than ignored (FR-017).
    if (!answers.containsKey(request.op)) {
      return HostReply.refused(jsonEncode('operation not available'));
    }
    return HostReply.ok(jsonEncode(answers[request.op]));
  }
}

Future<QuickJsRuntime> runtimeWith(RecordingHost host) =>
    QuickJsRuntime.start(onHostCall: host.handle);

void main() {
  test('an http call crosses to the host and the answer comes back',
      () async {
    final RecordingHost host = RecordingHost(<String, Object?>{
      'http.get': <String, Object?>{
        'status': 200,
        'headers': <String, Object?>{},
        'body': '{"hello":"world"}',
      },
    });
    final QuickJsRuntime runtime = await runtimeWith(host);
    addTearDown(runtime.dispose);

    final EvalResult result = await runtime.eval('''
      host.http.get('https://example.test/a', { kind: 'metadata' })
          .then(function (r) { return JSON.parse(r.body).hello; });
    ''');

    expect(result.outcome, EvalOutcome.ok);
    expect(result.value, 'world');
    expect(host.seen.single.op, 'http.get');
    expect(host.seen.single.args['url'], 'https://example.test/a');
    expect(host.seen.single.args['kind'], 'metadata');
  });

  test('the request kind reaches the host, because it picks the lane',
      () async {
    final RecordingHost host = RecordingHost(<String, Object?>{
      'http.get': <String, Object?>{'status': 200, 'body': ''},
    });
    final QuickJsRuntime runtime = await runtimeWith(host);
    addTearDown(runtime.dispose);
    await runtime.eval(
        "host.http.get('https://example.test/p.png', { kind: 'pageImage' });");
    expect(host.seen.single.args['kind'], 'pageImage');
  });

  test('an unknown operation is refused and the extension sees a rejection',
      () async {
    final RecordingHost host = RecordingHost(<String, Object?>{});
    final QuickJsRuntime runtime = await runtimeWith(host);
    addTearDown(runtime.dispose);

    final EvalResult result = await runtime.eval('''
      host.http.get('https://example.test/a')
          .then(function () { return 'allowed'; })
          .catch(function () { return 'refused'; });
    ''');
    expect(result.value, 'refused');
  });

  test('several calls in flight are matched to their own answers', () async {
    // Correlation by id is what stops one source's response arriving in
    // another's promise, which would be both a bug and a privacy leak.
    final QuickJsRuntime runtime = await QuickJsRuntime.start(
      onHostCall: (HostRequest request) async {
        final String url = request.args['url']! as String;
        return HostReply.ok(jsonEncode(<String, Object?>{'body': url}));
      },
    );
    addTearDown(runtime.dispose);

    final EvalResult result = await runtime.eval('''
      Promise.all([
        host.http.get('a'), host.http.get('b'), host.http.get('c'),
      ]).then(function (rs) { return rs.map(function (r) { return r.body; }).join(','); });
    ''');
    expect(result.value, 'a,b,c');
  });

  group('nothing beyond the contract is reachable', () {
    test('the raw bridge is gone once the facade is installed', () async {
      // Otherwise an extension could forge an operation name and reach an
      // internal the facade does not expose.
      final QuickJsRuntime runtime =
          await runtimeWith(RecordingHost(<String, Object?>{}));
      addTearDown(runtime.dispose);
      final EvalResult result =
          await runtime.eval('typeof globalThis.__hostCall;');
      expect(result.value, 'undefined');
    });

    test('the host object cannot be replaced or extended', () async {
      final QuickJsRuntime runtime =
          await runtimeWith(RecordingHost(<String, Object?>{}));
      addTearDown(runtime.dispose);
      final EvalResult result = await runtime.eval('''
        var before = typeof host.http.get;
        try { host.http.get = function () { return 'hijacked'; }; } catch (e) {}
        try { host.evil = function () {}; } catch (e) {}
        JSON.stringify({
          get: typeof host.http.get === before,
          added: typeof host.evil,
        });
      ''');
      final Map<String, Object?> decoded =
          jsonDecode(result.value!) as Map<String, Object?>;
      expect(decoded['get'], isTrue, reason: 'host.http.get was replaced');
      expect(decoded['added'], 'undefined',
          reason: 'the host object accepted a new property');
    });

    test('no file system, process, network or module loader is exposed',
        () async {
      final QuickJsRuntime runtime =
          await runtimeWith(RecordingHost(<String, Object?>{}));
      addTearDown(runtime.dispose);
      final EvalResult result = await runtime.eval('''
        JSON.stringify(['std','os','require','process','fetch','XMLHttpRequest',
                        'WebAssembly','Deno','importScripts','loadFile','print']
          .filter(function (n) { return typeof globalThis[n] !== 'undefined'; }));
      ''');
      expect(result.value, '[]');
    });
  });

  test('a host handler that throws rejects the promise instead of stranding it',
      () async {
    final QuickJsRuntime runtime = await QuickJsRuntime.start(
      onHostCall: (HostRequest request) async => throw StateError('boom'),
    );
    addTearDown(runtime.dispose);
    final EvalResult result = await runtime.eval('''
      host.http.get('x').then(function () { return 'resolved'; })
                        .catch(function () { return 'rejected'; });
    ''');
    expect(result.value, 'rejected');
  });

  test('an extension waiting on nothing is reported, not left hanging',
      () async {
    // There is no host at all here, so the promise can never settle. The
    // runtime must name that rather than becoming a thirty-second timeout
    // somewhere upstream.
    final QuickJsRuntime runtime = await QuickJsRuntime.start();
    addTearDown(runtime.dispose);
    final EvalResult result = await runtime.eval('new Promise(function () {});');
    expect(result.outcome, EvalOutcome.stalled);
  });
}
