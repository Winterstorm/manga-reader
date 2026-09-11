# Implementation Plan: Extension Engine and Source API Contract

**Branch**: `001-extension-engine-contract` | **Date**: 2026-09-10 | **Spec**: [spec.md](./spec.md)
**Input**: Feature specification from `/specs/001-extension-engine-contract/spec.md`

## Summary

Deliver the source contract the whole application will speak, a QuickJS-based
extension runtime that cannot escape its sandbox, and a built-in MangaDex source
that proves the contract against a real service — in that order of risk, not
that order of code. The engine is the project's most irreversible decision, so a
throwaway spike proves it can enforce a timeout and a memory ceiling on all five
platforms before anything is built on top of it.

The work is split into phases that each end in something testable and useful.
Phase 4 (verification challenges and sign-ins) is specified here but deliberately
implemented after the design system exists; the contract already carries the
typed failures it needs, so nothing downstream is blocked by that deferral.

## Technical Context

**Language/Version**: Dart 3.11.5 / Flutter 3.41.7 (stable)  
**Primary Dependencies**: project-owned FFI binding to QuickJS (quickjs-ng), built from source; `drift` for local persistence and versioned migrations; `dio` for HTTP with a host-enforced interceptor chain; `package:html` for host-side HTML parsing; `webview_flutter` and platform equivalents for Phase 4 only  
**Storage**: SQLite via Drift, with generated per-version schema snapshots and forward migration tests; filesystem for the image cache  
**Testing**: `flutter_test` for unit and widget tests, `integration_test` for the four constitutional flows, recorded HTTP responses as fixtures, a synthetic reference extension and a suite of deliberately hostile extensions  
**Target Platform**: Android and iOS primary; macOS, Windows and Linux declared targets  
**Project Type**: cross-platform Flutter application; this feature is its source and extension layer  
**Performance Goals**: engine overhead p95 < 50 ms for the fixed reference listing payload (`test/fixtures/recorded/listing_reference.json`, 20 items, ~77 KB) and < 150 ms for a 1000-entry chapter list; cold engine init p95 < 200 ms off the first frame; source layer consuming no more than 10% of the constitution's 1500 ms first-page budget  
**Constraints**: 32 MB engine heap ceiling per extension, 100 MB total with three sources loaded, 200 MB response cache ceiling with LRU eviction; metadata lane 2 in flight and 1/s per source, page image lane 6 in flight; no source call on the UI thread  
**Scale/Scope**: 61 functional requirements across 8 groups, 14 success criteria, 5 user stories, 13 key entities. Expected steady state of 3–10 enabled sources, chapter lists up to several thousand entries

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

*Derived from `.specify/memory/constitution.md` v1.0.1. Mark every gate as
PASS / FAIL / N/A with a one-line justification. A FAIL without an entry in
Complexity Tracking blocks the research phase.*

| # | Gate | Principle | Status |
|---|------|-----------|--------|
| 1 | No extension in a native binary format (APK/Dalvik) is loaded or executed; packages are portable and interpreted | I | **PASS** — packages are JavaScript interpreted by QuickJS; FR-007 forbids native extension binaries. The engine itself is native, the extensions never are |
| 2 | Every new capability exposed to extensions goes through the host API, with a timeout, a memory ceiling and host-side rate limiting | I | **PASS** — R2 gives one runtime per extension with `JS_SetMemoryLimit` and an interrupt-handler deadline, on its own isolate; R4 puts rate limiting in the client below anything an extension can reach. This gate is what disqualified JavaScriptCore (see research R1) |
| 3 | Neither the UI nor the domain imports types, errors or symbols from the JS engine; the domain is testable with test doubles | II | **PASS** — the engine lives behind `SourceRepository`; Phase 1 ships the contract, the built-in source and a fake, all with no engine present (FR-031 to FR-033, SC-008) |
| 4 | The feature is usable without the user configuring sources or repositories; empty state, error state and fallback are specified and jargon-free | III | **PASS** — Phase 1 alone delivers a usable app with the embedded MangaDex source; the spec's empty-state table covers 12 situations, each with an action |
| 5 | If it touches the reader or image loading, it declares its budgets (frame budget, first-page p95, preload, cache ceiling) and how they are measured | IV | **PASS** — declared in the spec's Non-Functional Budgets and restated in Technical Context, each with an automated check that fails the build on regression |
| 6 | The UI consumes design system tokens exclusively; no animation without semantic function; density adapted to the target platform | V | **PASS with deferral** — phases 0–3 and 5 ship no widgets. They deliver the state and operations behind four user-facing controls (FR-009b, FR-012a, FR-024, FR-041) plus a message catalogue; the later UI feature draws them, and that is where the design system applies. Phase 4 is deferred for the same reason. Recorded in Complexity Tracking |
| 7 | Every flow is completable with keyboard and gamepad, with visible focus, AA contrast and screen reader semantics | VI | **Deferred, not N/A** — an earlier draft marked this N/A on the grounds that no screens are produced. That was wrong: four user-facing controls (FR-009b, FR-012a, FR-024, FR-041) are in scope here as state and operations. Their keyboard, gamepad, focus, contrast and screen-reader obligations bind Phase 4 and the UI feature that renders them, and that feature MUST satisfy this gate on its own — it does not inherit this deferral |
| 8 | New data is local, exportable in the backup, and introduces no dependency on a server of our own and no telemetry by default | VII | **PASS** — FR-034 to FR-037 define the backup contribution; secrets are excluded by FR-035; the cache is excluded by FR-042; no project-operated service exists anywhere in the design |
| 9 | Tests are written first; there is a contract test if the extension API changes and a tested migration if the schema changes | VIII, IX | **PASS** — the contract test suite is the deliverable that both the built-in source and the reference extension must satisfy (SC-002); Drift schema snapshots make every migration testable forward from real prior-version data |

**Post-design re-check**: unchanged. The design introduced no capability that
bypasses the host API, no engine type reachable from the domain, and no new data
that escapes the backup or the sandbox. Gate 6's deferral is the only deviation
and it is recorded below.

## Phasing

Each phase ends in something that can be demonstrated and tested on its own.

### Phase 0 — Engine feasibility spike (throwaway, timeboxed)

Prove, before committing, that a project-owned FFI binding to quickjs-ng can be
built and can enforce containment on all five platforms.

Exit criteria, all measured, none assumed:
- Builds and runs on Android, iOS, macOS, Windows and Linux.
- An infinite loop is terminated by the interrupt handler within its deadline.
- An allocation past `JS_SetMemoryLimit` aborts that call and nothing else.
- Execution happens on a dedicated isolate and drops no frame on the UI thread.
- A round trip of a realistic listing payload stays inside the 50 ms overhead
  budget.

The spike is deleted. If it fails, the plan stops and the engine decision is
reopened — that is the point of doing it first.

### Phase 1 — Contract, domain and the built-in source *(User Story 1)*

Generate the Flutter project. Define `SourceRepository` and its models. Build
the rate-limited HTTP client with its lanes and the response cache. Implement
the embedded MangaDex source directly in Dart, plus a fake source for tests.
No JavaScript anywhere.

Delivers a usable app against a real service and gives the UI real data to
iterate on. Covers FR-001 to FR-006, FR-013a to FR-013d, FR-028 to FR-033,
FR-038 to FR-043.

### Phase 2 — Runtime and sandbox *(User Story 3)*

Promote the spike into a real binding. One runtime per extension, per-call
timeout and memory ceiling, denied-capability logging, result validation at the
boundary. Wire the host API surface: HTTP, scoped preferences, parsing.

Gate: the hostile-extension suite passes with zero crashes and zero data loss.
Covers FR-007, FR-013 to FR-017, FR-020 to FR-024.

### Phase 3 — Packaging, lifecycle and versioning *(User Stories 2 and 4)*

Manifest schema, package loading and unloading, multiple sources per package,
per-source enable and disable, identifier immutability and the retirement map,
host API version negotiation and refusal, adult-content default.

Gate: the same contract test suite that Phase 1's built-in source passes also
passes, unmodified, against the reference extension. Covers FR-008 to FR-012c,
FR-009a to FR-009c, FR-011a to FR-011c, FR-025 to FR-027.

This phase also produces the first **real** extension, for WeebCentral. The
reason is not catalogue coverage, it is that `host.parse.html` currently has
no consumer at all — the built-in source is JSON end to end — and an API with
no users is an API that is wrong in ways nobody has noticed yet. WeebCentral
is HTML, needs per-source headers, and may challenge, so it exercises three
parts of the sandbox boundary that MangaDex never touches.

It stays an extension rather than becoming a second built-in source, and that
is the whole point: a scraper embedded in the binary turns every markup change
into an app release shipped through sideload and F-Droid, while the same
scraper as an extension is fixed by an update the user receives from inside
the app. That property is why the extension system exists, and the built-in
source is the last place to give it away.

### Phase 4 — Sessions and sign-in *(User Story 5)* — **deferred**

Verification challenges and authenticated sources. Deferred until the design
system exists, because it is the only phase requiring screens. Until it lands,
a source needing either simply reports the typed failure FR-005 already defines.
Covers FR-018 to FR-019c.

### Phase 5 — Backup contribution

Export and import of installed package references, enabled sources and source
preferences, with secrets excluded and restores that survive an unobtainable
package. Covers FR-034 to FR-037.

### The four constitutional integration flows

Principle VIII requires four flows to have a green integration test at all
times. Only one of them belongs to this feature, and pretending otherwise would
hide a real gap, so this is where each one arrives:

| Flow | Owner | Status |
|---|---|---|
| Add a repository and install an extension | Repository management feature | Not yet specified. This feature covers loading a package that is already present |
| Search for and open a title | **This feature** | `integration_test/first_launch_test.dart` (T021) |
| Read a chapter end to end preserving progress | Reader feature | Not yet specified |
| Download a chapter and read it in airplane mode | Downloads feature | Not yet specified. This feature's offline test (T066) covers cached metadata, not downloaded chapters |

The principle binds the project, not this feature in isolation. Until the other
three exist, the suite is incomplete by construction and that is a known,
recorded state rather than an oversight.

### Phase numbering

`tasks.md` numbers its phases differently, because it adds a Setup phase and a
Polish phase that have no design-level counterpart. The mapping is:

| plan.md | tasks.md | Note |
|---|---|---|
| — | Phase 1 Setup | Project generation, dependencies, CI |
| Phase 0 spike | Phase 2 Foundational, T007 | Gates everything below it |
| Phase 1 | Phase 2 Foundational (T008–T019) + Phase 3 US1 | The contract, persistence, HTTP and cache are foundational for every story, so they sit in Foundational rather than inside User Story 1 |
| Phase 2 | Phase 4 US3 | Runtime and sandbox |
| Phase 3 | Phase 5 US2 + Phase 6 US4 | Packaging, then versioning and identity |
| Phase 4 | Phase 7 US5 | Deferred |
| Phase 5 | Phase 8 Polish (T064, T065) | Backup contribution |

## Project Structure

### Documentation (this feature)

```text
specs/001-extension-engine-contract/
├── plan.md              # This file
├── spec.md              # Feature specification
├── research.md          # Phase 0 output — engine, persistence, HTTP, parsing decisions
├── data-model.md        # Phase 1 output — entities, schema, migrations
├── quickstart.md        # Phase 1 output — how to run, test and write a source
├── contracts/           # Phase 1 output
│   ├── source-repository.md      # Domain-facing contract
│   ├── host-api.md               # Surface exposed to extension code
│   └── extension-manifest.schema.json
├── checklists/
│   └── requirements.md
└── tasks.md             # Phase 2 output (/speckit-tasks — NOT created here)
```

### Source Code (repository root)

```text
lib/
├── domain/                    # Engine-free. Principle II lives or dies here.
│   ├── model/                 # Title, Chapter, PageReference, PagedResult, SourceFailure
│   ├── repository/            # SourceRepository interface
│   └── usecase/
├── data/
│   ├── http/                  # dio client, rate limit lanes, Retry-After, User-Agent
│   ├── cache/                 # response cache, expiry by kind, eviction
│   ├── persistence/           # drift database, DAOs, versioned migrations
│   └── source/
│       ├── builtin/           # MangaDex, plain Dart, no engine
│       ├── registry/          # source catalogue, enable/disable, identity rules
│       └── extension/         # SourceRepository implementation backed by the engine
├── engine/                    # The only place that knows JavaScript exists
│   ├── ffi/                   # generated + hand-written quickjs-ng bindings
│   ├── runtime/               # per-extension runtime, isolate, timeout, memory ceiling
│   ├── hostapi/               # the surface exposed into the sandbox
│   └── package/               # manifest parsing, load/unload, version negotiation
└── app/                       # composition root and DI wiring only

native/
└── quickjs/                   # vendored quickjs-ng + per-platform build files

test/
├── contract/                  # the suite both the built-in source and the reference extension must pass
├── unit/
├── performance/               # budget benchmarks over recorded responses
└── fixtures/
    ├── recorded/              # recorded HTTP responses
    └── extensions/            # reference extension + the hostile suite

integration_test/              # device-run flows; Flutter requires this at the repository root,
                               # not under test/
```

**Structure Decision**: four layers with one hard rule — nothing outside
`lib/engine/` may name JavaScript, QuickJS or FFI, and `lib/domain/` may import
nothing from `lib/data/` or `lib/engine/`. This is enforced by a dependency test
in `test/unit/`, not by convention, because Principle II is otherwise the first
thing to erode. `native/` exists because we own the engine build (research R1).

## Complexity Tracking

| Violation | Why Needed | Simpler Alternative Rejected Because |
|-----------|------------|--------------------------------------|
| Gates 6 and 7: four user-facing controls (FR-009b, FR-012a, FR-024, FR-041) and all of Phase 4 need screens before a design system exists | Those capabilities are specified here and must exist as state and operations; verification challenges and sign-in are unavoidably interactive | Building screens now against ad-hoc styling would put magic values in the UI and require rewriting them later. Splitting state from rendering costs nothing here, because this feature exposes the operations and the UI feature draws them. The accessibility obligations transfer with the controls and are recorded as binding on that feature, not discharged |
| Project-owned native engine build across five platforms | FR-021's enforced memory ceiling has no public API in JavaScriptCore, and the maintained shelf packages either use it on Apple platforms or are abandoned or experimental (research R1) | Every off-the-shelf alternative fails a NON-NEGOTIABLE principle or bets it on an unmaintained dependency. The cost is contained by making Phase 0 a throwaway spike with measured exit criteria, so the bet is tested before it is taken |
