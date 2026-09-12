---

description: "Task list for feature 003: the reader"
---

# Tasks: The reader

**Input**: Design documents from `/specs/003-chapter-reader/`
**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/

**Tests**: NOT optional. Principle VIII is NON-NEGOTIABLE — the failing test
comes first, and no test touches the network or a real source.

**Labels**: `[TEST]` `[CONTRACT]` `[MIGRATION]` `[DESIGN]` `[A11Y]` `[EMPTY]` `[PERF]`

**Numbering note**: T056 and T057 carry numbers from the polish range
because that is where they were first written. The analysis pass moved
them into User Story 1 — an MVP with no preloading waits for a download on
every page turn, and the strategy below asks you to look at the MVP. Their
IDs are kept so existing references stay valid.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: can run in parallel — different files, no dependency on incomplete work
- **[Story]**: which user story the task serves

---

## Phase 1: Setup

- [X] T001 Create the feature's directories — `lib/ui/reader/`, `lib/data/reader/`, `lib/design/image/` — and add `lib/domain/model/reading.dart` with `ReadingMode`, `ReadingDirection` and `ReadingPosition` as plain domain types with no persistence and no Flutter import
- [X] T002 [P] [TEST] Write the architecture guard extension in `test/unit/architecture_test.dart`: `lib/domain/model/reading.dart` imports no Flutter and no `lib/data`, so the reading types stay usable in a test with no framework present

---

## Phase 2: Foundational (blocks every user story)

**These are the pieces more than one story needs. Nothing below Phase 2 can start until they are done.**

- [X] T003 [P] [TEST] [MIGRATION] Write the migration test in `test/unit/migration_test.dart` for v2 → v3: write real v2 data, migrate, assert every existing row survives intact and the two new tables are usable. It must fail before the tables exist
- [X] T004 [MIGRATION] Add `ReadingPositions` and `ReadingPreferences` to `lib/data/persistence/tables.dart` and bump `lib/data/persistence/database.dart` to schema v3 with the additive migration from `data-model.md`
- [X] T005 [P] [TEST] Write reading-progress tests in `test/unit/reading_progress_test.dart` covering the contract in `contracts/reading-progress.md`: a position per chapter, `resume` as a query over them, reading chapter 5 then 3 resuming at 3, and a title never opened returning null
- [X] T006 Implement `lib/data/persistence/reading_progress_dao.dart` — `recordPage`, `markFinished`, `markUnfinished`, `positionFor`, `resume`, `finishedIn` — with **no per-title record of any kind**, so the two cannot disagree (research R1, clarification 1)
- [X] T007 [P] [TEST] Write reading-preference tests in `test/unit/reading_preference_test.dart`: an unconfigured title reads right to left in paged mode, a configured one persists, one title's setting does not reach another, and an unrecognised stored value reads as the default rather than refusing the title
- [X] T008 Implement preference storage in `lib/data/persistence/reading_progress_dao.dart`, with `preferenceFor` never returning null
- [X] T009 [P] [TEST] Write the decoded-cache test in `test/unit/decoded_cache_test.dart`: the ceiling is 96 MB, it is what the app declared rather than the framework default, and decoding past it evicts the oldest — over a corpus of two hundred pages including one double-width spread, because the volume is what exhausts the ceiling and the spread is what makes a page count meaningless
- [X] T010 [DESIGN] Implement `lib/design/image/decoded_cache.dart` setting `imageCache.maximumSizeBytes` to 96 MB, and call it once at start-up from `lib/main.dart` — **not** when the reader opens, because a ceiling that applies to one screen is not a ceiling (research R6)
- [X] T011 [P] [TEST] Write chapter-sequence tests in `test/unit/chapter_sequence_test.dart`: next and previous resolve by the source's order and never by chapter number, the first and last chapters have no neighbour on one side, and the sequence is a snapshot that does not refetch
- [X] T012 Implement `lib/data/reader/chapter_sequence.dart` holding the title's chapter list, the current index, and neighbour lookup (research R8)
- [X] T013 [EMPTY] Add the two missing situations to feature 001's catalogue in `lib/domain/messages/source_messages.dart` — a chapter whose pages come back empty, and the end of the last chapter (FR-030). `catalogue_coverage_test` will fail to compile until both have a screen, which is the point
- [X] T014 [P] Add `ReadingPositions` and `ReadingPreferences` to the export in `lib/data/persistence/backup_contribution.dart`, bump the backup version, and extend `test/unit/backup_test.dart` so an older backup without these sections still restores

**Checkpoint**: the data exists, the ceiling is declared, the catalogue is complete. No screen yet.

---

## Phase 3: User Story 1 — Read a chapter (Priority: P1) 🚀 MVP

**Goal**: open a chapter and read it, in the right direction, knowing where you are.

**Independent Test**: open a chapter from the chapter list and read it first page to last, in both directions, touching nothing else in the app.

### Tests for User Story 1

- [X] T015 [P] [US1] [TEST] Write paged-reader tests in `test/widget/reader_paged_test.dart`: pages appear in the source's order, the position indicator says page and total, and a chapter of two hundred pages builds a handful of widgets rather than two hundred
- [X] T016 [P] [US1] [TEST] Write reading-direction tests in `test/widget/reader_direction_test.dart` asserting that scroll, tap zones, keyboard and motion all agree — a right-to-left title advances when the reader taps the leading band, and reversing the scroll without reversing the taps fails this test
- [X] T017 [P] [US1] [TEST] Write continuous-mode tests in `test/widget/reader_continuous_test.dart`: pages follow without a turn gesture, the position indicator still tracks, and the list is lazy
- [X] T018 [P] [US1] [TEST] Write zoom-and-pan tests in `test/widget/reader_zoom_test.dart`: at fit scale a horizontal drag turns the page, zoomed beyond fit the same drag pans and the page does not turn, and returning to fit restores turning (research R4)
- [X] T019 [P] [US1] [TEST] Write layout-stability tests in `test/widget/reader_layout_test.dart`: a page's space is reserved before it loads, so a page arriving moves nothing that is already on screen

### Implementation for User Story 1

- [X] T020a [P] [US1] [TEST] [PERF] Write page-image tests in `test/unit/reader_image_test.dart`: a page is requested on the `pageImage` lane carrying the source's declared headers, its decode target is the size it will be displayed at and never its native size, and two pages of different display sizes are two cache keys — the defect feature 002 shipped and fixed in its cover path (SC-013, FR-019, FR-021)
- [X] T020b [US1] [PERF] Implement `lib/ui/reader/reader_image.dart` over feature 002's `HostImage`, with the decode width computed from the display size and the device pixel ratio. Not a second image path: a page and a cover differ in size and in nothing else, and a reader that opens its own client routes every page around the rate limiter the constitution requires (FR-019, FR-021)
- [X] T020 [US1] Implement `lib/ui/reader/page_view_model.dart` — one page's states: reserved, loading, loaded with known dimensions, failed
- [X] T021 [US1] [DESIGN] Implement `lib/ui/reader/paged_reader.dart` with `PageView.builder`, `reverse` driven by the title's direction, and `InteractiveViewer` per page whose zoom state enables or disables the page view's scrolling, **with every page drawn through `ReaderImage`**
- [X] T022 [US1] [DESIGN] Implement `lib/ui/reader/continuous_reader.dart` with a lazy vertical list over the same page list, **with every page drawn through `ReaderImage`**
- [X] T023 [US1] [DESIGN] Implement `lib/ui/reader/reader_chrome.dart` — position in chapter, chapter name, controls — from tokens, hidden by default
- [X] T024 [US1] [DESIGN] Implement the three tap zones in `lib/ui/reader/reader_screen.dart`: 30/40/30 from the spacing scale, mirrored by direction, and the whole surface summoning the chrome in continuous mode (research R10, FR-029b)
- [X] T025 [US1] Implement `lib/ui/reader/providers.dart` and `lib/ui/reader/reader_screen.dart`, wiring the source's `pages` call, the sequence and the preference into one surface
- [X] T056 [P] [US1] [PERF] [TEST] Add the preload test in `test/unit/preloader_test.dart`: exactly 3 forward and 1 back are requested, they go through the page-image lane, and a chapter change cancels them
- [X] T057 [US1] [PERF] Implement `lib/ui/reader/preloader.dart` with a cancellation token per chapter (research R5)
- [X] T026 [US1] Add the reader route in `lib/ui/shell/routes.dart` and its screen in `lib/app/app.dart`, and make a chapter row in `lib/ui/detail/chapter_list.dart` open it

**Checkpoint**: a chapter can be read start to finish. This is the MVP and the first time anyone has read a page in this app.

---

## Phase 4: User Story 2 — Come back to where reading stopped (Priority: P2)

**Goal**: reading position survives leaving, and survives being killed.

**Independent Test**: read to page 7, kill the process abruptly, reopen, and land on page 7 or 6 — never page 1.

### Tests for User Story 2

- [X] T027 [P] [US2] [TEST] Write durability tests in `test/unit/reading_durability_test.dart`: a position is committed before the next page is shown, so a database opened fresh after a simulated kill sees the last page. The test must fail against any debounced implementation
- [X] T028 [P] [US2] [TEST] Write resume tests in `test/widget/reader_resume_test.dart`: reopening a chapter lands on its stored page, and resuming a title opens the most recently read chapter
- [X] T029 [P] [US2] [TEST] Write read-state tests in `test/widget/chapter_list_read_state_test.dart`: a finished chapter shows as read, finishing chapter 40 marks 1–39 read, and any of them can be set back to unread (FR-014a, FR-014b)

### Implementation for User Story 2

- [X] T030 [US2] Record the position on every page change from `lib/ui/reader/providers.dart`, unbatched and not awaited on the path that shows the next page (research R1)
- [X] T031 [US2] Implement `markEverythingBefore` in `lib/data/persistence/reading_progress_dao.dart`, taking the source's chapter order rather than chapter numbers — which repeat, skip and are absent
- [X] T032 [US2] Show read state in `lib/ui/detail/chapter_list.dart` and offer marking a chapter unread
- [X] T033 [US2] Offer "continue" on the detail screen in `lib/ui/detail/detail_screen.dart`, from the resume query

**Checkpoint**: reading survives the app closing, and the chapter list says what has been read.

---

## Phase 5: User Story 3 — Keep reading into the next chapter (Priority: P3)

**Goal**: several chapters in one sitting, without the chapter list.

**Independent Test**: read to the end of a chapter, continue into the next, then back into the previous, without leaving the reader — in both modes.

### Tests for User Story 3

- [ ] T034 [P] [US3] [TEST] Write continuation tests in `test/widget/reader_continuation_test.dart`: the end of a chapter offers the next and opens it at page 1, the start offers the previous and opens it at its last page, and both modes stop at the boundary rather than chaining
- [ ] T035 [P] [US3] [TEST] [EMPTY] Write last-chapter tests in `test/widget/reader_last_chapter_test.dart`: the end of the final chapter shows the catalogue's new message and offers a way back to the title, rather than doing nothing
- [ ] T036 [P] [US3] [TEST] Write cancellation tests in `test/widget/reader_cancel_test.dart`: changing chapter cancels the work started for the previous one through feature 001's cancellation rather than letting it finish unheard

### Implementation for User Story 3

- [ ] T037 [US3] Implement boundary handling in `lib/ui/reader/reader_screen.dart` for both modes, using the sequence's neighbours
- [ ] T038 [US3] [EMPTY] Render the last-chapter state in `lib/ui/reader/reader_screen.dart` from the catalogue entry added in T013, offering a way back to the title
- [ ] T039 [US3] Cancel the outgoing chapter's page fetches and preloads on chapter change in `lib/ui/reader/providers.dart`

**Checkpoint**: a reading session is reading, not navigating.

---

## Phase 6: User Story 4 — Read the way this work is meant to be read (Priority: P4)

**Goal**: mode and direction, set per title and remembered.

**Independent Test**: change a title's mode and direction while reading, confirm the page is kept, leave and return, confirm it persisted and did not leak to another title.

### Tests for User Story 4

- [ ] T040 [P] [US4] [TEST] Write mode-switching tests in `test/widget/reader_mode_test.dart`: switching mode or direction keeps the reader on the same page, and the change persists for that title alone
- [ ] T041 [P] [US4] [TEST] [DESIGN] Write reversibility tests in `test/golden/reader_golden_test.dart` for both modes and both directions, under the chosen direction and the all-neutral configuration — the other half of SC-003a and SC-010

### Implementation for User Story 4

- [ ] T042 [US4] [DESIGN] Implement the mode and direction controls in `lib/ui/reader/reader_chrome.dart`, writing through to the preference store
- [ ] T043a [P] [US4] [TEST] Write rotation and resize tests in `test/widget/reader_resize_test.dart`: rotating the device or resizing the window keeps the current page in both modes
- [ ] T043 [US4] Keep the current page across a mode change in `lib/ui/reader/reader_screen.dart` — a page index means the same thing in both surfaces, so the translation is identity and the test is what keeps it so

**Checkpoint**: a manga reads like a manga and a comic like a comic.

---

## Phase 7: User Story 5 — A page that will not load is not a dead end (Priority: P5)

**Goal**: every failure the source contract can produce reaches the reader as itself, and never costs pages already loaded.

**Independent Test**: force each contract failure with a chapter open and confirm loaded pages stay readable and the message names the situation.

### Tests for User Story 5

- [ ] T044 [P] [US5] [TEST] [EMPTY] Write per-page failure tests in `test/widget/reader_failure_test.dart`: one page failing leaves the rest readable, reports in its own space at the size the page would have occupied, and is retryable alone without refetching the chapter; and that a chapter whose source has since been removed reaches the nullable path feature 002 already built rather than throwing
- [ ] T045 [P] [US5] [TEST] [EMPTY] Write catalogue coverage for the reader in `test/widget/reader_catalogue_test.dart`, enumerating every failure the contract can produce with an exhaustive switch so a ninth will not compile until it has a reader state, and that nothing rendered carries a status code, an exception name or a stack trace (FR-025)
- [ ] T046 [P] [US5] [TEST] [EMPTY] Write empty-chapter tests in `test/widget/reader_empty_test.dart`: a chapter whose pages come back empty shows the catalogue's new message, not a blank screen

### Implementation for User Story 5

- [ ] T047 [US5] [EMPTY] Implement per-page failure rendering and single-page retry in `lib/ui/reader/page_view_model.dart` and `lib/ui/reader/reader_screen.dart`
- [ ] T048 [US5] [EMPTY] Render the empty-chapter state in `lib/ui/reader/reader_screen.dart` from the catalogue entry added in T013

**Checkpoint**: a train tunnel costs a page, not a session.

---

## Phase 8: User Story 6 — Read without a thumb (Priority: P6)

**Goal**: the whole reader by keyboard, by directional pad, and by screen reader.

**Independent Test**: read a chapter start to finish with a keyboard alone, then again with a screen reader alone.

### Tests for User Story 6

- [ ] T049 [P] [US6] [TEST] [A11Y] Write keyboard tests in `test/widget/reader_keyboard_test.dart`: the forward key turns the page in the title's direction, the chrome is summonable without a pointer, and a whole chapter is readable with no taps
- [ ] T050 [P] [US6] [TEST] [A11Y] Write semantics tests in `test/widget/reader_semantics_test.dart`: every page is announced with its position in the chapter, and every control in the chrome carries a name — reusing the nameless-button walk from `test/widget/semantics_test.dart`
- [ ] T051a [P] [US6] [TEST] [A11Y] Write reduced-motion tests in `test/widget/reader_reduced_motion_test.dart`: with `disableAnimations` on, a chapter is readable start to finish, every page is visible rather than parked at zero opacity, and page turns still change the page. SC-010's other half — feature 002 found that collapsing a duration without reaching the end state leaves the app empty rather than still
- [ ] T051 [P] [US6] [TEST] [A11Y] Write directional-pad tests asserting arrow keys and a pad produce the same intent, in `test/widget/reader_keyboard_test.dart`

### Implementation for User Story 6

- [ ] T052 [US6] [A11Y] Map page turns to keyboard and directional intents in `lib/ui/reader/reader_screen.dart`, through feature 002's `DirectionalFocus` so both inputs produce one intent
- [ ] T053 [US6] [A11Y] Add page and control semantics in `lib/ui/reader/reader_screen.dart` and `lib/ui/reader/reader_chrome.dart`, building every control with `Pressable` so the minimum target, the focus ring and the name come from one place

**Checkpoint**: the desktop and living-room profiles reach the screen where ninety-five per cent of the time is spent.

---

## Phase 9: Polish & Cross-Cutting Concerns

- [ ] T054 [PERF] Add the first-page latency harness in `integration_test/reader_budget_test.dart` against the 1500 ms p95 budget, scripted so two runs are comparable, printing in debug and asserting only in profile (research R11)
- [ ] T055 [PERF] Add the page-turn frame measurement to `integration_test/reader_budget_test.dart` using `watchPerformance` over a scripted read, against the device's refresh budget
- [ ] T058 [P] Record budget misses to the existing denied-capability log from `lib/ui/reader/providers.dart` — first page over 1500 ms, and a visibly delayed page turn — rate-limited to once per chapter, with no per-frame counters (research R7)
- [ ] T059 [P] [TEST] Assert in `test/unit/observability_test.dart` that the reader records at most one budget entry per chapter and writes no per-frame data, so the log stays readable and stays local
- [ ] T060 [P] Document the reader in `docs/reader.md` from `contracts/` and `quickstart.md`, including the four things most likely to be got wrong
- [ ] T061 Run the `quickstart.md` walkthrough end to end on a clean checkout and correct whatever it gets wrong, as features 001 and 002 each did
- [ ] T062 Review the inventory `test/unit/motion_inventory_test.dart` produces for the reader and remove any animation whose role is defensible only on paper — the judgement feature 002's "no animation without a job" requirement asks a person to make
- [ ] T063 [PERF] **Stays open**: run `integration_test/reader_budget_test.dart` on a physical low-end Android device with `flutter drive --profile` and record the verdict in `specs/003-chapter-reader/plan.md`. The device does not exist yet; the harness reporting without asserting is the completed state of T054 and T055, and this task is the one that closes when hardware arrives

---

## Dependencies

```
Setup (T001–T002)
   └─> Foundational (T003–T014)   ← blocks everything
          ├─> US1 (T015–T026)  MVP
          ├─> US2 (T027–T033)  needs US1's surface to record from
          ├─> US3 (T034–T039)  needs US1's surface and the sequence
          ├─> US4 (T040–T043)  needs US1's two modes
          ├─> US5 (T044–T048)  needs US1's page model
          └─> US6 (T049–T053)  needs US1's controls
                 └─> Polish (T054–T063)
```

US2 through US6 depend on US1 and on nothing else, so once the MVP exists
they can be built in any order or in parallel by different people.

## Parallel opportunities

- **Setup**: T002 alongside T001.
- **Foundational**: the four test tasks T003, T005, T007, T009, T011 are all
  independent files and can be written together; T014 is independent of the
  reader entirely.
- **Every user story**: all of its `[TEST]` tasks are separate files and
  parallel. Implementation within a story is mostly sequential because it
  converges on `reader_screen.dart`.
- **Across stories**: US2 to US6 in parallel after US1.
- **Polish**: T056, T058, T059, T060 in parallel.

## Implementation strategy

**MVP is Phase 1 + Phase 2 + User Story 1.** At that point someone can open
a chapter and read it — which the app has never been able to do, and which
is the entire reason the previous two features exist.

Stop there and look at it before building US2. The reader is the screen
this project is judged on, and the first time a real chapter is read on a
real phone will produce opinions that no amount of planning can anticipate.
Feature 002 was built this way and it was the running app, not the plan,
that found the hero composition, the concurrency collapse and the chapter
that named itself after its own number.

Then US2, because reading position is the thing whose absence becomes
annoying on the second day.

## Notes on what these tasks do not deliver

T063 stays open on purpose. Principle IV's budgets are written against a
physical low-end Android device and the project has an emulator and an
iPhone 11, both of which flatter the app. The harness is built, the numbers
are printed, and the verdict waits — because an emulator figure reported as
a constitutional budget is how a budget stops being a budget.
