---

description: "Task list for feature 001 — extension engine and source API contract"
---

# Tasks: Extension Engine and Source API Contract

**Input**: Design documents from `/specs/001-extension-engine-contract/`
**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/, quickstart.md

**Tests**: NOT optional in this project. Principle VIII of
`.specify/memory/constitution.md` is NON-NEGOTIABLE: all domain logic and the
entire extension engine are developed by writing the failing test first, and
every screen carries widget tests for its empty, loading and error states. Test
tasks MUST precede the implementation tasks they cover, and MUST NOT depend on
the network or on real sources (recorded responses are used).

**Task categories required by the constitution** — include them where they apply:

- `[TEST]` failing test, written before the implementation (Principle VIII)
- `[CONTRACT]` contract test for the extension API (Principles I, IX)
- `[MIGRATION]` versioned and tested schema migration (Principle IX)
- `[DESIGN]` design system tokens, never magic values (Principle V)
- `[A11Y]` keyboard and gamepad navigation, visible focus, contrast, semantics (Principle VI)
- `[EMPTY]` empty state, error state and fallback for the screen (Principle III)
- `[PERF]` measurement against the budget declared in the spec (Principle IV)

**Organization**: Tasks are grouped by user story to enable independent implementation and testing of each story.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (e.g., US1, US2, US3)
- Include exact file paths in descriptions

## Path Conventions

Paths follow the structure decided in `plan.md`: `lib/domain`, `lib/data`,
`lib/engine`, `lib/app`, `native/`, `test/`.

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Bring the project into existence. It does not exist yet.

- [X] T001 Generate the Flutter project at the repository root with `flutter create --org <reverse-dns-prefix> --project-name <dart_package_name> --platforms=android,ios,macos,windows,linux .` — **blocked on the organisation prefix decision** (research R7)
- [X] T002 Declare dependencies in `pubspec.yaml`: `drift`, `sqlite3_flutter_libs`, `dio`, `html`, `ffi`, `path_provider`, `flutter_secure_storage`; dev dependencies `drift_dev`, `build_runner`, `ffigen`, `mocktail`, `integration_test`
- [X] T003 [P] Configure strict analysis in `analysis_options.yaml`, including `implicit-casts: false` and the lint set the project will hold to
- [X] T004 [P] Create the directory skeleton of `lib/domain`, `lib/data`, `lib/engine`, `lib/app`, `native/quickjs`, `test/{contract,integration,unit,performance,fixtures}` per `plan.md`
- [X] T005 [P] Add the CI workflow in `.github/workflows/ci.yaml` running `flutter analyze` and `flutter test` on Linux, macOS and Windows runners
- [X] T006 [TEST] Write the architecture dependency test in `test/unit/architecture_test.dart` asserting that nothing outside `lib/engine/` names JavaScript, QuickJS or FFI, and that `lib/domain/` imports nothing from `lib/data/` or `lib/engine/` — it must fail meaningfully before the layers exist

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: The contract, the persistence and the network layer every story needs, plus the one experiment that can invalidate the whole plan.

**⚠️ CRITICAL**: No user story work can begin until this phase is complete. T007 gates everything: if it fails, the engine decision reopens.

- [ ] T007 Build the throwaway engine spike in `spike/quickjs_probe/` and record its measurements in `specs/001-extension-engine-contract/spike-results.md`, with these exit criteria, all numeric: builds and runs on Android, iOS, macOS, Windows and Linux; a `while(true)` loop is terminated by the interrupt handler within 110% of its 5-second deadline; an allocation past a 32 MB `JS_SetMemoryLimit` aborts that call and leaves a second concurrent runtime unaffected; during a 10-second hostile loop, zero frames exceed the device refresh budget (16.6 ms at 60 Hz, 8.3 ms at 120 Hz); the reference listing payload `test/fixtures/recorded/listing_reference.json` round-trips at p95 under 50 ms over 100 iterations. Delete the spike afterwards; keep the results file
  - **Status 2026-09-10: PARTIAL, not complete.** All five criteria PASS on macOS (deadline 4999 ms of 5500; ceiling contained, neighbour unaffected; worst isolate gap 20 ms; p95 0.57 ms of 50 ms). **macOS, iOS 26.5 simulator and Android arm64 all execute and pass** (C2 4999/5000/5002 ms of 5500; C3 contained on all three; C5 p95 0.57/1.54/4.94 ms of 50 ms). The other two Android ABIs compile but have no emulator image installed. **Linux and Windows remain blocked** on there being no git remote and therefore no CI. Linux and Windows are blocked on there being no git remote and therefore no CI. Results in `spike-results.md`. The spike is kept, not deleted, until the remaining legs run
- [X] T008 [P] Create the transient domain models in `lib/domain/model/title.dart`, `chapter.dart`, `page_reference.dart`, `paged_result.dart`
- [X] T009 [P] Create the sealed `SourceFailure` type in `lib/domain/model/source_failure.dart` with one case per FR-005, including the three Phase 4 cases
- [X] T010 Define the `SourceRepository` interface in `lib/domain/repository/source_repository.dart` from `contracts/source-repository.md`, with no reference to any engine, client or database type
- [X] T011 [TEST] [CONTRACT] Write the parameterised contract suite in `test/contract/source_repository_contract.dart` that any implementor must pass, covering all six operations, pagination, cancellation, empty results and every `SourceFailure` case
- [X] T011a [TEST] [CONTRACT] Extend the contract suite in `test/contract/source_repository_contract.dart` with the degenerate-data cases from the spec's Edge Cases: a chapter with zero pages, duplicated and non-sequential chapter numbers, absent chapter numbers, unparseable or timezone-shifted publication dates, a chapter list of several thousand entries, and an unexpectedly large payload — each asserting a defined outcome rather than a crash
- [X] T012 [P] [TEST] Build the fake in-memory source in `test/fixtures/fake_source.dart` and prove it passes the contract suite with no engine and no network (SC-008)
- [X] T013 [P] [TEST] Build the recorded-response fixture loader in `test/fixtures/recorded_responses.dart`, with a guard that fails any test attempting a real network call
- [X] T013a [P] Create the fixed reference listing payload at `test/fixtures/recorded/listing_reference.json` — 20 items, approximately 50 KB — which every latency budget in this feature is measured against
- [X] T014 [TEST] [MIGRATION] Write the Drift migration harness in `test/unit/migration_test.dart` with generated schema snapshots, asserting a forward upgrade over real prior-version data
- [X] T015 [MIGRATION] Implement the Drift database and schema version 1 in `lib/data/persistence/` covering `InstalledPackage`, `SourceDescriptor`, `RetiredSourceMapping`, `SourcePreference`, `RateLimitPolicy`, `CachedResponse` and `DeniedCapabilityEvent` per `data-model.md`
- [X] T016 [TEST] Write the rate limit lane tests in `test/unit/rate_limit_test.dart`: per-source and per-kind ceilings, metadata 2 in flight and 1/s, page image 6 in flight, `Retry-After` pausing only the offending source, and a declared limit above the ceiling being clamped and recorded (FR-013a to FR-013d)
- [X] T017 Implement the `dio` client and its lane scheduler in `lib/data/http/`, with the identifiable User-Agent and `Retry-After` compliance applied as interceptors
- [X] T018 [TEST] Write the cache tests in `test/unit/cache_test.dart`: the fixed expiry per kind — listings and searches 10 minutes, chapter lists 1 hour, details 24 hours, covers never — a source-declared expiry being honoured when shorter and rejected when longer, an explicit user refresh bypassing and replacing the cache, cache hits consuming no rate budget and no network, LRU eviction at the ceiling, and exclusion from the backup (FR-038, FR-038a, FR-039 to FR-042)
- [X] T019 Implement the response cache in `lib/data/cache/`, metadata in Drift and images on the filesystem, with staleness exposed to callers
- [X] T019a [TEST] Write cache administration tests in `test/unit/cache_admin_test.dart`: reported size per source and in total, clearing one source, clearing everything, and proving none of it touches the library, reading progress or downloads (FR-041)
- [X] T019b Implement the cache administration operations in `lib/data/cache/cache_admin.dart` — size reporting and clearing, per source and entire — as an API the later UI feature renders (FR-041)

**Checkpoint**: the contract exists, the fake passes it, persistence migrates, and the network layer obeys the constitution's citizenship rules.

---

## Phase 3: User Story 1 - Read from a working source on first launch (Priority: P1) 🎯 MVP

**Goal**: A fresh install browses, searches, opens a title and retrieves chapter pages from the embedded source, with no configuration. (The embedded source was MangaDex; it was removed on 2026-09-11 and this goal is unmet until T024b lands.)

**Independent Test**: fresh install, no extensions, no repositories; complete browse → search → details → chapters → pages using only recorded responses.

### Tests for User Story 1

- [X] T020 [P] [US1] [TEST] [CONTRACT] Instantiate the contract suite against `MangaDexSource` with recorded fixtures in `test/contract/mangadex_contract_test.dart`
- [X] T021 [P] [US1] [TEST] Write the integration test in `integration_test/first_launch_test.dart` covering cold start with empty storage through to page references, asserting no settings screen is required (SC-001)
- [X] T022 [P] [US1] [TEST] Write pagination and empty-result tests in `test/unit/mangadex_paging_test.dart`, including a listing whose third page fails while earlier pages stay available
- [X] T023 [P] [US1] [TEST] [EMPTY] Write tests in `test/unit/source_message_test.dart` asserting every `SourceFailure` case maps to a message with a concrete recovery action and no status code, exception name or stack trace (SC-004)

### Implementation for User Story 1

- [X] T024 [US1] Implement `MangaDexSource` in `lib/data/source/builtin/mangadex/`, honouring the provider's published rate limits (FR-028 to FR-030)
- [X] T024a [US1] [TEST] ~~Capture ComicK responses into `test/fixtures/recorded/comick_*`~~ **Superseded 2026-09-11**: ComicK challenges every endpoint but search, so there was nothing worth capturing. WeebCentral's captures replaced them under T050a. and write the parsing tests. **Blocked on capture**: the service is unreachable from the environment this was built in, and ComicK publishes no API documentation, so these have to be captures rather than reconstructions: there is nothing to read instead
- [X] T024b [US1] ~~Implement `ComickSource`.~~ **Superseded on 2026-09-11 (constitution 1.4.0).** ComicK answers `/v1.0/search` and returns a Cloudflare interstitial for every `/comic/` and `/chapter/` endpoint — verified after a cooldown and with browser headers, so a standing challenge rather than rate limiting. It can list titles and cannot open one, and resolving the challenge needs the deferred Phase 4 that choosing ComicK was meant to avoid. **WeebCentral was verified end to end instead and became the default source, as an extension package rather than Dart** — see T050b, which this work completed
- [X] T024c [US1] ~~Make ComicK the registry's built-in source and demote `MangaDexSource` to a contract test subject.~~ **Superseded on 2026-09-11 (constitution 1.3.0).** `MangaDexSource`, its fixtures and its tests were removed outright rather than demoted: the host never resolved, so its fixtures were authored from documentation and its contract tests passed against a description of the API rather than the API — a second implementor that proves nothing is not worth keeping. `SourceRegistry` now tolerates having no embedded source. **Settled decision 5 is unmet in code until T024b lands**, which makes T024b the highest-value task in the project. SC-002's second implementor is now `FakeSource` against the reference extension
- [X] T025 [US1] Implement the source registry in `lib/data/source/registry/source_registry.dart`, registering the built-in source as active from first launch with no network needed to become available
- [X] T026 [US1] [EMPTY] Implement the message catalogue in `lib/domain/messages/source_messages.dart`, one entry per row of the spec's empty-state table, as data rather than widgets
- [X] T027 [US1] Wire the composition root in `lib/app/di.dart` so the app resolves `SourceRepository` without naming any implementation
- [X] T028 [US1] [PERF] Add the source-layer overhead benchmark in `test/performance/source_overhead_test.dart` measuring against the 10%-of-1500 ms budget over recorded responses (SC-005)

**Checkpoint**: the app is useful to a reader with zero configuration. This is the MVP and it contains no JavaScript.

---

## Phase 4: User Story 3 - A broken or hostile extension cannot damage the app (Priority: P3)

**Goal**: The runtime exists and is contained before any third-party code is ever loaded.

**Reordered ahead of User Story 2 on purpose**: loading third-party packages before containment exists is exactly the risk Principle I forbids, and it is no safer in development than in production.

**Independent Test**: the hostile-extension suite runs with no network; the app process survives every attack, user data is unchanged, and other sources keep answering at their normal success rate.

### Tests for User Story 3

- [X] T029 [P] [US3] [TEST] Write the hostile extension fixtures in `test/fixtures/extensions/hostile/`, one file per attack: infinite loop, allocation bomb, malformed return, file system probe, credential probe, cross-extension preference probe
- [X] T030 [US3] [TEST] Write the containment suite in `test/unit/sandbox_containment_test.dart` asserting zero crashes, zero data loss and zero degradation of other sources across every fixture (SC-003)
- [X] T031 [P] [US3] [TEST] Write boundary validation tests in `test/unit/boundary_validation_test.dart` proving malformed extension output becomes `SourceFailure.unusableResponse` and is never persisted or displayed (FR-023)

### Implementation for User Story 3

- [X] T032 [US3] Vendor quickjs-ng into `native/quickjs/` with per-platform build files: CMake for Android, Linux and Windows, Xcode toolchain for iOS and macOS
- [X] T033 [US3] Generate and hand-finish the FFI bindings in `lib/engine/ffi/`, covering `JS_SetInterruptHandler`, `JS_SetMemoryLimit` and `JS_SetMaxStackSize`
- [X] T034 [US3] Implement the per-extension runtime in `lib/engine/runtime/extension_runtime.dart`: one QuickJS runtime per extension, on its own isolate, with a wall-clock deadline and a 32 MB memory ceiling, aborting the offending call only (FR-021, FR-022)
- [X] T035 [US3] Implement value marshalling in `lib/engine/runtime/marshal.dart`, copying every value across the boundary and never sharing a reference
- [X] T036 [US3] Implement boundary validation in `lib/data/source/extension/response_validator.dart` (FR-023)
- [X] T037 [US3] Implement the denied-capability log in `lib/engine/runtime/capability_log.dart`, persisting `DeniedCapabilityEvent` and exposing it for user inspection (FR-024)
- [X] T038 [US3] [PERF] Add the engine overhead benchmark in `test/performance/engine_overhead_test.dart`: p95 under 50 ms for a typical listing, under 150 ms for a 1000-entry chapter list, cold init under 200 ms off the first frame

**Checkpoint**: the sandbox holds. Only now is it defensible to load code we did not write.

---

## Phase 5: User Story 2 - A third-party source behaves exactly like the built-in one (Priority: P2)

**Goal**: A packaged extension is indistinguishable from the built-in source to everything above the contract.

**Independent Test**: load the reference extension and run the identical contract suite the in-memory `FakeSource` passes, unmodified, with recorded responses.

### Tests for User Story 2

- [X] T039 [P] [US2] [TEST] Write manifest validation tests in `test/unit/manifest_test.dart` against `contracts/extension-manifest.schema.json`, covering valid manifests, missing required fields and malformed versions (FR-008)
- [X] T040 [P] [US2] [TEST] Build the synthetic reference extension in `test/fixtures/extensions/reference/` with a manifest declaring two sources in different languages
- [X] T041 [US2] [TEST] [CONTRACT] Run the contract suite against the reference extension in `test/contract/reference_extension_contract_test.dart`, asserting it passes unmodified (SC-002)
- [X] T042 [P] [US2] [TEST] Write host API surface tests in `test/unit/host_api_test.dart` proving each documented capability works and every undocumented one is denied and logged (FR-017, FR-020)
- [X] T043 [P] [US2] [TEST] Write lifecycle tests in `test/unit/package_lifecycle_test.dart`: load, unload cancelling in-flight work, reload preserving preferences, and per-source enable and disable within one package (FR-010, FR-012a)

### Implementation for User Story 2

- [X] T044 [US2] Implement manifest parsing and schema validation in `lib/engine/package/manifest.dart`, refusing a package before any of its code runs
- [X] T045 [US2] Implement package loading and unloading in `lib/engine/package/package_loader.dart`, with lazy instantiation so disabled sources consume no memory or execution time, and discard of every cached response belonging to the removed package's sources (FR-012c, FR-043)
- [X] T046 [US2] Implement the host API surface in `lib/engine/hostapi/`: `host.http` with lane selection, `host.parse` for HTML and JSON, `host.prefs` scoped per extension, `host.meta` — exactly the surface in `contracts/host-api.md` and nothing beyond it
- [X] T047 [US2] Implement the scoped preference store in `lib/data/persistence/source_preference_dao.dart`, unreachable and non-enumerable across extensions (FR-015)
- [X] T047a [US2] Implement declared-settings exposure in `lib/data/source/registry/source_settings.dart`, returning each source's preference declarations as data — type, label, default, options — for the later UI feature to render without knowing the extension's internals (FR-016)
- [X] T048 [US2] Implement `ExtensionSourceRepository` in `lib/data/source/extension/extension_source_repository.dart`, satisfying the same contract as the built-in source
- [X] T049 [US2] Extend the source registry in `lib/data/source/registry/source_registry.dart` for multi-source packages, per-source enable and disable, and declared search filters (FR-012, FR-012a, FR-003)
- [X] T049a [US2] [TEST] Write removal-impact tests in `test/unit/package_removal_test.dart` asserting that removing a package reports exactly which of its sources are in use or referenced by saved data before the removal proceeds, and that cached responses are discarded afterwards (FR-012b, FR-043)
- [X] T049b [US2] Implement the removal impact report in `lib/data/source/registry/removal_impact.dart`, returning the affected sources for the later UI feature to present (FR-012b)
- [X] T050 [US2] [EMPTY] Implement the adult-content default in `lib/data/source/registry/content_visibility.dart`: adult sources hidden behind one setting, never asked during onboarding, no repeated warnings once on (FR-009a to FR-009c, SC-014)

- [X] T050a [US2] [TEST] Capture WeebCentral HTML fixtures into `test/fixtures/recorded/weebcentral_*.html` — a popular listing, a search result page, a title page and a chapter page — and write its parsing tests in `test/unit/weebcentral_parsing_test.dart` against them. **Blocked on capture**: the host is unreachable from the environment feature 001 was built in, and a scraper written from remembered markup is worse than no scraper
- [X] T050b [US2] Implement the WeebCentral source as a real extension package in `assets/extensions/weebcentral/` — **shipped inside the app as the default source rather than kept as a fixture**, which is how settled decision 5 is now met and how the engine, sandbox, host API and package loader gained their first production consumer. It is loaded, sandboxed and rate limited exactly like one a reader installs. Originally scoped to `test/fixtures/extensions/weebcentral/`, the first non-synthetic consumer of the host API. It exists to exercise what MangaDex cannot: `host.parse.html`, per-source request headers (FR-006), and — if the site challenges — the typed `humanVerificationRequired` failure while its resolution flow is still deferred. It **MUST NOT** replace the synthetic reference extension in the contract suite (FR-029); a real site in a contract test is a network test in disguise

**Checkpoint**: an extension we did not write serves content, and nothing above the contract can tell. The host API's HTML path has a real consumer, which is the only way to find out whether that path was designed correctly.

---

## Phase 6: User Story 4 - Version incompatibility is refused in plain language (Priority: P4)

**Goal**: Incompatible or conflicting packages fail at load time, clearly, instead of half-working.

**Independent Test**: manifests declaring versions above, below and equal to the host's supported range, malformed manifests, and two packages claiming the same source identifier — all loaded offline.

### Tests for User Story 4

- [X] T051 [P] [US4] [TEST] Write version negotiation tests in `test/unit/version_negotiation_test.dart` covering refusal above the supported MAJOR, acceptance below it, and no partial registration on refusal (FR-026)
- [X] T052 [P] [US4] [TEST] Write identifier conflict tests in `test/unit/source_identity_test.dart` for duplicate identifiers across packages (FR-011)
- [X] T053 [US4] [TEST] [MIGRATION] Write retirement mapping tests in `test/unit/retired_source_test.dart`: applied exactly once, chains resolved transitively, cycles refused, a replacement that does not exist refused, and unmapped references preserved read-only rather than deleted (FR-011a to FR-011c, SC-010)

### Implementation for User Story 4

- [X] T054 [US4] Implement host API version negotiation and refusal in `lib/engine/package/version_gate.dart`, with plain-language refusal messages carrying no version arithmetic (FR-025 to FR-027)
- [X] T055 [US4] Implement identifier immutability and conflict refusal in `lib/data/source/registry/source_identity.dart` (FR-011, FR-011a)
- [X] T056 [US4] [MIGRATION] Implement retirement mapping application in `lib/data/source/registry/retired_source_mapper.dart`, recording each application so it is neither repeated nor silent (FR-011b, FR-011c)

- [X] T056a [US4] [TEST] [CONTRACT] Add the host API version matrix to CI in `.github/workflows/ci.yaml` and `test/contract/version_matrix_test.dart`, running the contract suite against every supported host API version so a breaking change is caught before release rather than at use time (FR-027, SC-007)

**Checkpoint**: every user story except the deferred one is independently functional.

---

## Phase 7: User Story 5 - Reaching a source that needs a person (Priority: P5) — **DEFERRED**

**Deferred by decision recorded in `plan.md` Complexity Tracking**: this is the only phase requiring screens, and the design system does not exist yet. Building it now would put magic values into the UI and require rewriting it later. Until it lands, a source needing either path reports the typed failure `FR-005` already defines, and the empty-state table already tells the user what happened.

**Do not start these tasks before the design system feature is delivered.**

- [ ] T057 [US5] [TEST] Write session isolation tests in `test/unit/session_isolation_test.dart` proving extension code observes zero credentials, cookies or session tokens by inspecting everything reachable inside the sandbox (SC-009)
- [ ] T058 [US5] [TEST] Write authentication flow tests in `test/unit/authentication_test.dart` covering absent, expired and rejected sign-ins as distinct failures, and sign-out taking effect without a restart (FR-019b, FR-019c)
- [ ] T059 [US5] Implement the host-held session store in `lib/engine/hostapi/session_store.dart`, backed by the platform secure store, attached by the host and unreadable from the sandbox (FR-018a, FR-019a)
- [ ] T060 [US5] Implement declarative authentication execution in `lib/engine/hostapi/authenticator.dart` from the manifest's descriptor (FR-019)
- [ ] T061 [US5] [DESIGN] [A11Y] Implement the embedded verification browser screen in `lib/app/session/verification_browser_screen.dart` using design system tokens, completable with keyboard and gamepad, with visible focus and AA contrast (FR-018)
- [ ] T062 [US5] [DESIGN] [A11Y] [EMPTY] Implement the sign-in screen and its empty, loading, error and expired states in `lib/app/session/sign_in_screen.dart` using design system tokens
- [ ] T063 [US5] Implement graceful degradation in `lib/engine/hostapi/challenge_fallback.dart` where no embedded browser exists, falling back to the unreachable-source path without hanging or retrying (FR-018b)

---

## Phase 8: Polish & Cross-Cutting Concerns

- [X] T064 [TEST] Write backup round-trip tests in `test/unit/backup_test.dart`: package references, enabled sources and preferences included; sessions, credentials and cache excluded; restore completing when a package is unobtainable (FR-034 to FR-037, SC-011)
- [X] T065 Implement this layer's backup contribution in `lib/data/persistence/backup_contribution.dart`, versioned and documented, readable forward by later app versions
- [X] T066 [TEST] Write the offline resilience test in `integration_test/offline_test.dart` asserting cached content is shown with its staleness and never a blank screen (SC-012)
- [X] T067 [P] [TEST] Write the concurrency stress test in `test/performance/concurrency_test.dart` asserting zero rate limit violations under load, including while preloading (SC-013)
- [X] T068 [P] Write the extension author documentation in `docs/writing-a-source.md` from `contracts/host-api.md` and `quickstart.md`, sufficient to build a source without reading app code (SC-006)
- [ ] T069 [PERF] Validate cold start and frame budgets on a real low-end Android device and update the constitution's `TODO(PERF_BUDGETS)` with measured numbers via a MINOR bump
- [X] T070 Run the `quickstart.md` walkthrough end to end on a clean checkout and correct whatever it gets wrong

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: no dependencies, but T001 is blocked on the organisation prefix decision
- **Foundational (Phase 2)**: depends on Setup. T007 gates the entire plan — if the spike fails, stop and reopen the engine decision
- **User Story 1 (Phase 3)**: depends on Foundational only. Needs no engine
- **User Story 3 (Phase 4)**: depends on Foundational. Deliberately precedes User Story 2
- **User Story 2 (Phase 5)**: depends on Phase 4's runtime, host API and containment
- **User Story 4 (Phase 6)**: depends on Phase 5's manifest and loader
- **User Story 5 (Phase 7)**: deferred until the design system feature exists
- **Polish (Phase 8)**: depends on the stories it covers

### Honest note on independence

The template's default assumption is that stories are independent after
Foundational. Here they are not, and pretending otherwise would produce a false
plan. Only User Story 1 is genuinely independent — it needs no engine at all.
User Stories 2, 3 and 4 form a chain, because packaging is meaningless without a
runtime and a runtime must be contained before it loads code we did not write.

### Within each user story

- Test tasks MUST be written first and MUST fail before their implementation
- Models before services, services before integration
- No test may reach the network or a real source

### Parallel Opportunities

- Setup: T003, T004, T005 in parallel
- Foundational: T008 and T009 in parallel; T012, T013 and T013a in parallel once T011 exists; T011a extends T011; T019a after T019
- User Story 1: T020 to T023 in parallel
- User Story 3: T029 and T031 in parallel
- User Story 2: T039, T040, T042, T043 in parallel; T049a after T049
- User Story 4: T051 and T052 in parallel
- Polish: T067 and T068 in parallel

---

## Parallel Example: User Story 1

```bash
# Write all four failing test tasks together:
Task: "Contract suite against MangaDexSource in test/contract/mangadex_contract_test.dart"
Task: "First-launch integration test in integration_test/first_launch_test.dart"
Task: "Pagination and empty-result tests in test/unit/mangadex_paging_test.dart"
Task: "Failure message tests in test/unit/source_message_test.dart"
```

---

## Implementation Strategy

### MVP First (User Story 1 only)

1. Phase 1 Setup — needs the organisation prefix decision
2. Phase 2 Foundational — **T007 first**; if the spike fails, everything below is void
3. Phase 3 User Story 1
4. **STOP and VALIDATE**: a reader can browse, search and open chapters from MangaDex with zero configuration, and no JavaScript exists in the codebase yet

The MVP is deliberately engine-free. It gives the UI real data to iterate against
while the riskiest work is still ahead, which is the whole reason the phases are
ordered this way.

### Incremental Delivery

1. Setup + Foundational → contract, persistence and network ready
2. User Story 1 → usable reader against a real source (MVP)
3. User Story 3 → a contained runtime, proven against the hostile suite
4. User Story 2 → third-party sources indistinguishable from the built-in one
5. User Story 4 → version and identity discipline
6. Polish → backup, offline, docs, measured budgets
7. User Story 5 → after the design system lands

---

## Notes

- Task IDs added after the first `/speckit-analyze` pass carry a letter suffix
  (T019a, T019b, T049a, T049b, T056a) so that existing references stay valid.
  They are ordinary tasks, executed in the position their number implies
- `[P]` tasks touch different files and depend on nothing incomplete
- Every test task must fail for the right reason before its implementation starts
- No task is done while a test it introduced is skipped or marked pending
- T069 is the task that converts the constitution's reasoned budgets into
  measured ones; until it runs, every performance number in this feature is a
  target, not a fact
