#include "quickjs_ffi.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

#include "quickjs/quickjs.h"

// One outstanding host request: the promise the extension is waiting on,
// plus the JSON it asked with.
typedef struct PendingCall {
  int64_t id;
  char *request_json;      // owned; freed when handed to the host
  JSValue resolve;
  JSValue reject;
  int delivered;           // request handed out but not yet settled
  struct PendingCall *next;
} PendingCall;

struct QjsBox {
  JSRuntime *rt;
  JSContext *ctx;
  int64_t deadline_ms;  // absolute; 0 disables
  int interrupted;

  PendingCall *calls;
  int64_t next_call_id;

  // The value a suspended qjs_eval_async is waiting on.
  JSValue pending;
  int has_pending;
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

static PendingCall *find_call(QjsBox *box, int64_t id) {
  for (PendingCall *c = box->calls; c; c = c->next) {
    if (c->id == id) return c;
  }
  return NULL;
}

static void drop_call(QjsBox *box, PendingCall *target) {
  PendingCall **link = &box->calls;
  while (*link) {
    if (*link == target) {
      *link = target->next;
      JS_FreeValue(box->ctx, target->resolve);
      JS_FreeValue(box->ctx, target->reject);
      free(target->request_json);
      free(target);
      return;
    }
    link = &(*link)->next;
  }
}

// __hostCall(opName, argsJson) -> Promise
//
// Everything the host offers funnels through this one function. A narrow
// bridge is easier to audit than a wide one, and the facade that makes it
// pleasant to use is plain JavaScript installed on top (see host_facade.js),
// where it cannot grant anything the bridge does not already allow.
static JSValue host_call(JSContext *ctx, JSValueConst this_val, int argc,
                         JSValueConst *argv) {
  (void)this_val;
  QjsBox *box = (QjsBox *)JS_GetContextOpaque(ctx);
  if (!box || argc < 2) {
    return JS_ThrowTypeError(ctx, "host call requires an operation and arguments");
  }

  const char *op = JS_ToCString(ctx, argv[0]);
  const char *args = JS_ToCString(ctx, argv[1]);
  if (!op || !args) {
    if (op) JS_FreeCString(ctx, op);
    if (args) JS_FreeCString(ctx, args);
    return JS_ThrowTypeError(ctx, "host call arguments must be strings");
  }

  JSValue funcs[2];
  JSValue promise = JS_NewPromiseCapability(ctx, funcs);
  if (JS_IsException(promise)) {
    JS_FreeCString(ctx, op);
    JS_FreeCString(ctx, args);
    return promise;
  }

  PendingCall *call = (PendingCall *)calloc(1, sizeof(PendingCall));
  call->id = ++box->next_call_id;
  call->resolve = funcs[0];
  call->reject = funcs[1];

  // {"id":N,"op":"...","args":<verbatim json>}
  size_t len = strlen(op) + strlen(args) + 64;
  call->request_json = (char *)malloc(len);
  snprintf(call->request_json, len, "{\"id\":%lld,\"op\":\"%s\",\"args\":%s}",
           (long long)call->id, op, args);

  call->next = box->calls;
  box->calls = call;

  JS_FreeCString(ctx, op);
  JS_FreeCString(ctx, args);
  return promise;
}

int qjs_install_host(QjsBox *box) {
  if (!box) return -1;
  JS_SetContextOpaque(box->ctx, box);
  JSValue global = JS_GetGlobalObject(box->ctx);
  JSValue fn = JS_NewCFunction(box->ctx, host_call, "__hostCall", 2);
  JS_SetPropertyStr(box->ctx, global, "__hostCall", fn);
  JS_FreeValue(box->ctx, global);
  return 0;
}

// QuickJS measures its stack ceiling from the native stack pointer it last
// recorded, which by default is where the runtime was created. A Dart
// isolate is not pinned to one OS thread: each call may arrive on a
// different worker thread whose stack is somewhere else entirely. Measured
// from a stale address, a call on a lower stack is refused as an overflow
// before any JavaScript has recursed — which is how a non-recursive call
// failed on an iPhone and never on an emulator. Every entry point that runs
// JavaScript re-anchors the ceiling on the thread it is actually on.
static void anchor_stack(QjsBox *box) { JS_UpdateStackTop(box->rt); }

QjsBox *qjs_box_new(size_t memory_limit, size_t stack_size) {
  QjsBox *box = (QjsBox *)calloc(1, sizeof(QjsBox));
  if (!box) return NULL;
  box->pending = JS_UNDEFINED;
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
  anchor_stack(box);
  while (box->calls) drop_call(box, box->calls);
  if (box->has_pending) JS_FreeValue(box->ctx, box->pending);
  JS_FreeContext(box->ctx);
  JS_FreeRuntime(box->rt);
  free(box);
}

int qjs_eval(QjsBox *box, const char *source, const char *filename,
             int64_t timeout_ms, char **out) {
  *out = NULL;
  if (!box) return QJS_THREW;
  anchor_stack(box);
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

int qjs_eval_async(QjsBox *box, const char *source, const char *filename,
                   int64_t timeout_ms, char **out) {
  *out = NULL;
  if (!box) return QJS_THREW;
  anchor_stack(box);
  if (box->has_pending) {
    JS_FreeValue(box->ctx, box->pending);
    box->has_pending = 0;
  }
  box->interrupted = 0;
  box->deadline_ms = timeout_ms > 0 ? now_ms() + timeout_ms : 0;

  JSValue val = JS_Eval(box->ctx, source, strlen(source),
                        filename ? filename : "<extension>",
                        JS_EVAL_TYPE_GLOBAL);
  // The clock stops the moment JavaScript stops running. Time spent waiting
  // for the host is the host's, and charging it to the extension's deadline
  // would make a slow network look like a hostile loop.
  box->deadline_ms = 0;

  if (JS_IsException(val)) {
    JSValue exc = JS_GetException(box->ctx);
    const char *msg = JS_ToCString(box->ctx, exc);
    int rc;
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
    JS_FreeValue(box->ctx, val);
    return rc;
  }
  box->pending = val;
  box->has_pending = 1;
  return QJS_PENDING;
}

char *qjs_next_request(QjsBox *box) {
  if (!box) return NULL;
  for (PendingCall *c = box->calls; c; c = c->next) {
    if (!c->delivered) {
      c->delivered = 1;
      return strdup(c->request_json);
    }
  }
  return NULL;
}

void qjs_settle(QjsBox *box, int64_t id, int ok, const char *json) {
  if (!box) return;
  anchor_stack(box);
  PendingCall *call = find_call(box, id);
  if (!call) return;

  JSValue value = JS_ParseJSON(box->ctx, json ? json : "null",
                               json ? strlen(json) : 4, "<host>");
  if (JS_IsException(value)) {
    JS_FreeValue(box->ctx, value);
    value = JS_NULL;
  }
  JSValue fn = ok ? call->resolve : call->reject;
  JSValue result = JS_Call(box->ctx, fn, JS_UNDEFINED, 1, (JSValueConst *)&value);
  JS_FreeValue(box->ctx, result);
  JS_FreeValue(box->ctx, value);
  drop_call(box, call);
}

int qjs_poll(QjsBox *box, int64_t timeout_ms, char **out) {
  *out = NULL;
  if (!box || !box->has_pending) return QJS_THREW;
  anchor_stack(box);

  // Draining the microtask queue is JavaScript running again, so the
  // deadline applies to it too.
  box->interrupted = 0;
  box->deadline_ms = timeout_ms > 0 ? now_ms() + timeout_ms : 0;
  JSContext *pending_ctx;
  for (;;) {
    int rc = JS_ExecutePendingJob(box->rt, &pending_ctx);
    if (rc <= 0) break;
  }
  box->deadline_ms = 0;
  if (box->interrupted) return QJS_TIMEOUT;

  // Not every evaluation returns a promise. An extension's entry point
  // typically returns whatever its last statement produced, and treating
  // that object as a promise asks QuickJS for the result of something that
  // has none.
  if (!JS_IsPromise(box->pending)) {
    const char *s = JS_ToCString(box->ctx, box->pending);
    if (s) { *out = strdup(s); JS_FreeCString(box->ctx, s); }
    return QJS_OK;
  }

  JSPromiseStateEnum state = JS_PromiseState(box->ctx, box->pending);
  if (state == JS_PROMISE_NOT_A_PROMISE) {
    const char *s = JS_ToCString(box->ctx, box->pending);
    if (s) { *out = strdup(s); JS_FreeCString(box->ctx, s); }
    return QJS_OK;
  }
  if (state == JS_PROMISE_PENDING) return QJS_PENDING;

  JSValue result = JS_PromiseResult(box->ctx, box->pending);
  const char *s = JS_ToCString(box->ctx, result);
  if (s) { *out = strdup(s); JS_FreeCString(box->ctx, s); }
  JS_FreeValue(box->ctx, result);
  return state == JS_PROMISE_FULFILLED ? QJS_OK : QJS_THREW;
}

void qjs_string_free(char *s) { free(s); }
