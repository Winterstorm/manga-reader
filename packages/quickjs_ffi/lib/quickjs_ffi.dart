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
/// Remove any one and Principle I stops holding. That is why this class looks
/// heavier than "call a C function".
library;

import 'dart:async';
import 'dart:ffi';
import 'dart:io' show File, Platform;
import 'dart:isolate';

import 'package:ffi/ffi.dart';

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
}

class EvalResult {
  const EvalResult(this.outcome, this.value);

  final EvalOutcome outcome;

  /// The evaluated value, or the error text when the outcome is not [ok].
  /// Diagnostic only — never shown to a user (SC-004).
  final String? value;

  bool get isOk => outcome == EvalOutcome.ok;
}

/// Defaults chosen in the T007 spike and measured on three platforms.
const int kDefaultMemoryLimit = 32 * 1024 * 1024;
const int kDefaultStackSize = 1024 * 1024;
const Duration kDefaultTimeout = Duration(seconds: 5);

class QuickJsRuntime {
  QuickJsRuntime._(this._isolate, this._toIsolate, this._responses);

  final Isolate _isolate;
  final SendPort _toIsolate;
  final Stream<Object?> _responses;
  bool _disposed = false;

  /// Starts a runtime on its own isolate. Nothing is evaluated until [eval].
  static Future<QuickJsRuntime> start({
    int memoryLimit = kDefaultMemoryLimit,
    int stackSize = kDefaultStackSize,
    Duration startupTimeout = const Duration(seconds: 5),
  }) async {
    final ReceivePort receive = ReceivePort();
    final Isolate isolate = await Isolate.spawn(
      _isolateMain,
      _StartRequest(receive.sendPort, memoryLimit, stackSize),
      errorsAreFatal: false,
    );
    final Stream<Object?> responses = receive.asBroadcastStream();

    // A runtime that cannot start must say so, not hang. The first version
    // of this waited on `responses.first` with no bound, so a missing native
    // library produced a thirty-second test timeout and no explanation —
    // which is exactly the failure mode the sandbox is supposed to prevent
    // elsewhere, reproduced in the code that implements it.
    final Object? first = await responses.first.timeout(
      startupTimeout,
      onTimeout: () => 'the runtime isolate never reported readiness; the '
          'native library is probably missing. $_loadHint',
    );
    if (first is! SendPort) {
      isolate.kill(priority: Isolate.immediate);
      receive.close();
      throw StateError('the runtime isolate failed to start: $first');
    }
    return QuickJsRuntime._(isolate, first, responses);
  }

  Future<EvalResult> eval(
    String source, {
    Duration timeout = kDefaultTimeout,
    String filename = '<extension>',
  }) async {
    if (_disposed) {
      throw StateError('this runtime has been disposed');
    }
    final Future<Object?> reply = _responses.first;
    _toIsolate.send(_EvalRequest(source, filename, timeout.inMilliseconds));
    final Object? raw = await reply;
    if (raw is! _EvalReply) {
      throw StateError('unexpected reply from the runtime isolate: $raw');
    }
    return EvalResult(EvalOutcome.values[raw.outcome], raw.value);
  }

  /// Bytes the engine currently holds. Reported rather than estimated, so the
  /// host can say something true about how close a source is to its ceiling.
  Future<int> memoryUsed() async {
    final Future<Object?> reply = _responses.first;
    _toIsolate.send(const _MemoryRequest());
    final Object? raw = await reply;
    return raw is int ? raw : -1;
  }

  /// Kills the isolate outright. A runtime that has stopped responding —
  /// which is the interesting case — will not shut itself down politely.
  Future<void> dispose() async {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _toIsolate.send(const _DisposeRequest());
    _isolate.kill(priority: Isolate.beforeNextEvent);
  }
}

// --- isolate side -----------------------------------------------------------

class _StartRequest {
  const _StartRequest(this.reply, this.memoryLimit, this.stackSize);
  final SendPort reply;
  final int memoryLimit;
  final int stackSize;
}

class _EvalRequest {
  const _EvalRequest(this.source, this.filename, this.timeoutMs);
  final String source;
  final String filename;
  final int timeoutMs;
}

class _MemoryRequest {
  const _MemoryRequest();
}

class _DisposeRequest {
  const _DisposeRequest();
}

class _EvalReply {
  const _EvalReply(this.outcome, this.value);
  final int outcome;
  final String? value;
}

void _isolateMain(_StartRequest start) {
  final _Native native = _Native();
  final Pointer<Void> box =
      native.boxNew(start.memoryLimit, start.stackSize);
  if (box == nullptr) {
    start.reply.send('runtime creation failed');
    return;
  }

  final ReceivePort commands = ReceivePort();
  start.reply.send(commands.sendPort);

  commands.listen((Object? message) {
    switch (message) {
      case final _EvalRequest request:
        final Pointer<Utf8> source = request.source.toNativeUtf8();
        final Pointer<Utf8> filename = request.filename.toNativeUtf8();
        final Pointer<Pointer<Utf8>> out = calloc<Pointer<Utf8>>();
        try {
          final int rc = native.eval(
            box,
            source,
            filename,
            request.timeoutMs,
            out,
          );
          String? value;
          if (out.value != nullptr) {
            value = out.value.toDartString();
            native.stringFree(out.value);
          }
          start.reply.send(_EvalReply(rc, value));
        } finally {
          calloc
            ..free(source)
            ..free(filename)
            ..free(out);
        }
      case _MemoryRequest():
        start.reply.send(native.memoryUsed(box));
      case _DisposeRequest():
        native.boxFree(box);
        commands.close();
    }
  });
}

/// Hand-written rather than generated: five functions do not justify a code
/// generator in the build, and the boundary is small enough to read.
class _Native {
  _Native() : _lib = _open();

  final DynamicLibrary _lib;

  static DynamicLibrary _open() {
    // Host unit tests run on the bare Dart VM, where Flutter has not built
    // or loaded any plugin. An explicit path lets the same code serve both
    // the app and `flutter test`; see tool/build_native.sh.
    final String? explicit =
        Platform.environment['QUICKJS_FFI_LIBRARY'] ?? _conventionalHostPath();
    if (explicit != null && File(explicit).existsSync()) {
      return DynamicLibrary.open(explicit);
    }
    if (Platform.isMacOS || Platform.isIOS) {
      // Linked into the application binary by CocoaPods.
      return DynamicLibrary.process();
    }
    if (Platform.isWindows) {
      return DynamicLibrary.open('$_libName.dll');
    }
    return DynamicLibrary.open('lib$_libName.so');
  }

  /// Where tool/build_native.sh puts the host build, relative to whatever
  /// directory the test runner started in.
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
      Void Function(Pointer<Void>), void Function(Pointer<Void>)>(
    'qjs_box_free',
  );

  late final int Function(
    Pointer<Void>,
    Pointer<Utf8>,
    Pointer<Utf8>,
    int,
    Pointer<Pointer<Utf8>>,
  ) eval = _lib.lookupFunction<
      Int32 Function(Pointer<Void>, Pointer<Utf8>, Pointer<Utf8>, Int64,
          Pointer<Pointer<Utf8>>),
      int Function(Pointer<Void>, Pointer<Utf8>, Pointer<Utf8>, int,
          Pointer<Pointer<Utf8>>)>('qjs_eval');

  late final int Function(Pointer<Void>) memoryUsed = _lib.lookupFunction<
      Int64 Function(Pointer<Void>), int Function(Pointer<Void>)>(
    'qjs_memory_used',
  );

  late final void Function(Pointer<Utf8>) stringFree = _lib.lookupFunction<
      Void Function(Pointer<Utf8>), void Function(Pointer<Utf8>)>(
    'qjs_string_free',
  );
}
