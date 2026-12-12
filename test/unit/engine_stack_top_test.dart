/// The engine's stack ceiling is measured from where the call is made, not
/// from where the runtime was born.
///
/// QuickJS records the native stack pointer when a runtime is created and
/// sets its "call stack exceeded" limit a fixed distance below it. A Dart
/// isolate is not pinned to one OS thread: each event may run on a different
/// worker thread, whose stack lives at an unrelated address. If the engine
/// keeps the address it saw at birth, a call made on a thread whose stack
/// sits lower in memory is refused as a stack overflow before any
/// extension code has recursed at all.
///
/// That is what an iPhone showed: opening a title failed with "Maximum call
/// stack size exceeded" from a `details` call that does not recurse, while
/// an Android emulator, laying its thread stacks out differently, never
/// did.
///
/// A thread hop cannot be forced from a test, but its effect can: the
/// runtime is created shallow, and the call is made from a native stack
/// pointer well below that point, which is exactly where a lower thread's
/// stack puts it.
library;

import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:flutter_test/flutter_test.dart';

const int _ok = 0;

typedef _BoxNewC = Pointer<Void> Function(Size, Size);
typedef _BoxNew = Pointer<Void> Function(int, int);
typedef _BoxFreeC = Void Function(Pointer<Void>);
typedef _BoxFree = void Function(Pointer<Void>);
typedef _EvalC =
    Int32 Function(
      Pointer<Void>,
      Pointer<Utf8>,
      Pointer<Utf8>,
      Int64,
      Pointer<Pointer<Utf8>>,
    );
typedef _Eval =
    int Function(
      Pointer<Void>,
      Pointer<Utf8>,
      Pointer<Utf8>,
      int,
      Pointer<Pointer<Utf8>>,
    );
typedef _StringFreeC = Void Function(Pointer<Utf8>);
typedef _StringFree = void Function(Pointer<Utf8>);

void main() {
  final String path =
      Platform.environment['QUICKJS_FFI_LIBRARY'] ??
      'build/native/libquickjs_ffi.${Platform.isMacOS
          ? 'dylib'
          : Platform.isWindows
          ? 'dll'
          : 'so'}';
  final DynamicLibrary lib = DynamicLibrary.open(path);
  final _BoxNew boxNew = lib.lookupFunction<_BoxNewC, _BoxNew>('qjs_box_new');
  final _BoxFree boxFree = lib.lookupFunction<_BoxFreeC, _BoxFree>(
    'qjs_box_free',
  );
  final _Eval eval = lib.lookupFunction<_EvalC, _Eval>('qjs_eval');
  final _StringFree stringFree = lib.lookupFunction<_StringFreeC, _StringFree>(
    'qjs_string_free',
  );

  (int, String?) run(Pointer<Void> box, String source) {
    final Pointer<Utf8> src = source.toNativeUtf8();
    final Pointer<Utf8> name = '<test>'.toNativeUtf8();
    final Pointer<Pointer<Utf8>> out = calloc<Pointer<Utf8>>();
    try {
      final int code = eval(box, src, name, 2000, out);
      final Pointer<Utf8> text = out.value;
      final String? value = text == nullptr ? null : text.toDartString();
      if (text != nullptr) stringFree(text);
      return (code, value);
    } finally {
      calloc.free(src);
      calloc.free(name);
      calloc.free(out);
    }
  }

  /// Spends native stack in Dart frames, then runs [then] at the bottom.
  /// Each frame carries a local array so the descent is measured in
  /// kilobytes, not in how small the VM can make an empty frame.
  T descend<T>(int depth, T Function() then) {
    if (depth == 0) {
      return then();
    }
    final List<int> ballast = List<int>.filled(8, depth);
    final T result = descend(depth - 1, then);
    return ballast.first >= 0 ? result : result;
  }

  test('a call made far below where the runtime was created still runs', () {
    // A small ceiling keeps the descent cheap; the bug does not depend on
    // the size, only on the distance from the recorded top.
    const int ceiling = 64 * 1024;
    final Pointer<Void> box = boxNew(0, ceiling);
    expect(box, isNot(nullptr));
    try {
      expect(run(box, '1 + 1').$1, _ok, reason: 'the runtime works at birth');

      final (int code, String? value) = descend(
        4000,
        () =>
            run(box, '[1, 2, 3].map(function (x) { return x * 2; }).join(",")'),
      );

      expect(
        value,
        isNot(contains('stack')),
        reason:
            'A call that does not recurse was refused as a stack '
            'overflow because the runtime measured from where it was '
            'created.',
      );
      expect(code, _ok);
      expect(value, '2,4,6');
    } finally {
      boxFree(box);
    }
  });

  test('real recursion is still stopped by the ceiling', () {
    // The fix must move the measuring point, not remove the ceiling.
    final Pointer<Void> box = boxNew(0, 64 * 1024);
    try {
      final (int code, String? value) = descend(
        4000,
        () => run(box, 'function f(n) { return f(n + 1) + 1; } f(0)'),
      );
      expect(code, isNot(_ok));
      expect(value, contains('stack'));
    } finally {
      boxFree(box);
    }
  });
}
