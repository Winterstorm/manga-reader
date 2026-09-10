# Phase 0 Research: Extension Engine and Source API Contract

**Feature**: `001-extension-engine-contract` | **Date**: 2026-09-10
**Input**: unknowns extracted from the plan's Technical Context

## R1. JavaScript engine for a Flutter app on five platforms

**Decision**: a thin, project-owned Dart FFI binding to **QuickJS (quickjs-ng
fork)**, statically linked and built from source per platform, wrapped in an
internal Dart package. The same engine on every platform. Validated by a
timeboxed throwaway spike before any other implementation work begins.

**Rationale**: FR-021 requires an enforced timeout *and* an enforced memory
ceiling per call, and that requirement descends from Principle I, which is
NON-NEGOTIABLE. QuickJS is the only candidate that offers both as first-class C
APIs: `JS_SetInterruptHandler` for the timeout, `JS_SetMemoryLimit` and
`JS_SetMaxStackSize` for the ceiling. Homogeneity is a second, independent
reason: a contract that must behave identically for every extension author is
undermined if Apple platforms run a different engine than the rest.

**Alternatives considered**:

| Option | Status | Why rejected |
|---|---|---|
| `flutter_js` 0.8.7 | Healthiest of the shelf options — 360 likes, 96.1k downloads, published ~7 months ago, all five platforms | Uses **JavaScriptCore on iOS and macOS** and QuickJS elsewhere. JavaScriptCore exposes **no public memory-limit API**, and its execution time limit (`JSContextGroupSetExecutionTimeLimit`) lives in `JSContextRefPrivate.h` — private API, unstable across OS releases. FR-021 therefore cannot be satisfied on Apple platforms. Two engines also means two behaviours for the same extension |
| `flutter_qjs` 0.3.7 | **Last published four years ago**, 31 likes, 141 weekly downloads | Abandoned. Documented reference-leak caveat since 0.3.3 requiring manual `free()`. No documented interrupt handler or memory limit. This is the package named as the candidate in `CLAUDE.md`; that suggestion does not survive contact with its current state |
| `quickjs` (lindeer) 1.0.1 | Published ~23 months ago, 7 likes, 63 weekly downloads, all native platforms | Requires `dart --enable-experiment=native-assets`. Betting a NON-NEGOTIABLE principle on an experimental toolchain flag and a package with 63 weekly downloads is not a defensible risk |
| Write our own engine | — | Absurd for the value delivered |

**Cost accepted**: we own a native build for five platforms — CMake for
Android/Linux/Windows, Xcode toolchain for iOS/macOS — plus the FFI surface and
its memory discipline. This is the single largest engineering cost in the
feature and the reason Phase 0 is a spike with explicit exit criteria rather
than a task list.

**Open risk**: iOS forbids JIT, but QuickJS is a bytecode interpreter and needs
none, so it is technically viable. Distribution on iOS outside the App Store
remains hard for independent reasons already accepted by the constitution.

## R2. Enforcing the sandbox

**Decision**: one QuickJS runtime *per extension*, created with a memory limit,
executed on a dedicated Dart isolate, with an interrupt handler that trips on a
wall-clock deadline. No host function is registered on the JS global object
except the explicitly specified host API. Every value crossing the boundary is
copied, never shared by reference.

**Rationale**: a runtime per extension gives isolation for free — one
extension's heap cannot starve another's, and killing it is bounded. Running on
its own isolate keeps FR-021's termination from blocking the UI thread, which
the frame budget demands. Copying values prevents an extension from retaining a
live handle to host state.

**Alternatives considered**: one shared runtime with a context per extension
(cheaper, but a memory limit in QuickJS is per-runtime, so one extension could
exhaust the shared ceiling — fails FR-022); running on the main isolate
(simplest, but a 15-second hostile loop would freeze the app).

## R3. Local persistence with versioned migrations

**Decision**: SQLite through **Drift**, with Drift's versioned schema migrations
and its generated schema snapshots used to test every upgrade path forward on
real data from the previous version.

**Rationale**: Principle IX requires versioned, tested migrations; Drift is the
only mainstream Dart option that generates per-version schema snapshots and
gives a first-class harness for migration tests. It runs on all five platforms.

**Alternatives considered**: Isar (fast, but its migration story is weaker and
its maintenance has been uneven); raw `sqlite3` (full control, but every
migration test harness would be hand-built); Hive (no schema, no migrations —
disqualified by Principle IX).

## R4. HTTP with host-enforced rate limiting

**Decision**: `dio` with a custom interceptor implementing the per-source,
per-request-kind lanes of FR-013a, backed by a token bucket per lane and a
shared scheduler. Response caching (FR-038 to FR-043) is a second interceptor
writing to the Drift database for metadata and to the filesystem for images.

**Rationale**: the lanes must be enforced *below* anything an extension can
reach (FR-013d), so they belong in the client, not in a wrapper an extension
calls. `dio`'s interceptor chain gives one enforcement point for rate limiting,
caching, `Retry-After` handling and User-Agent, which is exactly the set of
obligations the constitution's network-citizenship rules impose.

**Alternatives considered**: `package:http` with a wrapping client (workable,
fewer batteries, would mean hand-rolling the interceptor chain); per-source
clients (loses the global scheduler needed to bound total concurrency).

## R5. HTML and JSON parsing offered to extensions

**Decision**: expose a small host-side parsing API backed by `package:html` for
HTML and Dart's own JSON decoder, returning plain data structures across the
boundary. Extensions never receive a live DOM object.

**Rationale**: FR-014 exists so that parsing does not require capabilities
beyond the sandbox. Handing over a live object graph would be a capability leak
and a performance trap across the FFI boundary; a query-in, data-out API keeps
the boundary narrow and cheap.

**Alternatives considered**: bundling a JS DOM library inside the sandbox
(large, slow, and it would still need network access to be useful); giving
extensions raw response bodies only (pushes every author into writing regex
parsers — the failure mode that makes source extensions break constantly).

## R6. Embedded browser for verification challenges

**Decision**: `webview_flutter` on Android and iOS; the platform WebView on
macOS and Windows through the corresponding community plugins; **no support on
Linux**, where a challenged source degrades to the ordinary unreachable-source
path already specified in FR-018b.

**Rationale**: the spec already accepts this gap explicitly rather than
pretending otherwise. Deciding it here prevents a later attempt to close it with
an automated solver, which the spec rejects on purpose.

**Status**: this decision belongs to the phase that is deferred (see the plan's
phasing). It is recorded now so the contract reserves the right shape for it.

## R7. Where the flutter project comes from

**Decision**: the plan's first implementation task generates the Flutter project
with an explicit organisation and Dart package name. Both are changeable before
distribution: the display name is a per-platform string, the Dart package name
is a mechanical find/replace, and the application identifier only becomes
expensive to change once a binary has been distributed.

**Rationale**: the product name is undecided and the constitution records that
as a deferred TODO. Blocking all implementation on a naming decision is the
wrong trade; blocking *distribution* on it is the right one.

**Open decision for the user**: the reverse-DNS organisation prefix, which
depends on which domain is controlled, not on the product name.
