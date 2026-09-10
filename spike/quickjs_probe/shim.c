// Spike shim: the smallest surface that answers the only question T007 asks —
// can the host enforce a deadline and a memory ceiling on untrusted code, and
// does a breach kill exactly one call and nothing else?
//
// The deadline lives in C rather than in a Dart callback on purpose: the
// interrupt handler runs on the engine's own thread, thousands of times a
// second, and crossing into Dart there would measure the bridge, not the
// engine.
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

#include "quickjs.h"

typedef struct QjsBox {
  JSRuntime *rt;
  JSContext *ctx;
  int64_t deadline_ms;   // absolute; 0 means no deadline
  int interrupted;
} QjsBox;

static int64_t now_ms(void) {
  struct timespec ts;
  clock_gettime(CLOCK_MONOTONIC, &ts);
  return (int64_t)ts.tv_sec * 1000 + ts.tv_nsec / 1000000;
}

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

QjsBox *qjs_new(size_t memory_limit, size_t stack_size) {
  QjsBox *box = (QjsBox *)calloc(1, sizeof(QjsBox));
  if (!box) return NULL;
  box->rt = JS_NewRuntime();
  if (!box->rt) { free(box); return NULL; }
  if (memory_limit > 0) JS_SetMemoryLimit(box->rt, memory_limit);
  if (stack_size > 0) JS_SetMaxStackSize(box->rt, stack_size);
  JS_SetInterruptHandler(box->rt, on_interrupt, box);
  box->ctx = JS_NewContext(box->rt);
  if (!box->ctx) { JS_FreeRuntime(box->rt); free(box); return NULL; }
  return box;
}

void qjs_free(QjsBox *box) {
  if (!box) return;
  JS_FreeContext(box->ctx);
  JS_FreeRuntime(box->rt);
  free(box);
}

// Result codes. 0 ok, 1 script threw, 2 deadline exceeded, 3 out of memory.
#define QJS_OK 0
#define QJS_THREW 1
#define QJS_TIMEOUT 2
#define QJS_OOM 3

int qjs_eval(QjsBox *box, const char *code, int64_t timeout_ms, char **out) {
  *out = NULL;
  box->interrupted = 0;
  box->deadline_ms = timeout_ms > 0 ? now_ms() + timeout_ms : 0;

  JSValue val = JS_Eval(box->ctx, code, strlen(code), "<spike>", JS_EVAL_TYPE_GLOBAL);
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
    if (msg) { *out = strdup(msg); JS_FreeCString(box->ctx, msg); }
    JS_FreeValue(box->ctx, exc);
  } else {
    const char *s = JS_ToCString(box->ctx, val);
    if (s) { *out = strdup(s); JS_FreeCString(box->ctx, s); }
  }
  JS_FreeValue(box->ctx, val);
  return rc;
}

void qjs_free_str(char *s) { free(s); }
