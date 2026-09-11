---

description: "Task list for feature 002 — design system and application shell"
---

# Tasks: Design System and Application Shell

**Input**: Design documents from `/specs/002-design-system-shell/`
**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/, quickstart.md

**Tests**: NOT optional in this project. Principle VIII of
`.specify/memory/constitution.md` is NON-NEGOTIABLE, and for a user-interface
feature its concrete demand is that every screen carries widget tests of its
empty, loading and error states. Test tasks MUST precede the implementation
tasks they cover, and MUST NOT depend on the network or on real sources.

**Task categories required by the constitution** — include them where they apply:

- `[TEST]` failing test, written before the implementation (Principle VIII)
- `[CONTRACT]` contract test for the extension API (Principles I, IX)
- `[MIGRATION]` versioned and tested schema migration (Principle IX)
- `[DESIGN]` tokens of the design system, never magic values (Principle V)
- `[A11Y]` keyboard and gamepad navigation, visible focus, contrast, semantics (Principle VI)
- `[EMPTY]` empty state, error state and fallback of the screen (Principle III)
- `[PERF]` measurement against the budget declared in the spec (Principle IV)

**Organization**: Tasks are grouped by user story to enable independent implementation and testing of each story.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (e.g. US1, US2, US3)
- Include exact file paths in descriptions

## Path Conventions

Per `plan.md`: `lib/design/` is the system and depends on nothing else in the
project; `lib/ui/` holds screens; `lib/app/` is the composition root that
already exists. Tests live in `test/unit`, `test/widget`, `test/golden`,
`test/performance` and `integration_test/`.

---

## Phase 1: Setup

**Purpose**: Bring in the two dependencies and put up the fences before any code leans on them.

- [X] T001 Add `go_router` ^17.5.0 and `flutter_riverpod` ^3.3.2 to `pubspec.yaml` — the newest this SDK accepts, since the current releases of both require Dart 3.12 and this project is on 3.11.5 (research R8)
- [X] T002 [P] Create the directory skeleton of `lib/design/{tokens,theme,ambient,motion}`, `lib/ui/{shell,browse,detail,settings,states,image}`, and `test/{widget,golden}` per `plan.md`
- [X] T003 [TEST] Extend `test/unit/architecture_test.dart` with the new fences: `lib/domain` and `lib/data` MUST NOT import `flutter_riverpod`, `go_router`, or any Flutter widget library; `lib/design` MUST NOT import anything from `lib/domain`, `lib/data`, `lib/engine` or `lib/ui`. Verify each fence against a deliberate violation before trusting it, as the existing rules were
- [X] T004 [P] Add the golden-test font loader in `test/golden/load_fonts.dart` so goldens rasterise real type rather than the fallback, and document in `quickstart.md` that goldens are generated on Linux only (research R10)

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: The token system, the rule that protects it, the ambient engine, and the two pieces every screen needs before it can render anything — state renderers and an image provider that stays inside the rate limiter.

**⚠️ CRITICAL**: No screen work can begin until this phase is complete.

- [X] T005 [TEST] Write WCAG contrast tests in `test/unit/contrast_test.dart` against the specification's published worked examples, before implementing the formula (research R4)
- [X] T006 Implement relative luminance and contrast ratio in `lib/design/contrast.dart`, the single implementation every other check uses
- [X] T007 [P] [DESIGN] Define `ColourTokens` in `lib/design/tokens/colour_tokens.dart` as a `ThemeExtension` with the roles from `data-model.md`, including `lerp`
- [X] T008 [P] [DESIGN] Define `TypeTokens` in `lib/design/tokens/type_tokens.dart`, with sizes expressed relative to the platform text scale so FR-009 is a property of the token rather than of each screen
- [X] T009 [P] [DESIGN] Define `SpacingTokens`, `RadiusTokens` and `ElevationTokens` in `lib/design/tokens/`, named by intent rather than by number
- [X] T010 [P] [DESIGN] Define `MotionTokens` in `lib/design/tokens/motion_tokens.dart`: durations, curves, and the amplitude multiplier that reduced motion and the neutral treatment both drive to zero
- [X] T011 [P] [DESIGN] Define `DensityTokens` in `lib/design/tokens/density_tokens.dart`, one instance per profile including the `distant` profile that is defined but not built (FR-007a)
- [X] T012 [DESIGN] Implement `Treatments` in `lib/design/theme/treatments.dart`: the seven switches from `data-model.md`, each independently addressable, each with a neutral value
- [X] T013 [DESIGN] Assemble the light and dark themes in `lib/design/theme/app_theme.dart`, and the `context.tokens` accessor that resolves the whole set already interpolated
- [X] T014 [TEST] Write the token enforcement test in `test/unit/token_enforcement_test.dart`: scan every file under `lib/ui/`, strip comments and strings, and fail on a literal colour, duration, curve or raw pixel measurement. Verify it catches a deliberate violation, and that it does **not** fire on prose — the lesson feature 001 learned when its architecture check caught its own documentation (FR-002, SC-002)
- [X] T015 [TEST] Write the contrast verification test in `test/unit/token_contrast_test.dart` asserting every `on*`-to-surface pairing meets AA in both themes (FR-004)
- [X] T016 [TEST] Write ambient derivation tests in `test/unit/ambient_test.dart` over the cover corpus from `contracts/ambient-theming.md` — near-white, near-black, one saturated hue, one muddy average — asserting that a candidate failing contrast is discarded whole and the neutral palette used, never softened (FR-003c)
- [X] T017 Implement tint derivation in `lib/design/ambient/tint_derivation.dart` using `ColorScheme.fromImageProvider` over the already-decoded display image, never a second fetch and never full resolution (research R3)
- [X] T018 Implement the contrast gate and neutral fallback in `lib/design/ambient/ambient_palette.dart`, recording rejected candidates rather than discarding them silently so the corpus test can report which covers fail and why
- [X] T019 [TEST] Write the neutral-configuration test in `test/unit/treatments_test.dart` asserting the token set resolves coherently with every treatment neutral — the first half of what makes the direction reversible (FR-003b)
- [X] T020 [TEST] [EMPTY] Write state renderer tests in `test/widget/state_renderers_test.dart` covering every situation in feature 001's message catalogue, including that no rendered message carries a status code, exception name or stack trace (FR-022, FR-025)
- [X] T021 [EMPTY] Implement the state renderers in `lib/ui/states/`: loading as a placeholder in the shape and size of what is coming, empty and failed drawn from the catalogue with their actions, and a staleness note that states age without hiding content (FR-013, FR-023, FR-024)
- [X] T022 [TEST] Write image provider tests in `test/unit/cover_image_test.dart` asserting that a cover fetch goes through the host client on the page-image lane, carries the source's request headers, and decodes at presentation size — and that no code path reaches `Image.network`
- [X] T023 Implement `CoverImage` and its `ImageProvider` in `lib/ui/image/`, fetching through feature 001's `HostHttpClient` and decoding via `ResizeImage`. This is research R7: a stock image widget would route every cover around the rate limiter the constitution requires
- [X] T024 Wire routing in `lib/ui/shell/routes.dart` with `go_router`, passing only identifiers through routes and never objects, so a future migration touches one file
- [X] T025 Extend `lib/app/di.dart` to provide the design system and the router alongside the existing components, keeping the composition root the only file that names concrete classes

**Checkpoint**: the system exists, its rules are enforced, and a screen has everything it needs to render.

---

## Phase 3: User Story 1 - Browsing feels alive and reads at a glance (Priority: P1) 🎯 MVP

**Goal**: A person opens the app, scans a shelf, opens a title, and reads its chapter list — legibly, with nothing shifting under them.

**Independent Test**: with recorded fixtures, complete browse → scan → open a title → chapter list on one platform, and judge it against the legibility and stability requirements.

### Tests for User Story 1

- [X] T026 [P] [US1] [TEST] Write browse surface widget tests in `test/widget/browse_test.dart` covering all four states and asserting a cover tile keeps its exact size whether or not its image arrives (FR-022, edge case: cover fails to load)
- [X] T027 [P] [US1] [TEST] Write cover tile tests in `test/widget/cover_tile_test.dart` for the awkward shapes: a wildly different aspect ratio, a one-word name, a three-hundred-character name, and no cover at all
- [X] T028 [P] [US1] [TEST] Write detail view tests in `test/widget/detail_test.dart` asserting description, status, authors, tags and chapter count are present without scrolling at phone size, and that an empty description does not collapse the layout
- [X] T029 [P] [US1] [TEST] Write chapter list tests in `test/widget/chapter_list_test.dart` with three thousand entries, asserting the list builds lazily rather than materialising every row

- [X] T029a [P] [US1] [TEST] [EMPTY] Write search surface tests in `test/widget/search_test.dart`: results render in the same tile vocabulary as the shelves, a query matching nothing shows the catalogue's "nothing matched" message and not a failure, and only the active source's declared filters are offered (FR-006b, FR-006c, FR-006d)
- [X] T029b [P] [US1] [TEST] Write search cancellation tests in `test/widget/search_cancel_test.dart` asserting that changing source or clearing the query cancels the in-flight search through feature 001's cancellation rather than racing it (FR-006e)

### Implementation for User Story 1

- [X] T030 [US1] Implement the cover tile in `lib/ui/browse/cover_tile.dart`, reserving its final size before the image arrives so nothing shifts when it does
- [X] T031 [US1] Implement the shelf in `lib/ui/browse/shelf.dart` as a horizontally scrolling row with a heading, the unit the browse surface is composed from (FR-006)
- [X] T032 [US1] Implement the hero in `lib/ui/browse/hero.dart` for the featured title, and make it the ambient source when nothing is focused (FR-005)
- [X] T033 [US1] Assemble the browse surface in `lib/ui/browse/browse_screen.dart` from hero and shelves, with the state renderers wired to feature 001's repository through Riverpod providers in `lib/ui/browse/providers.dart`
- [X] T034 [US1] Implement the title detail view in `lib/ui/detail/detail_screen.dart` with its providers in `lib/ui/detail/providers.dart`, ambient-tinted from its own cover
- [X] T035 [US1] Implement the chapter list in `lib/ui/detail/chapter_list.dart`, fed by the same `lib/ui/detail/providers.dart`, lazily built, handling absent chapter numbers and unreadable dates as feature 001's contract already permits
- [X] T035a [US1] Implement the search surface in `lib/ui/search/search_screen.dart` with its source picker, reachable from browse without leaving it, reusing the cover tile rather than inventing a second result layout (FR-006a, FR-006b)
- [X] T035b [US1] Render the active source's declared filters in `lib/ui/search/filters.dart` from what feature 001 exposes, offering only those the source declares (FR-006c)
- [X] T036 [US1] [PERF] Add the browse-to-detail latency check in `test/performance/navigation_latency_test.dart` against the 300 ms budget, measured with data already in hand

**Checkpoint**: the app can be opened, browsed and read from. This is the MVP, and it is still motionless.

---

## Phase 4: User Story 2 - Motion that means something, and costs nothing (Priority: P2)

**Goal**: Every animation is doing a job, and a person who turns motion off gets a still app rather than a broken one.

**Independent Test**: enumerate every animation and trace each to a role; then run every flow with reduced motion on and confirm all remain completable.

### Tests for User Story 2

- [X] T037 [P] [US2] [TEST] Write the motion inventory test in `test/unit/motion_inventory_test.dart`: scan `lib/ui/` for animation construction and fail on any not made through the role-carrying factory. This is what turns SC-005 from a document that goes stale into a fact about the code
- [X] T038 [P] [US2] [TEST] Write reduced-motion tests in `test/widget/reduced_motion_test.dart` asserting that with `disableAnimations` on, every flow still completes and no element becomes invisible or unreachable (FR-015)
- [X] T039 [P] [US2] [TEST] Write motion budget tests in `test/unit/motion_budget_test.dart` asserting no micro-interaction token exceeds 300 ms and no transition token exceeds 500 ms
- [X] T040 [P] [US2] [TEST] Write interruption tests in `test/widget/motion_interrupt_test.dart` asserting that navigating away mid-animation takes effect immediately rather than after it completes (FR-016)

### Implementation for User Story 2

- [X] T041 [US2] Implement the motion factory in `lib/design/motion/motion.dart`, requiring a `MotionRole` and reading duration and curve from tokens — the single construction path the inventory test depends on
- [X] T042 [US2] Implement reduced-motion collapse inside that factory, reading `MediaQuery.disableAnimationsOf` and collapsing duration to zero while keeping the state change, so the end state is always reached (research R6)
- [X] T043 [US2] Implement the shared-element transition from cover to detail in `lib/ui/browse/cover_tile.dart` and `lib/ui/detail/detail_screen.dart` using `Hero`, role `origin` (FR-011)
- [X] T044 [US2] Implement content-arrival motion in `lib/ui/states/`, role `progress`, so a shelf announces that it is filling rather than replacing a blank area in one frame (FR-012)
- [X] T045 [US2] [A11Y] Implement hover, pointer and focus affordances in `lib/ui/browse/cover_tile.dart`, role `continuity`, giving focus the same response as hover so hover is never the only signal that something is interactive (FR-014)
- [X] T046 [US2] Make the ambient palette travel with focus rather than snap, using the interpolation `ThemeExtension` already provides (research R1)

**Checkpoint**: the app moves, every movement has a reason, and turning motion off leaves it usable.

---

## Phase 5: User Story 3 - Two distances built, a third made cheap (Priority: P3)

**Goal**: The app is right on a phone and on a desktop, and the focus model a gamepad will need exists and is exercised by the keyboard.

**Independent Test**: complete every flow with touch alone, then with a keyboard alone; and confirm no screen reads a pointer position to decide focus.

### Tests for User Story 3

- [X] T047 [P] [US3] [TEST] [A11Y] Write keyboard completability tests in `test/widget/keyboard_flows_test.dart` walking browse → search → detail → chapter list with keyboard input only (FR-017, SC-001)
- [X] T048 [P] [US3] [TEST] Write the pointer-independence check in `test/unit/focus_independence_test.dart`, failing on any screen that reads a pointer position to decide focus — the automated half of SC-001 and what keeps the third profile an addition rather than a rewrite
- [X] T049 [P] [US3] [TEST] [A11Y] Write focus visibility tests in `test/widget/focus_visibility_test.dart` asserting the focused element differs by more than colour and meets the 3:1 indicator ratio (FR-018)
- [X] T050 [P] [US3] [TEST] Write density adaptation tests in `test/widget/density_test.dart` at phone width, desktop width, a window narrower than a phone, and at the platform's largest text scale (FR-008, FR-009)

### Implementation for User Story 3

- [X] T050a [P] [US3] [TEST] [A11Y] Write the touch target test in `test/widget/touch_targets_test.dart`, walking every interactive widget at the touch profile and failing any smaller than 44 logical pixels (FR-021)
- [X] T051 [US3] Implement `DensityProfile` resolution in `lib/ui/shell/density.dart` from window size and primary pointer, never from the operating system alone — a tablet with a keyboard is a pointer profile
- [X] T052 [US3] [A11Y] Implement directional focus traversal in `lib/ui/shell/focus.dart` with `Shortcuts` and `Actions` over `DirectionalFocusIntent`, so arrow keys today and a directional pad later produce the same intent (FR-019, research R12)
- [X] T053 [US3] [A11Y] Implement the focus indicator in `lib/design/tokens/` and apply it across interactive widgets, differing in shape as well as colour
- [X] T054 [US3] [A11Y] Add screen-reader semantics across `lib/ui/` to every image and control, and fail `test/widget/semantics_test.dart` on an icon-only control without a label (FR-020)
- [X] T055 [US3] Apply density tokens across `lib/ui/browse/`, `lib/ui/detail/` and `lib/ui/shell/` so one written screen is correct at both built distances (FR-007)

**Checkpoint**: two profiles work, the third is a token set and an input adapter away.

---

## Phase 6: User Story 4 - Nothing is ever an unexplained blank (Priority: P4)

**Goal**: Every situation feature 001 can produce is reachable in the running app and says something useful.

**Independent Test**: force each situation in the catalogue and confirm the screen shows its message and offers its action.

**Note on ordering**: the state *renderers* are built in Foundational, because a screen cannot render anything without them. What this phase adds is coverage — wiring every situation and proving none is missing.

### Tests for User Story 4

- [X] T056 [P] [US4] [TEST] [EMPTY] Write catalogue coverage tests in `test/widget/catalogue_coverage_test.dart` that enumerate every situation in feature 001's catalogue and assert each is reachable in the running app with its message and at least one action (SC-008)
- [X] T057 [P] [US4] [TEST] [EMPTY] Write staleness tests in `test/widget/staleness_test.dart` asserting cached content is shown with its age stated and never hidden behind a warning (FR-024)
- [X] T058 [P] [US4] [TEST] Write partial-failure tests in `test/widget/partial_failure_test.dart` asserting a failed later page does not discard the pages already on screen (FR-023)

### Implementation for User Story 4

- [X] T058a [P] [US4] [TEST] Write live-change tests in `test/widget/live_change_test.dart`: the system theme changing and reduced motion being switched on while an animation is mid-flight, both of which must settle rather than strand (spec Edge Cases)
- [X] T058b [P] [US4] [TEST] Write sparse-shelf tests in `test/widget/sparse_shelf_test.dart` for a shelf holding exactly one item and a shelf still loading when the user reaches it
- [X] T059 [US4] [EMPTY] Wire every catalogue situation into the browse, search, detail and chapter surfaces in `lib/ui/`, with no screen inventing wording of its own
- [X] T060 [US4] [EMPTY] Implement the all-sources-hidden state in `lib/ui/states/hidden_sources.dart`, naming the setting responsible, and the unavailable-source state in `lib/ui/states/unavailable_source.dart` for a package a restore could not obtain
- [X] T061 [US4] Implement in-place failure in `lib/ui/states/failure_region.dart` so an error replaces only the region that failed, never the screen

**Checkpoint**: every message feature 001 wrote is finally visible to a person.

---

## Phase 7: User Story 5 - The controls feature 001 owns finally have a home (Priority: P5)

**Goal**: Five capabilities that exist, work and are tested become reachable.

**Independent Test**: reach and operate all five from a fresh install, with touch alone and with a keyboard alone.

### Tests for User Story 5

- [X] T062 [P] [US5] [TEST] Write settings surface tests in `test/widget/settings_test.dart` covering all five controls, including that clearing the cache states plainly that saved content is unaffected (FR-029)
- [X] T063 [P] [US5] [TEST] [A11Y] Write settings accessibility tests in `test/widget/settings_a11y_test.dart` asserting each control is reachable and operable by keyboard alone (SC-010)

### Implementation for User Story 5

- [X] T064 [P] [US5] Implement the adult-content switch in `lib/ui/settings/content_settings.dart` over feature 001's `ContentVisibility`, asked once and never again (FR-026)
- [X] T064a [P] [US5] Implement the light/dark override control in `lib/ui/settings/appearance_settings.dart`, following the platform setting until the user chooses otherwise (FR-003, FR-003d). This is not one of feature 001's five: it is this feature's own setting, and it was found missing by the same analysis that found those five
- [X] T065 [P] [US5] Implement per-source enable and disable in `lib/ui/settings/sources_screen.dart` over the registry, including sources that arrived together in one package (FR-027)
- [X] T066 [P] [US5] Implement source-declared settings rendering in `lib/ui/settings/source_settings.dart` from the declarations feature 001 exposes, with the app knowing nothing of any extension's internals (FR-028)
- [X] T067 [P] [US5] Implement cache usage and clearing in `lib/ui/settings/cache_settings.dart` over `CacheAdmin`, per source and in total (FR-029)
- [X] T068 [P] [US5] Implement the denied-capability log view in `lib/ui/settings/capability_log.dart` showing which source, what was attempted and when (FR-030)

**Checkpoint**: feature 001's recorded debt is paid.

---

## Phase 8: Polish & Cross-Cutting Concerns

- [X] T069 [TEST] Add golden images for every screen in both themes at default and largest text scale in `test/golden/`, generated on Linux as the single source of truth (SC-011, research R10). **Done with two recorded limits** (see `test/golden/README.md`): generated on macOS because there is no CI, and text rendered in Ahem because `assets/fonts` is empty until the design system picks its faces — so they catch layout and palette regressions and say nothing about typography. **Partially blocked**: there is no remote and therefore no CI, so goldens can be generated and compared locally but the cross-platform guarantee is unverified until one exists. Local goldens are still worth having; the Linux truth is what waits
- [X] T070 [TEST] Add the reversibility goldens in `test/golden/neutral/`: every screen under the chosen direction and under the all-neutral configuration, both coherent. This is the other half of SC-003a, and the reason "we can change the direction later" is a test rather than a promise
- [ ] T071 [TEST] Extend the contrast corpus in `test/unit/ambient_test.dart` with real covers once a source is reachable, replacing the synthetic awkward cases rather than adding to them. **Blocked, not skipped**: no source answers from this network, so there are no real covers to add. The synthetic corpus stands in the meantime and is known to be kinder than real artwork — a cover is a designed image with text baked into it, and the awkward cases invented here are unlikely to be as awkward as the real ones
- [X] T072 [PERF] Add the frame budget harness in `integration_test/frame_budget_test.dart` using `watchPerformance` over scripted scroll and navigation, and run it on a physical low-end Android device (SC-004, research R11). **Harness done, verdict pending a device.** `watchPerformance` needs a VM service, so it only collects under `flutter drive --profile`; `test_driver/integration_test.dart` was added for that. Under plain `flutter test` the script runs unmeasured, which proves the path does not throw and nothing else
- [X] T073 [PERF] Add the cold-start measurement to `integration_test/frame_budget_test.dart` against the 1000 ms first-shelf budget (SC-007). **Measured, not asserted, in debug**: the emulator reported 4179 ms in a debug build against a 1000 ms budget, which is the build and not the app. The assertion is skipped under `kDebugMode` and the number printed, because a budget that fails for the wrong reason is a budget somebody relaxes for the wrong reason
- [X] T073a [TEST] Write the first-run journey test in `integration_test/first_run_journey_test.dart`: from a fresh install to a title's chapter list in under 60 seconds, without opening a settings screen and without the words "extension" or "repository" appearing on any screen traversed (SC-009)
- [X] T074 [P] Document the token system and how to add a screen in `docs/design-system.md`, from `contracts/design-tokens.md` and `quickstart.md`
- [X] T075 Run the `quickstart.md` walkthrough end to end on a clean checkout and correct whatever it gets wrong, as feature 001's equivalent task did
- [X] T076 Review the inventory `test/unit/motion_inventory_test.dart` produces and remove from `lib/ui/` any animation whose role is defensible only on paper — the judgement FR-010 asks a person to make, which no test can

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: no dependencies
- **Foundational (Phase 2)**: depends on Setup. Blocks every story — no screen can render without tokens, state renderers and an image provider
- **User Story 1 (Phase 3)**: depends on Foundational only
- **User Story 2 (Phase 4)**: depends on US1 existing to animate
- **User Story 3 (Phase 5)**: depends on US1; independent of US2
- **User Story 4 (Phase 6)**: depends on US1; its renderers are already in Foundational
- **User Story 5 (Phase 7)**: depends on Foundational only — genuinely independent of the other stories
- **Polish (Phase 8)**: depends on the stories it measures

### Honest note on independence

As in feature 001, the template's assumption that stories are independent
after Foundational does not hold here, and saying so is better than a tidy
diagram that misleads. US1 is the app; US2 animates it, US3 adapts it and US4
completes its states. Only US5 could genuinely be built in parallel by
someone else, because the settings surfaces touch nothing the other stories
touch.

### Within each user story

- Test tasks MUST be written first and MUST fail before their implementation
- Tokens before the widgets that read them
- No test may reach the network or a real source

### Parallel Opportunities

- Setup: T002 and T004 in parallel; User Story 1 tests T026–T029b in parallel; User Story 4 tests T056–T058b in parallel
- Foundational: T007 to T011 in parallel — the token families touch different files
- User Story 1: T026 to T029 in parallel
- User Story 2: T037 to T040 in parallel
- User Story 3: T047 to T050 in parallel
- User Story 5: T062 and T063 in parallel, then T064 to T068 in parallel
- Polish: T074 alongside anything

---

## Parallel Example: Foundational token families

```bash
Task: "Define ColourTokens in lib/design/tokens/colour_tokens.dart"
Task: "Define TypeTokens in lib/design/tokens/type_tokens.dart"
Task: "Define SpacingTokens, RadiusTokens and ElevationTokens in lib/design/tokens/"
Task: "Define MotionTokens in lib/design/tokens/motion_tokens.dart"
Task: "Define DensityTokens in lib/design/tokens/density_tokens.dart"
```

---

## Implementation Strategy

### MVP First (User Story 1 only)

1. Phase 1 Setup
2. Phase 2 Foundational — the largest phase, and unavoidably so: this feature's
   whole premise is a system every screen consumes, and a system half-built is
   a system every screen works around
3. Phase 3 User Story 1
4. **STOP and LOOK**: the app can be opened, browsed and read from. Judge it
   with your eyes, not against the tests. This is the point of the whole
   feature and the moment the iteration the owner asked for actually starts

The MVP is deliberately motionless. Motion arrives in US2, on top of a layout
that has already been argued with — which is the right order, because motion
applied to a layout nobody likes yet is work done twice.

### Incremental Delivery

1. Setup + Foundational → the system exists and its rules are enforced
2. US1 → an app to look at (MVP)
3. US2 → it moves, and every movement has a reason
4. US3 → it is right on a desktop, and ready for a television
5. US4 → every state a person can reach says something useful
6. US5 → feature 001's debt is paid
7. Polish → goldens, contrast corpus, and numbers from a real device

---

## Notes

- "Surface" is the canonical term for a screen or a region of one; "screen" appears where it reads better and means the same thing
- Task IDs added after the analysis pass carry a letter suffix (T029a, T035a, T050a, T058a, T064a, T073a) so existing references stay valid
- `[P]` tasks touch different files and depend on nothing incomplete
- Every test task must fail for the right reason before its implementation starts
- T070 is the task that makes the owner's condition real: the direction stays
  reversible only for as long as that test passes
- T072 and T073 need a physical low-end Android device. Numbers from an
  emulator on Apple silicon flatter the app and answer a different question
