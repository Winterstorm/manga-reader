# Android, Linux and Windows build through CMake. Apple platforms go through
# the podspecs, which compile the same four engine sources via include shims
# in ios/Classes and macos/Classes — see the comment there.
cmake_minimum_required(VERSION 3.10)

project(quickjs_ffi_library VERSION 0.0.1 LANGUAGES C)

set(QJS_ENABLE_INSTALL OFF CACHE BOOL "" FORCE)
set(QJS_BUILD_EXAMPLES OFF CACHE BOOL "" FORCE)
add_subdirectory(quickjs EXCLUDE_FROM_ALL)

add_library(quickjs_ffi SHARED
  "quickjs_ffi.c"
)

target_link_libraries(quickjs_ffi PRIVATE qjs)
target_include_directories(quickjs_ffi PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}")

set_target_properties(quickjs_ffi PROPERTIES
  PUBLIC_HEADER quickjs_ffi.h
  OUTPUT_NAME "quickjs_ffi"
  C_VISIBILITY_PRESET hidden
)

target_compile_definitions(quickjs_ffi PUBLIC DART_SHARED_LIB)

if (ANDROID)
  # Support Android 15 16k page size
  target_link_options(quickjs_ffi PRIVATE "-Wl,-z,max-page-size=16384")
endif()
