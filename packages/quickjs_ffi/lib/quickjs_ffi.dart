/// A QuickJS runtime, isolated in three ways at once.
///
/// Each instance owns its own engine heap, its own Dart isolate, and its own
/// deadline. The three are not redundant:
///
///   - the heap ceiling stops one extension exhausting memory the others need;
///   - the isolate stops a runaway loop freezing the interface, which the
///     frame budget in Principle IV would otherwise lose outright;
///   - the deadline stops the loop at all, since an isolate that spins forever
///     still burns a core and never returns an answer.
///
/// Remove any one and Principle I stops holding.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io' show File, Platform;
import 'dart:isolate';

import 'package:ffi/ffi.dart';

import 'src/host_facade.dart';

const String _libName = 'quickjs_ffi';

const String _loadHint = 'Run tool/build_native.sh to build it for this host, '
    'or set QUICKJS_FFI_LIBRARY to its path.';

enum EvalOutcome {
  ok,
  threw,

  /// The deadline elapsed and the engine was interrupted mid-execution.
  timedOut,

  /// The runtime hit its heap ceiling. Contained to this runtime.
  outOfMemory,

  /// The extension is waiting on a host call that will never be answered.
  /// A bug in the host, not in the extension, but fatal to the call either
  /// way — so it is named rather than left as a hang.
  stalled,
}

class EvalResult {
  const EvalResult(this.outcome, this.value);

  final EvalOutcome outcome;

  /// The evaluated value, or the error text when the outcome is not [ok].
  /// Diagnostic only — never shown to a user (SC-004).
  final String? value;

  bool get isOk => outcome == EvalOutcome.ok;
}

/// Something an extension asked the host to do on its behalf.
class HostRequest {
  const HostRequest(this.id, this.op, this.args);

  final int id;

  /// `http.get`, `parse.html`, `prefs.set`… exactly the set in
  /// `contracts/host-api.md`. An operation not on that list is refused by
  /// the host, which is where "denied by default" is actually enforced.
  final String op;
  final Map<String, Object?> args;
}

class HostReply {
  const HostReply.ok(this.json) : accepted = true;
  const HostReply.refused(this.json) : accepted = false;

  final bool accepted;

  /// JSON handed back into the sandbox.
  final String json;
}

typedef HostHandler = Future<HostReply> Function(HostRequest request);

/// Defaults chosen in the T007 spike and measured on three platforms.
const int kDefaultMemoryLimit = 32 * 1024 * 1024;
const int kDefaultStackSize = 1024 * 1024;
const Duration kDefaultTimeout = Duration(seconds: 5);

class QuickJsRuntime {
  QuickJsRuntime._(this._isolate, this._toIsolate, this._handler);

  final Isolate _isolate;
  final SendPort _toIsolate;
  final HostHandler? _handler;
  final Map<int, Completer<EvalResult>> _evals = <int, Completer<EvalResult>>{};
  int _nextEvalId = 0;
  bool _disposed = false;

  static Future<QuickJsRuntime> start({
    int memoryLimit = kDefaultMemoryLimit,
    int stackSize = kDefaultStackSize,
    Duration startupTimeout = const Duration(seconds: 5),
    HostHandler? onHostCall,
  }) async {
    final ReceivePort receive = ReceivePort();
    final Isolate isolate = await Isolate.spawn(
      _isolateMain,
      _StartRequest(receive.sendPort, memoryLimit, stackSize,
          onHostCall != null),
      errorsAreFatal: false,
    );

    final Completer<SendPort> ready = Completer<SendPort>();
    late final QuickJsRuntime runtime;
    receive.listen((Object? message) {
      switch (message) {
        case final SendPort port:
          if (!ready.isCompleted) {
            ready.complete(port);
          }
        case final _EvalReply reply:
          runtime._evals.remove(reply.evalId)?.complete(
                EvalResult(EvalOutcome.values[reply.outcome], reply.value),
              );
        case final _HostRequestMessage request:
          runtime._serveHostRequest(request);
        case final String error:
          if (!ready.isCompleted) {
            ready.completeError(StateError(error));
          }
      }
    });

    // A runtime that cannot start must say so, not hang. An earlier version
    // waited unbounded, so a missing native library produced a thirty-second
    // timeout and no explanation — the very failure mode the sandbox exists
    // to prevent, reproduced in the code implementing it.
    final SendPort port = await ready.future.timeout(
      startupTimeout,
      onTimeout: () => throw StateError(
          'the runtime isolate never reported readiness. $_loadHint'),
    );
    runtime = QuickJsRuntime._(isolate, port, onHostCall);
    return runtime;
  }

  Future<void> _serveHostRequest(_HostRequestMessage message) async {
    final HostHandler? handler = _handler;
    HostReply reply;
    if (handler == null) {
      reply = const HostReply.refused('"no host handler is installed"');
    } else {
      try {
        final Map<String, Object?> decoded =
            jsonDecode(message.json) as Map<String, Object?>;
        reply = await handler(
          HostRequest(
            (decoded['id']! as num).toInt(),
            decoded['op']! as String,
            (decoded['args'] as Map<String, Object?>?) ??
                const <String, Object?>{},
          ),
        );
      } on Object catch (e) {
        // A handler that throws must not strand the extension waiting; it
        // becomes a rejected promise the extension can observe.
        reply = HostReply.refused(jsonEncode('$e'));
      }
    }
    if (!_disposed) {
      _toIsolate.send(_SettleCommand(message.id, reply.accepted, reply.json));
    }
  }

  /// Evaluates source that may call the host and therefore may suspend.
  Future<EvalResult> eval(
    String source, {
    Duration timeout = kDefaultTimeout,
    String filename = '<extension>',
  }) {
    if (_disposed) {
      throw StateError('this runtime has been disposed');
    }
    final int id = _nextEvalId++;
    final Completer<EvalResult> completer = Completer<EvalResult>();
    _evals[id] = completer;
    _toIsolate.send(
        _EvalRequest(id, source, filename, timeout.inMilliseconds));
    return completer.future;
  }

  Future<int> memoryUsed() {
    final int id = _nextEvalId++;
    final Completer<EvalResult> completer = Completer<EvalResult>();
    _evals[id] = completer;
    _toIsolate.send(_MemoryRequest(id));
    return completer.future
        .then((EvalResult r) => int.tryParse(r.value ?? '-1') ?? -1);
  }

  /// Kills the isolate outright. A runtime that has stopped responding —
  /// the interesting case — will not shut itself down politely.
  Future<void> dispose() async {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _toIsolate.send(const _DisposeRequest());
    for (final Completer<EvalResult> pending in _evals.values) {
      if (!pending.isCompleted) {
        pending.complete(
            const EvalResult(EvalOutcome.threw, 'the runtime was disposed'));
      }
    }
    _evals.clear();
    _isolate.kill(priority: Isolate.beforeNextEvent);
  }
}

// --- messages ---------------------------------------------------------------

class _StartRequest {
  const _StartRequest(this.reply, this.memoryLimit, this.stackSize, this.withHost);
  final SendPort reply;
  final int memoryLimit;
  final int stackSize;
  final bool withHost;
}

class _EvalRequest {
  const _EvalRequest(this.evalId, this.source, this.filename, this.timeoutMs);
  final int evalId;
  final String source;
  final String filename;
  final int timeoutMs;
}

class _MemoryRequest {
  const _MemoryRequest(this.evalId);
  final int evalId;
}

class _DisposeRequest {
  const _DisposeRequest();
}

class _EvalReply {
  const _EvalReply(this.evalId, this.outcome, this.value);
  final int evalId;
  final int outcome;
  final String? value;
}

class _HostRequestMessage {
  const _HostRequestMessage(this.id, this.json);
  final int id;
  final String json;
}

class _SettleCommand {
  const _SettleCommand(this.id, this.ok, this.json);
  final int id;
  final bool ok;
  final String json;
}

// --- isolate side -----------------------------------------------------------

const int _qjsOk = 0;
const int _qjsThrew = 1;
const int _qjsTimeout = 2;
const int _qjsOom = 3;
const int _qjsPending = 4;

void _isolateMain(_StartRequest start) {
  final _Native native;
  try {
    native = _Native();
  } on Object catch (e) {
    start.reply.send('the native library could not be loaded: $e. $_loadHint');
    return;
  }

  final Pointer<Void> box = native.boxNew(start.memoryLimit, start.stackSize);
  if (box == nullptr) {
    start.reply.send('runtime creation failed');
    return;
  }
  if (start.withHost) {
    native.installHost(box);
    final _RawResult installed =
        native.evalSync(box, kHostFacade, '<host>', 2000);
    installed.dispose(native);
    if (installed.code != _qjsOk) {
      start.reply.send('the host facade failed to install: ${installed.text}');
      native.boxFree(box);
      return;
    }
  }

  final ReceivePort commands = ReceivePort();
  final Map<int, Completer<_SettleCommand>> awaiting =
      <int, Completer<_SettleCommand>>{};
  start.reply.send(commands.sendPort);

  Future<void> runEval(_EvalRequest request) async {
    // Phase one: run the extension's code until it either finishes or
    // suspends on a host call.
    final _RawResult started = native.evalAsync(
        box, request.source, request.filename, request.timeoutMs);
    if (started.code != _qjsPending) {
      start.reply.send(_EvalReply(
          request.evalId, _outcomeOf(started.code), started.text));
      started.dispose(native);
      return;
    }
    started.dispose(native);

    // Phase two: answer host calls until the promise settles. Progress is
    // required on every turn; a turn where nothing was delivered and nothing
    // settled means the extension is waiting on something that will never
    // arrive, and reporting that beats hanging.
    while (true) {
      bool progressed = false;
      for (String? raw = native.nextRequest(box);
          raw != null;
          raw = native.nextRequest(box)) {
        progressed = true;
        final Map<String, Object?> decoded =
            jsonDecode(raw) as Map<String, Object?>;
        final int id = (decoded['id']! as num).toInt();
        awaiting[id] = Completer<_SettleCommand>();
        start.reply.send(_HostRequestMessage(id, raw));
      }

      if (awaiting.isNotEmpty) {
        final _SettleCommand settled =
            await Future.any(awaiting.values.map((c) => c.future));
        awaiting.remove(settled.id);
        native.settle(box, settled.id, settled.ok, settled.json);
        progressed = true;
      }

      final _RawResult polled = native.poll(box, request.timeoutMs);
      if (polled.code != _qjsPending) {
        start.reply.send(
            _EvalReply(request.evalId, _outcomeOf(polled.code), polled.text));
        polled.dispose(native);
        return;
      }
      polled.dispose(native);

      if (!progressed) {
        start.reply.send(_EvalReply(request.evalId,
            EvalOutcome.stalled.index, 'waiting on a host call that never came'));
        return;
      }
    }
  }

  // One runtime is one QuickJS context, and the native layer holds
  // exactly one pending promise at a time: `evalAsync` writes into the
  // box that `poll` reads. Two evaluations in flight therefore
  // overwrite each other, and the second one's answer comes back for
  // both — silently, with no error anywhere.
  //
  // That is not hypothetical. The browse screen asks a source for its
  // popular and its latest shelves at once, and the first extension
  // running against a real site drew the same shelf twice on a device
  // while every test passed, because every test called it sequentially.
  //
  // So calls queue. Nothing is lost by it: the host rate limiter
  // already paces one source's metadata requests to one per second, so
  // there was no concurrency to spend here in the first place.
  Future<void> chain = Future<void>.value();
  void enqueue(Future<void> Function() work) {
    chain = chain.then((_) => work()).catchError((Object _) {});
  }

  commands.listen((Object? message) {
    switch (message) {
      case final _EvalRequest request:
        enqueue(() => runEval(request));
      case final _SettleCommand settled:
        awaiting[settled.id]?.complete(settled);
      case final _MemoryRequest request:
        // Queued with the rest: reading the heap mid-evaluation is
        // both a wrong number and a touch of the same box.
        enqueue(() async {
          start.reply.send(_EvalReply(
              request.evalId, _qjsOk, '${native.memoryUsed(box)}'));
        });
      case _DisposeRequest():
        native.boxFree(box);
        commands.close();
    }
  });
}

int _outcomeOf(int code) => switch (code) {
      _qjsOk => EvalOutcome.ok.index,
      _qjsTimeout => EvalOutcome.timedOut.index,
      _qjsOom => EvalOutcome.outOfMemory.index,
      _qjsThrew => EvalOutcome.threw.index,
      _ => EvalOutcome.threw.index,
    };

class _RawResult {
  const _RawResult(this.code, this.pointer, this.text);
  final int code;
  final Pointer<Utf8> pointer;
  final String? text;

  void dispose(_Native native) {
    if (pointer != nullptr) {
      native.stringFree(pointer);
    }
  }
}

/// Hand-written rather than generated: the boundary is small enough to read,
/// and a code generator in the build would hide exactly the part that most
/// needs reading.
class _Native {
  _Native() : _lib = _open();

  final DynamicLibrary _lib;

  static DynamicLibrary _open() {
    // Host unit tests run on the bare Dart VM, where Flutter has built and
    // loaded no plugin. An explicit path lets one code path serve both the
    // app and `flutter test`; see tool/build_native.sh.
    final String? explicit =
        Platform.environment['QUICKJS_FFI_LIBRARY'] ?? _conventionalHostPath();
    if (explicit != null && File(explicit).existsSync()) {
      return DynamicLibrary.open(explicit);
    }
    if (Platform.isMacOS || Platform.isIOS) {
      return DynamicLibrary.process();
    }
    if (Platform.isWindows) {
      return DynamicLibrary.open('$_libName.dll');
    }
    return DynamicLibrary.open('lib$_libName.so');
  }

  static String? _conventionalHostPath() {
    final String ext = Platform.isMacOS
        ? 'dylib'
        : Platform.isWindows
            ? 'dll'
            : 'so';
    final String prefix = Platform.isWindows ? '' : 'lib';
    return 'build/native/$prefix$_libName.$ext';
  }

  late final Pointer<Void> Function(int, int) boxNew = _lib.lookupFunction<
      Pointer<Void> Function(Size, Size),
      Pointer<Void> Function(int, int)>('qjs_box_new');

  late final void Function(Pointer<Void>) boxFree = _lib.lookupFunction<
      Void Function(Pointer<Void>), void Function(Pointer<Void>)>('qjs_box_free');

  late final int Function(Pointer<Void>) installHost = _lib.lookupFunction<
      Int32 Function(Pointer<Void>), int Function(Pointer<Void>)>(
    'qjs_install_host',
  );

  late final int Function(Pointer<Void>) memoryUsed = _lib.lookupFunction<
      Int64 Function(Pointer<Void>), int Function(Pointer<Void>)>(
    'qjs_memory_used',
  );

  late final void Function(Pointer<Utf8>) stringFree = _lib.lookupFunction<
      Void Function(Pointer<Utf8>), void Function(Pointer<Utf8>)>(
    'qjs_string_free',
  );

  late final int Function(Pointer<Void>, Pointer<Utf8>, Pointer<Utf8>, int,
      Pointer<Pointer<Utf8>>) _evalSync = _lib.lookupFunction<
      Int32 Function(Pointer<Void>, Pointer<Utf8>, Pointer<Utf8>, Int64,
          Pointer<Pointer<Utf8>>),
      int Function(Pointer<Void>, Pointer<Utf8>, Pointer<Utf8>, int,
          Pointer<Pointer<Utf8>>)>('qjs_eval');

  late final int Function(Pointer<Void>, Pointer<Utf8>, Pointer<Utf8>, int,
      Pointer<Pointer<Utf8>>) _evalAsync = _lib.lookupFunction<
          Int32 Function(Pointer<Void>, Pointer<Utf8>, Pointer<Utf8>, Int64,
              Pointer<Pointer<Utf8>>),
          int Function(Pointer<Void>, Pointer<Utf8>, Pointer<Utf8>, int,
              Pointer<Pointer<Utf8>>)>('qjs_eval_async');

  late final Pointer<Utf8> Function(Pointer<Void>) _nextRequest =
      _lib.lookupFunction<Pointer<Utf8> Function(Pointer<Void>),
          Pointer<Utf8> Function(Pointer<Void>)>('qjs_next_request');

  late final void Function(Pointer<Void>, int, int, Pointer<Utf8>) _settle =
      _lib.lookupFunction<
          Void Function(Pointer<Void>, Int64, Int32, Pointer<Utf8>),
          void Function(Pointer<Void>, int, int, Pointer<Utf8>)>('qjs_settle');

  late final int Function(Pointer<Void>, int, Pointer<Pointer<Utf8>>) _poll =
      _lib.lookupFunction<
          Int32 Function(Pointer<Void>, Int64, Pointer<Pointer<Utf8>>),
          int Function(Pointer<Void>, int, Pointer<Pointer<Utf8>>)>('qjs_poll');

  _RawResult evalSync(
      Pointer<Void> box, String source, String filename, int timeoutMs) {
    final Pointer<Utf8> src = source.toNativeUtf8();
    final Pointer<Utf8> name = filename.toNativeUtf8();
    final Pointer<Pointer<Utf8>> out = calloc<Pointer<Utf8>>();
    try {
      final int rc = _evalSync(box, src, name, timeoutMs, out);
      final Pointer<Utf8> ptr = out.value;
      return _RawResult(rc, ptr, ptr == nullptr ? null : ptr.toDartString());
    } finally {
      calloc
        ..free(src)
        ..free(name)
        ..free(out);
    }
  }

  _RawResult evalAsync(
      Pointer<Void> box, String source, String filename, int timeoutMs) {
    final Pointer<Utf8> src = source.toNativeUtf8();
    final Pointer<Utf8> name = filename.toNativeUtf8();
    final Pointer<Pointer<Utf8>> out = calloc<Pointer<Utf8>>();
    try {
      final int rc = _evalAsync(box, src, name, timeoutMs, out);
      final Pointer<Utf8> ptr = out.value;
      return _RawResult(rc, ptr, ptr == nullptr ? null : ptr.toDartString());
    } finally {
      calloc
        ..free(src)
        ..free(name)
        ..free(out);
    }
  }

  String? nextRequest(Pointer<Void> box) {
    final Pointer<Utf8> ptr = _nextRequest(box);
    if (ptr == nullptr) {
      return null;
    }
    final String value = ptr.toDartString();
    stringFree(ptr);
    return value;
  }

  void settle(Pointer<Void> box, int id, bool ok, String json) {
    final Pointer<Utf8> payload = json.toNativeUtf8();
    try {
      _settle(box, id, ok ? 1 : 0, payload);
    } finally {
      calloc.free(payload);
    }
  }

  _RawResult poll(Pointer<Void> box, int timeoutMs) {
    final Pointer<Pointer<Utf8>> out = calloc<Pointer<Utf8>>();
    try {
      final int rc = _poll(box, timeoutMs, out);
      final Pointer<Utf8> ptr = out.value;
      return _RawResult(rc, ptr, ptr == nullptr ? null : ptr.toDartString());
    } finally {
      calloc.free(out);
    }
  }
}
