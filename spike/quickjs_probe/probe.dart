// THROWAWAY spike support (T007). Shared by the host test and the device test.
import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';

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

  factory Probe.open({int memoryLimit = kMemoryLimit, String? libraryPath}) {
    // On iOS the framework is embedded in the app, so its symbols are already
    // in the process; there is no path to open.
    final lib = Platform.isIOS
        ? DynamicLibrary.open('qjsprobe.framework/qjsprobe')
        : DynamicLibrary.open(libraryPath ?? _libraryPath());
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


/// On a device the library is bundled with the app, not sitting in a build
/// directory, so it is opened by name.
String deviceLibraryName() {
  if (Platform.isAndroid) return 'libqjsprobe.so';
  return 'libqjsprobe.dylib';
}
