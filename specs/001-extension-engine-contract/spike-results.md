# T007 Spike Results — QuickJS containment feasibility

**Date**: 2026-09-10 · **Engine**: quickjs-ng 0.16.2 (commit `5301314`, 2026-09-09)
**Status**: **PASS on the platform that could be executed. NOT COMPLETE.**

The spike exists to answer one question before anything is built on top of it:
can a project-owned FFI binding to QuickJS enforce a per-call deadline and a
per-runtime memory ceiling, contain a breach to the offending call, and do it
inside the latency budget? On macOS the answer is unambiguous yes, with far
more headroom than the budget assumed.

## Engine health, checked rather than assumed

quickjs-ng's most recent commit is one day old, and all three containment APIs
the plan depends on are present in `quickjs.h`: `JS_SetMemoryLimit`,
`JS_SetInterruptHandler`, `JS_SetMaxStackSize`. This is the evidence behind
research R1 that the abandoned `flutter_qjs` and JavaScriptCore-on-Apple were
correctly rejected.

## Measurements

Host: macOS, Apple silicon. Release build, 32 MB memory ceiling, 1 MB stack.

| Criterion | Threshold | Measured | Verdict |
|---|---|---|---|
| C1 Load and evaluate | works | works | PASS |
| C2 Infinite loop terminated | within 110% of a 5000 ms deadline (5500 ms) | **4999 ms** | PASS |
| C3 Memory ceiling contains the breach | allocation refused; a second runtime unaffected | victim returned `InternalError: out of memory`; neighbour still evaluated correctly | PASS |
| C4 Hostile loop does not stall another isolate | zero gaps beyond 3× the 16.6 ms budget | 554 ticks over 10 s, **worst gap 20 ms**, zero beyond budget | PASS (proxy) |
| C5 Reference payload round-trip | p95 < 50 ms | **p95 0.57 ms, median 0.44 ms** over 100 iterations of the 50 KB reference payload | PASS |

C5 has roughly 88× headroom against its budget. That number was set as a
reasoned guess in the specification; it turns out to be extremely generous for
parsing work of this size, and should be revisited downward once the real host
API adds its own overhead, rather than left as a target nothing can fail.

C4 is explicitly a **proxy**, not a frame measurement. It proves the
precondition — a hostile loop runs where it cannot block the measuring isolate
— but a real frame budget measurement needs a running app and belongs to T038.

## Platform coverage

| Platform | Builds | Runs | Note |
|---|---|---|---|
| macOS arm64 | ✅ | ✅ | All five criteria measured here |
| iOS arm64 | ✅ | ❌ | Compiles clean via the Xcode generator. No device attached, so not executed |
| Android arm64-v8a | ✅ | ❌ | NDK 28.2.13676358, 6.7 MB `.so` |
| Android armeabi-v7a | ✅ | ❌ | 4.8 MB `.so` |
| Android x86_64 | ✅ | ❌ | 7.1 MB `.so` |
| Linux | ❌ | ❌ | **Blocked**: no Linux host and no CI, because the repository has no remote |
| Windows | ❌ | ❌ | **Blocked**: same reason |

## What this does and does not license

It licenses proceeding with the plan's engine decision on Apple and Android.
It does **not** discharge T007, whose exit criterion is five platforms. Two
remain unverified and one of them, Linux, is also where the embedded browser
gap of FR-018b already sits — if QuickJS turned out to be a problem there too,
Linux would be carrying two independent deficits and would deserve an explicit
decision rather than a drift into being unsupported.

## Remaining work before T007 can be checked off

1. Create a git remote so the CI workflow written in T005 can run.
2. Run the Linux and Windows legs there.
3. Execute, not merely compile, the iOS and Android legs on a device or
   emulator.

The spike is kept, not deleted, until those three are done. Deleting it now
would destroy the only harness that can answer them.
