# Implementation Plan: Aurora Treatment and Bento Highlights on Browse

**Branch**: `004-aurora-bento-browse` | **Date**: 2026-12-11 | **Spec**: [spec.md](./spec.md)
**Input**: Feature specification from `/specs/004-aurora-bento-browse/spec.md`

## Summary

The top of Browse becomes a block of highlights sized by importance, and the
ambient direction gains one treatment, Aurora, that lights a screen from its
featured cover.

The approach keeps every decision where it can be tested without a screen.
Which titles go in the block is a pure function of the two listings Browse
already loads and the most recent reading position (`selectHighlights`). Where
each cell sits is another pure function of the cells and the column count
(`arrangeHighlights`). The widgets only draw what those two return. Aurora is
a static painter of a few radial gradients — no blur filter, no animation while
idle — behind a repaint boundary, so its cost is paid once per cover rather
than once per frame.

Two findings from planning change the spec, and are recorded in it:

1. **The listings do not carry chapter information.** WeebCentral's "Latest
   Updates" page lists titles, years, status and tags — no chapter number and
   no time. Naming the new chapter in the featured and Just updated cells
   therefore costs one `chapters` call each. They are made *after* the block is
   drawn, never block it, and a cell whose call fails simply has no chapter
   line (research R2).
2. **Continue reading cannot be drawn from stored data today.** Feature 003
   stores positions by identifier only; the title's name and cover live
   nowhere on the device. Schema v4 adds a small title snapshot written by the
   reader, with a tested forward migration (research R3).

## Technical Context

**Language/Version**: Dart 3.11.5 / Flutter 3.41.7 (stable)
**Primary Dependencies**: nothing new. `CustomPainter` and `RadialGradient` for
Aurora; `ColorScheme.fromImageProvider` (already used by ambient derivation)
for its colours; `drift` for the v4 schema; `flutter_riverpod` 3 in the app
layer, as today
**Storage**: SQLite via drift, schema v3 → **v4**: one new table
(`TitleSnapshots`) and one nullable column on `ReadingPositions`
(`chapterLabel`). Aurora's on/off choice is an app setting in the existing
`AppSettings` table — no schema change
**Testing**: `flutter test` — unit tests for selection, arrangement and the
Aurora gate; drift migration test v3 → v4 over a populated v3 database;
widget tests per block state; golden images of Browse with Aurora on and at
neutral; frame timing on the existing performance harness
**Target Platform**: Android and iOS as built and verified today; macOS,
Windows and Linux by the same code, at desktop density
**Project Type**: mobile/desktop app (single Flutter project with one local
package, `packages/quickjs_ffi`)
**Performance Goals**: Browse scroll p99 within the frame budget with Aurora on,
on the target low-end Android device; first highlight cell inside feature
002's first-shelf budget (p95 < 1000 ms with content cached)
**Constraints**: no request of its own to *choose* highlights; at most two
`chapters` calls to *enrich* them, after first paint, on the metadata lane;
no literal visual values in UI code (enforced by `token_enforcement_test`);
no motion without a role (enforced by `motion_inventory_test`)
**Scale/Scope**: one screen recomposed (Browse), one treatment added and
applied on two screens (Browse, title detail), one setting, one schema step

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| # | Gate | Principle | Status |
|---|------|-----------|--------|
| 1 | No extension in a native binary format (APK/Dalvik) is loaded or executed; packages are portable and interpreted | I | **N/A** — no extension or engine change |
| 2 | Every new capability exposed to extensions goes through the host API, with a timeout, a memory ceiling and host-side rate limiting | I | **N/A** — no new capability; the enrichment calls use the existing `chapters` contract and its rate-limited lane |
| 3 | Neither the UI nor the domain imports types, errors or symbols from the JS engine; the domain is testable with test doubles | II | **PASS** — selection and arrangement take `Title`, `Chapter` and `ReadingPosition`; `architecture_test` already guards the boundary |
| 4 | The feature is usable without the user configuring sources or repositories; empty state, error state and fallback are specified and jargon-free | III | **PASS** — every missing part reflows the block (spec FR-011, SC-008); failures use feature 001's catalogue in place |
| 5 | If it touches the reader or image loading, it declares its budgets (frame budget, first-page p95, preload, cache ceiling) and how they are measured | IV | **PASS** — Aurora reads the already-decoded cover; budgets and measurement in the spec's Non-Functional Budgets; the reader is untouched apart from a snapshot write off the UI isolate |
| 6 | The UI consumes design system tokens exclusively; no animation without semantic function; density adapted to the target platform | V | **PASS** — new values become tokens (R6); the only animation is Aurora's crossfade on cover change (role: continuity), registered in the motion inventory |
| 7 | Every flow is completable with keyboard and gamepad, with visible focus, AA contrast and screen reader semantics | VI | **PASS** — cells use the existing `Pressable` and directional focus; Aurora has a contrast gate over the least favourable point (R5); every cell has a semantic label naming its reason |
| 8 | New data is local, included in the backup export, and introduces no dependency on a server of our own and no telemetry by default | VII | **PASS** — title snapshots and chapter labels join `readingPositions` in the backup. The Aurora choice is an app-level appearance setting and follows the existing appearance setting, which v2 deliberately keeps out of restore |
| 9 | Tests are written first; there is a contract test if the extension API changes and a tested migration if the schema changes | VIII, IX | **PASS** — no extension API change; v3 → v4 migration test over a populated v3 database; backup round trip test extended |

No gate fails; Complexity Tracking is empty.

**Post-design re-check (after Phase 1)**: unchanged. The design adds no
engine dependency, keeps every decision in pure functions, and the one
schema step is additive.

## Project Structure

### Documentation (this feature)

```text
specs/004-aurora-bento-browse/
├── plan.md              # This file
├── research.md          # Phase 0: decisions R1–R8
├── data-model.md        # Phase 1: snapshot, highlights, aurora decision
├── quickstart.md        # Phase 1: how to see and verify it
├── contracts/
│   ├── highlights-block.md   # selection, arrangement, states
│   ├── aurora-treatment.md   # parameter, derivation, gate, painting
│   └── continue-reading.md   # snapshot writes, query, migration
├── checklists/requirements.md
└── tasks.md             # Phase 2 (/speckit-tasks)
```

### Source Code (repository root)

```text
lib/
├── design/
│   ├── theme/treatments.dart            # + aurora parameter (ambient 1, neutral 0)
│   ├── tokens/layout_tokens.dart        # + highlight grid tokens (R6)
│   └── ambient/ambient_palette.dart     # + aurora colours and composite gate (R4, R5)
├── data/
│   ├── persistence/
│   │   ├── tables.dart                  # + TitleSnapshots, ReadingPositions.chapterLabel
│   │   ├── database.dart                # schema v4, additive migration
│   │   ├── reading_progress_dao.dart    # + mostRecent(), recordTitle(), recordNext()
│   │   └── backup_contribution.dart     # + titleSnapshots, chapterLabel
│   └── settings/aurora_store.dart       # on/off, AppSettings key
├── ui/
│   ├── ambient/aurora_backdrop.dart     # static painter + crossfade (R4)
│   ├── browse/
│   │   ├── highlights.dart              # selectHighlights — pure (R1)
│   │   ├── highlight_arrangement.dart   # arrangeHighlights — pure (R6)
│   │   ├── highlights_block.dart        # draws an arrangement
│   │   ├── highlight_cell.dart          # one cell, reason label, cover beside text
│   │   ├── browse_screen.dart           # block + filtered shelves
│   │   └── providers.dart               # continueReading, enrichment
│   ├── detail/detail_screen.dart        # + aurora backdrop
│   ├── reader/reader_screen.dart        # + snapshot writes (R3)
│   └── settings/appearance_settings.dart # + Aurora switch
test/
├── unit/highlights_selection_test.dart
├── unit/highlight_arrangement_test.dart
├── unit/aurora_gate_test.dart           # synthetic cover corpus (R7)
├── unit/migration_test.dart             # + v3 → v4
├── unit/backup_test.dart                # + snapshots round trip
├── unit/reading_progress_test.dart      # + mostRecent, snapshot writes
├── widget/highlights_block_test.dart    # every missing-part combination, focus
├── widget/continue_reading_test.dart
├── golden/screens_golden_test.dart      # + browse with aurora on / neutral
└── performance/browse_scroll_test.dart  # aurora on vs neutral
```

**Structure Decision**: the existing single Flutter project. Pure decisions sit
beside the screen that uses them (`lib/ui/browse/`), as feature 003 did with
`page_view_model.dart`, because they are presentation rules rather than domain
rules: the domain does not know what a highlight is.

## Complexity Tracking

None.
