#!/usr/bin/env bash
# Builds the QuickJS boundary for this host, so `flutter test` can load it.
#
# Flutter builds plugin native code for devices, not for the Dart VM that
# runs unit tests. Without this, every containment test would have to be an
# integration test on a device — and the suite that proves Principle I holds
# is the last one that should be slow enough to skip.
set -euo pipefail
cd "$(dirname "$0")/.."
cmake -S packages/quickjs_ffi/src -B build/native-cmake -G Ninja \
  -DCMAKE_BUILD_TYPE=Release >/dev/null
cmake --build build/native-cmake >/dev/null
mkdir -p build/native
cp build/native-cmake/libquickjs_ffi.* build/native/ 2>/dev/null || \
  cp build/native-cmake/quickjs_ffi.dll build/native/
ls -la build/native/
