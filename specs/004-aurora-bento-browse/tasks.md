---

description: "Task list for feature 004: Aurora and the Bento highlights block"
---

# Tasks: Aurora Treatment and Bento Highlights on Browse

**Input**: Design documents from `/specs/004-aurora-bento-browse/`
**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/

**Tests**: NOT optional. Principle VIII is NON-NEGOTIABLE — the failing test
comes first, and no test touches the network or a real source.

**Labels**: `[TEST]` `[CONTRACT]` `[MIGRATION]` `[DESIGN]` `[A11Y]` `[EMPTY]` `[PERF]`

## Format: `[ID] [P?] [Story] Description`

- **[P]**: can run in parallel — different files, no dependency on incomplete work
- **[Story]**: which user story the task serves

---

## Phase 1: Setup

- [X] T001 [DESIGN] Add the highlight tokens from research R6 to a new `lib/design/tokens/composition_tokens.dart` (a `ThemeExtension` of its own, exposed as `context.tokens.composition`) and their values per density in `lib/design/theme/app_theme.dart`: `narrowThreshold`, `wideThreshold`, `contentMaxWidth`, `highlightGap` (= `snug`), `highlightPadding` (= `base`), `tallCoverWidth`; and `auroraPeakOpacity` with the three gradient positions and radii (fractions of the backdrop size). Extend `lerp` and `copyWith` for each
- [X] T002 [P] [TEST] [DESIGN] Extend `test/unit/token_enforcement_test.dart`'s scanned paths to include every new file under `lib/ui/browse/` and `lib/ui/ambient/`, so no literal value in this feature can land unnoticed. *Done without a change: the check already scans all of `lib/ui/`, so every new file there is covered.*

---

## Phase 2: Foundational (blocks every user story)

- [X] T003 [P] [TEST] Write `test/unit/highlights_selection_test.dart` covering S1–S11 in `contracts/highlights-block.md`, table-driven, including every combination of null and empty listings. It must fail before `selectHighlights` exists
- [X] T004 Implement `selectHighlights` and the `Highlights`, `HighlightCell`, `HighlightReason` types in `lib/ui/browse/highlights.dart` — pure Dart, no Flutter import, no I/O (research R1). `ContinueReadingCell` is declared here as a plain input type; Story 2 fills it
- [X] T005 [P] [TEST] Write `test/unit/highlight_arrangement_test.dart`: for 1, 2 and 4 columns and every subset of cells, no placements overlap, no empty slot is left inside the block, and placement order equals priority order
- [X] T006 Implement `arrangeHighlights` and `Arrangement`/`Placement` in `lib/ui/browse/highlight_arrangement.dart`, and `columnsFor(width, textScale, tokens)` beside it (research R6)
- [X] T007 [P] [TEST] Extend `test/unit/architecture_test.dart`: `lib/ui/browse/highlights.dart` and `highlight_arrangement.dart` import no Flutter widget library and nothing from `lib/data` or `lib/engine`

**Checkpoint**: the rule and the layout are decided and tested. No widget yet.

---

## Phase 3: User Story 1 — The top of Browse says what matters today (Priority: P1) 🚀 MVP

**Goal**: Browse opens with the highlights block; shelves leave out what it shows.

**Independent test**: recorded listings, no reading history — the block shows
featured and Just updated at different sizes, no title twice above the fold.

- [X] T008 [P] [TEST] [EMPTY] Write `test/widget/highlights_block_test.dart` with one test per row of the States table in `contracts/highlights-block.md` (recorded fixtures, no reading), asserting the expected cells, no empty slot, and failures stated in place in the catalogue's words
- [X] T009 [P] [TEST] [A11Y] Add to `test/widget/highlights_block_test.dart`: every cell has a semantic label naming its reason and title; arrow-key focus visits cells in placement order and leaves downward into the first shelf; every cell is at least `minimumTarget` in both dimensions
- [X] T010 [P] [TEST] Add to `test/widget/browse_test.dart`: no title appears in a shelf that is already in the block; a shelf left empty is not drawn; activating a highlight cell opens the title with the same shared-element tag as a shelf tile
- [X] T011 [US1] Implement `lib/ui/browse/highlight_cell.dart`: reason label, cover at `tileAspect` beside the text when wider than a cover, chapter line slot (empty for now), `Pressable` for activation and focus, semantic label — tokens only
- [X] T012 [US1] Implement `lib/ui/browse/highlights_block.dart`: takes `Highlights` and draws `arrangeHighlights(…, columnsFor(…))` with `highlightGap`, capped at `contentMaxWidth`; a `FocusTraversalGroup` whose order is the placement order
- [X] T013 [US1] Recompose `lib/ui/browse/browse_screen.dart`: replace the hero with the block fed by `selectHighlights` over the two existing providers; draw shelves from `Highlights.popularShelf` and `latestShelf`; keep the existing loading placeholders, failure regions and empty states for each part
- [X] T014 [US1] Remove `lib/ui/browse/hero_panel.dart` only once nothing references it; move its shared-element tag logic into `highlight_cell.dart` so the cover-to-detail transition is unchanged (feature 002, FR-011)
- [X] T015 [P] [TEST] Write `test/widget/highlight_enrichment_test.dart`: with a recorded `chapters` response the featured (`trendingNewChapter`) and Just updated cells gain a chapter line; with a failed or cancelled one they stay complete with no error shown; at most two `chapters` calls are made; none is made before the block is drawn (spec FR-003a)
- [X] T016 [US1] Implement chapter-line enrichment in `lib/ui/browse/providers.dart`: a family provider per title, started after first paint, auto-disposed, going through the detail screen's `chaptersProvider` so that opening the cell reuses the answer instead of asking a rate-limited source twice; the cell reads it and fills its chapter line with `chapter_label.dart`'s format and a relative time
- [X] T017 [US1] Update `test/golden/screens_golden_test.dart` for the new Browse composition in light and dark, at default and largest font size, with Aurora at neutral (Aurora is Story 3)

**Checkpoint**: MVP — the block is the top of Browse, tested in every missing-part combination.

---

## Phase 4: User Story 2 — Pick up where reading stopped, from the first screen (Priority: P2)

**Goal**: a Continue reading cell from stored data alone.

**Independent test**: a stored mid-chapter position → the cell names title,
chapter and progress, and one tap opens that page. No position → no cell, no gap.

- [X] T018 [P] [TEST] [MIGRATION] Extend `test/unit/migration_test.dart` for v3 → v4 from a populated v3 database: every `ReadingPositions` row survives with `chapterLabel` null, `TitleSnapshots` exists and is empty (`contracts/continue-reading.md`, Migration)
- [X] T019 [MIGRATION] Add `TitleSnapshots` and `ReadingPositions.chapterLabel` to `lib/data/persistence/tables.dart`; bump `lib/data/persistence/database.dart` to v4 with the additive step; regenerate `database.g.dart` (the project keeps no drift schema snapshots; the forward migration test is the guard)
- [X] T020 [P] [TEST] Extend `test/unit/reading_progress_test.dart`: `recordTitle` upserts a snapshot; positions carry `chapterLabel`; `recordNext` sets and opening that chapter clears the next chapter; `mostRecent` follows the mapping table in `contracts/continue-reading.md`, returns null with no positions and with no snapshot
- [X] T021 Implement `recordTitle`, `recordNext`, the `chapterLabel` parameter on position writes, and `mostRecent()` in `lib/data/persistence/reading_progress_dao.dart`
- [X] T022 [P] [TEST] Extend `test/unit/backup_test.dart`: snapshots and `chapterLabel` round-trip; a version-2 backup without them still restores
- [X] T023 Add `titleSnapshots` and `chapterLabel` to `lib/data/persistence/backup_contribution.dart` and bump `kSourceBackupVersion` to 3
- [X] T024 [P] [TEST] Write `test/widget/reader_snapshot_test.dart`: opening a chapter writes the title snapshot; finishing a chapter with a next one records it; a failing snapshot write does not interrupt reading
- [X] T025 [US2] Write the snapshot, chapter label and next chapter from the reader in `lib/ui/reader/reader_screen.dart` (and its providers), off the UI isolate as position writes already are. The snapshot takes its name and cover from `titleDetailProvider`, which the title's page has already filled; withdrawing the next-chapter offer (`openedChapter`) needs no details and always runs
- [X] T026 [P] [TEST] [EMPTY] Write `test/widget/continue_reading_test.dart`: the cell names title, chapter and progress in words and as an indicator not relying on colour; it opens the reader on the stored page; a finished chapter with a recorded next offers the next; none → no cell and the block reflows; the cell appears with the network unavailable
- [X] T027 [US2] Implement `ContinueReadingCell` mapping in `lib/ui/browse/highlights.dart` (from `mostRecent()`), a `continueReadingProvider` in `lib/ui/browse/providers.dart`, and the cell's progress presentation in `highlight_cell.dart`; activation goes through feature 003's resume route
- [X] T028 [US2] Feed `continueReadingProvider` into `selectHighlights` in `browse_screen.dart` and invalidate it when returning from the reader, so the cell is current

**Checkpoint**: a returning reader is one tap from their page.

---

## Phase 5: User Story 3 — The screen takes its light from the featured cover (Priority: P3)

**Goal**: Aurora behind Browse and detail, gated for contrast, off by a switch.

**Independent test**: the synthetic cover corpus with Aurora on and at neutral —
every pairing passes, the neutral render is coherent, scroll holds the budget.

- [X] T029 [P] [TEST] [A11Y] Write `test/unit/aurora_gate_test.dart` over a synthetic corpus generated in the test (research R7): near-white, near-black, saturated hues around the wheel, two-hue splits, low-contrast grey. Every accepted decision passes every pairing over the least favourable point; a refused Aurora leaves the tint decision unchanged; failures carry the `aurora:` prefix
- [X] T030 Add `auroraColours` to `AmbientDecision` and the composite gate to `lib/design/ambient/ambient_palette.dart`, from the existing derived scheme (research R5)
- [X] T031 [P] [TEST] [DESIGN] Extend the treatments tests: `Treatments.ambient.aurora == 1`, `Treatments.neutral.aurora == 0`, `isNeutral` requires it, `copyWith` carries it
- [X] T032 [DESIGN] Add the `aurora` parameter to `lib/design/theme/treatments.dart`
- [X] T033 [P] [TEST] Write `test/widget/aurora_backdrop_test.dart`: paints nothing at effective 0 or with no colours; a new decision crossfades with motion and swaps immediately with reduced motion; it sits inside a `RepaintBoundary` and does not scroll with content
- [X] T034 [US3] Implement `lib/ui/ambient/aurora_backdrop.dart` — `CustomPainter` with three radial gradients from tokens, crossfade on change, no idle animation (research R4) — and register the crossfade in the motion inventory with role continuity so `motion_inventory_test` passes
- [X] T035 [P] [TEST] Extend `test/widget/settings_test.dart`: Appearance has an "Aurora" switch, default on, remembered across restarts; turning it off removes the backdrop on Browse
- [X] T036 [US3] Implement `lib/data/settings/aurora_store.dart` (`AppSettings` key `aurora`) and the switch in `lib/ui/settings/appearance_settings.dart`; the effective value is `treatments.aurora × switch`
- [X] T037 [US3] Mount the backdrop on Browse from the featured title's decision, and on `lib/ui/detail/detail_screen.dart` from that title's decision; highlight cells use translucency without a backdrop blur (research R5)
- [X] T038 [P] [TEST] Add to the reader tests: the reader never mounts `AuroraBackdrop` (spec FR-020)
- [X] T039 [US3] Add Browse and detail with Aurora on to `test/golden/screens_golden_test.dart` as `browse-aurora` and `detail-aurora`, from a fixed derived decision (the golden covers are flat grey and the transport answers nothing), beside the neutral renders from T017 (SC-004)
- [X] T040 [PERF] Write `test/performance/browse_scroll_test.dart`: scripted Browse scroll with Aurora on and at neutral; asserts the backdrop is not repainted while scrolling and reports host p99 per frame as a comparison (a host cannot measure a device budget); record the result in `quickstart.md`

**Checkpoint**: the look is on, legible over every corpus cover, and off with one switch.

---

## Phase 6: Polish & Cross-Cutting Concerns

- [X] T041 [P] Update `CLAUDE.md`'s status for feature 004
- [ ] T042 Run the full suite, `flutter analyze`, and the quickstart on the iPhone and on the Android emulator; note the measured frame timing and any device-only difference. *Partly done (2026-12-12): full suite and analyze pass (the 24 drift goldens aside); Browse verified on the Android emulator with live WeebCentral data. Still owed: the iPhone, and frame timing on a real low-end device.*
- [X] T043 [P] Record the follow-up from research R2 — an optional latest-chapter field in listings, as a source-contract change — in the spec's Assumptions so it is not lost

---

## Phase 7: User Story 4 — A look of its own: Aurora UI (Priority: P2)

**Goal**: the approved prototype's direction, as token values and treatments.

**Independent test**: every pairing FR-026 names passes in light and dark; every
screen but the reader re-rendered in goldens.

- [X] T044 [P] [TEST] [A11Y] Write `test/unit/brand_contrast_test.dart`: white on every gradient stop, each tag ink on its background, and `gateAurora` over the brand backdrop colours with the new palette — light and dark, zero failures (FR-026, SC-009)
- [X] T045 [DESIGN] Add `lib/design/tokens/brand_tokens.dart` (`BrandTokens`: gradient stops, `onGradient`, tag pairs, backdrop colours, shadow tint) and register it in `AppTheme.build` and `context.tokens`; replace the light and dark `ColourTokens` with the brand palette (research R9)
- [X] T046 [DESIGN] `Treatments.ambient` → `ambientTint: 0`, `translucency: 0`; make `AmbientScope` honour `ambientTint`; radius `round` → 24; tinted shadows from `BrandTokens`
- [X] T047 [P] [TEST] Update `test/unit/treatments_test.dart` and the ambient tests for the tint at neutral under the chosen direction
- [X] T048 [DESIGN] `AmbientAurora` draws `BrandTokens` backdrop colours. *As built:* the cover-derived path (`auroraColours`, `gateAurora` over a scheme) is kept, unused while the tint is neutral, so the treatment stays reversible; the brand gate lives in `brand_contrast_test.dart`
- [X] T049 [DESIGN] Bundle Plus Jakarta Sans (OFL, licence file beside it) as the display face in `pubspec.yaml` and `app_theme.dart`
- [X] T050 [US4] Highlight cells: reasons as tags (`BrandTokens` tag pairs, words always); Continue reading on the brand gradient with white text and bar. *Note:* the app has no navigation bar — Search and Settings open from Browse's header — so FR-024's third gradient place does not exist yet
- [X] T051 [US4] Detail: the primary action (continue / start reading) on the brand gradient
- [X] T052 [P] [TEST] Widget tests: the Continue reading cell is on the gradient; every reason is a tag with words; the reader mounts no backdrop and no gradient (FR-029)
- [X] T053 Regenerate every golden but the reader's, light and dark, default and largest text (SC-010); look at each before accepting it
- [ ] T054 Update `CLAUDE.md` and the quickstart; run the full suite and the app on the emulator

---

## Dependencies

- Phase 1 → Phase 2 → stories.
- **US1** needs Phase 2. It is the MVP.
- **US2** needs US1's block (T012, T013). Its data tasks (T018–T025) can start
  in parallel with US1.
- **US3** needs nothing from US1 or US2 except a featured title to derive from;
  T029–T036 can start in parallel with US1. T037 needs T013.
- Golden images: T017 before T039.

## Parallel opportunities

- Phase 2: T003, T005, T007 together; then T004 and T006 together.
- US1: T008, T009, T010, T015 together before T011–T016.
- US2 data (T018–T024) alongside US1's widgets.
- US3: T029, T031, T033, T035 together.

## Implementation strategy

1. Phases 1–2, then US1 → look at the MVP on a device.
2. US2 → a returning reader on a device.
3. US3 → contrast corpus and frame timing; if the budget is missed on the
   low-end device, reduce Aurora there rather than ship dropped frames.
4. Polish.
