// The C surface the Dart runtime talks to.
//
// This is deliberately tiny. Everything an extension can reach is decided on
// the Dart side and handed in; this layer only owns the two guarantees that
// cannot be enforced from Dart at all — a wall-clock deadline that interrupts
// running bytecode, and a heap ceiling the engine itself refuses to exceed.
//
// Principle I is NON-NEGOTIABLE and those two functions are where it is
// actually implemented. Everything else about the sandbox is a matter of not
// handing out capabilities; these are a matter of taking them away from code
// that is already running.
#ifndef QUICKJS_FFI_H
#define QUICKJS_FFI_H

#include <stddef.h>
#include <stdint.h>

#if _WIN32
#define FFI_EXPORT __declspec(dllexport)
#else
#define FFI_EXPORT __attribute__((visibility("default"))) __attribute__((used))
#endif

typedef struct QjsBox QjsBox;

// Outcome of an evaluation. Mapped to typed Dart failures by the caller; no
// string parsing anywhere.
#define QJS_OK 0
#define QJS_THREW 1
#define QJS_TIMEOUT 2
#define QJS_OOM 3

// Creates an isolated runtime with its own heap. One per extension.
// memory_limit and stack_size are bytes; 0 means "engine default", which
// callers should not use.
FFI_EXPORT QjsBox *qjs_box_new(size_t memory_limit, size_t stack_size);
FFI_EXPORT void qjs_box_free(QjsBox *box);

// Evaluates source under a wall-clock deadline in milliseconds. Returns one
// of the QJS_* codes and writes a newly allocated UTF-8 string to *out, which
// the caller frees with qjs_string_free.
FFI_EXPORT int qjs_eval(QjsBox *box, const char *source, const char *filename,
                        int64_t timeout_ms, char **out);

// Peak and current heap use, so the host can report honestly instead of
// guessing whether it is near the ceiling.
FFI_EXPORT int64_t qjs_memory_used(QjsBox *box);

FFI_EXPORT void qjs_string_free(char *s);

#endif  // QUICKJS_FFI_H
