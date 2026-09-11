#include "quickjs_ffi.h"

#include <stdlib.h>
#include <string.h>
#include <time.h>

#include "quickjs/quickjs.h"

struct QjsBox {
  JSRuntime *rt;
  JSContext *ctx;
  int64_t deadline_ms;  // absolute; 0 disables
  int interrupted;
};

static int64_t now_ms(void) {
#if defined(CLOCK_MONOTONIC)
  struct timespec ts;
  clock_gettime(CLOCK_MONOTONIC, &ts);
  return (int64_t)ts.tv_sec * 1000 + ts.tv_nsec / 1000000;
#else
  return (int64_t)(clock() / (CLOCKS_PER_SEC / 1000));
#endif
}

// Runs on the engine's own thread, thousands of times a second. It stays in C
// and touches nothing but the box on purpose: crossing into Dart here would
// measure the bridge rather than the engine, and would make the one mechanism
// that stops a hostile loop depend on the scheduler it is trying to escape.
static int on_interrupt(JSRuntime *rt, void *opaque) {
  (void)rt;
  QjsBox *box = (QjsBox *)opaque;
  if (box->deadline_ms == 0) return 0;
  if (now_ms() >= box->deadline_ms) {
    box->interrupted = 1;
    return 1;  // non-zero aborts execution
  }
  return 0;
}

QjsBox *qjs_box_new(size_t memory_limit, size_t stack_size) {
  QjsBox *box = (QjsBox *)calloc(1, sizeof(QjsBox));
  if (!box) return NULL;
  box->rt = JS_NewRuntime();
  if (!box->rt) {
    free(box);
    return NULL;
  }
  // One runtime per extension, each with its own ceiling. A shared runtime
  // would make the ceiling shared too, and one greedy extension could then
  // starve every other source — which FR-022 forbids.
  if (memory_limit > 0) JS_SetMemoryLimit(box->rt, memory_limit);
  if (stack_size > 0) JS_SetMaxStackSize(box->rt, stack_size);
  JS_SetInterruptHandler(box->rt, on_interrupt, box);
  box->ctx = JS_NewContext(box->rt);
  if (!box->ctx) {
    JS_FreeRuntime(box->rt);
    free(box);
    return NULL;
  }
  return box;
}

void qjs_box_free(QjsBox *box) {
  if (!box) return;
  JS_FreeContext(box->ctx);
  JS_FreeRuntime(box->rt);
  free(box);
}

int qjs_eval(QjsBox *box, const char *source, const char *filename,
             int64_t timeout_ms, char **out) {
  *out = NULL;
  if (!box) return QJS_THREW;
  box->interrupted = 0;
  box->deadline_ms = timeout_ms > 0 ? now_ms() + timeout_ms : 0;

  JSValue val = JS_Eval(box->ctx, source, strlen(source),
                        filename ? filename : "<extension>",
                        JS_EVAL_TYPE_GLOBAL);
  int rc = QJS_OK;

  if (JS_IsException(val)) {
    JSValue exc = JS_GetException(box->ctx);
    const char *msg = JS_ToCString(box->ctx, exc);
    if (box->interrupted) {
      rc = QJS_TIMEOUT;
    } else if (msg && strstr(msg, "out of memory")) {
      rc = QJS_OOM;
    } else {
      rc = QJS_THREW;
    }
    if (msg) {
      *out = strdup(msg);
      JS_FreeCString(box->ctx, msg);
    }
    JS_FreeValue(box->ctx, exc);
  } else {
    const char *s = JS_ToCString(box->ctx, val);
    if (s) {
      *out = strdup(s);
      JS_FreeCString(box->ctx, s);
    }
  }
  JS_FreeValue(box->ctx, val);
  return rc;
}

int64_t qjs_memory_used(QjsBox *box) {
  if (!box) return -1;
  JSMemoryUsage usage;
  JS_ComputeMemoryUsage(box->rt, &usage);
  return (int64_t)usage.malloc_size;
}

void qjs_string_free(char *s) { free(s); }
