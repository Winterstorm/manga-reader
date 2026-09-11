# Implementation Plan: The reader

**Branch**: `003-chapter-reader` | **Date**: 2026-09-11 | **Spec**: [spec.md](./spec.md)
**Input**: Feature specification from `/specs/003-chapter-reader/spec.md`

## Summary

The screen where a chapter is read: pages in order, turned in the direction
the work is meant to be read, with the position remembered so that coming
back never means hunting.

The approach is deliberately unexciting, because Principle IV makes this the
one screen where performance is a functional requirement and a measured
regression blocks delivery. Two scroll surfaces over one page list — a
`PageView` for paged reading and a lazy vertical list for continuous — fed
by the image provider feature 002 already built, which goes through the
host's rate-limited client on the page-image lane. Preloading is explicit
and cancellable rather than emergent. Progress is written on every page
turn, off the UI isolate, because "loses no more than one page" is a
durability claim and a debounce cannot make it.

The one thing here that is not obvious: the reader owns a **chapter
sequence**, not a chapter. It needs the neighbouring chapters to offer
continuation, and it must not refetch the chapter list at every boundary.

## Technical Context

**Language/Version**: Dart 3.11.5 / Flutter 3.41.7 (stable)
**Primary Dependencies**: nothing new. `PageView`, `InteractiveViewer`,
`ListView.builder` and `PaintingBinding.imageCache` from the SDK; `drift`
for the two new tables; feature 002's `CoverImage`/`HostImage`, motion
factory, `Pressable` and token system; feature 001's `SourceRepository`,
`CancellationToken` and message catalogue
**Storage**: SQLite via drift, schema v2 → **v3**, with a forward migration
tested against data written by v2 (Principle IX)
**Testing**: `flutter_test` for unit and widget; the existing performance
harness under `test/performance/`; `integration_test/` with
`flutter drive --profile` for frame and latency budgets
**Target Platform**: Android, iOS, macOS, Windows, Linux. Verified on an
Android emulator and an iPhone 11; the low-end Android device the budgets
are written against still does not exist
**Project Type**: Cross-platform Flutter application
**Performance Goals**: first page p95 < 1500 ms; page turn over preloaded
content drops no frames, p99 frame build and raster inside the refresh
budget (16.6 ms at 60 Hz, 8.3 ms at 120 Hz)
**Constraints**: decoded image cache ≤ 96 MB, declared rather than
inherited; 3 pages forward and 1 back preloaded, cancelled on chapter
change; pages decoded at presentation resolution; progress durable to
within one page of an abrupt kill
**Scale/Scope**: one screen with two reading modes, two new tables, one
schema migration, two additions to feature 001's message catalogue

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

*Derived from `.specify/memory/constitution.md` v1.4.0.*

| # | Gate | Principle | Status |
|---|------|-----------|--------|
| 1 | No extension in a native binary format is loaded or executed | I | **PASS** — the reader loads no packages at all; it consumes `SourceRepository`, which may be backed by an extension and it cannot tell |
| 2 | Every new capability exposed to extensions goes through the host API, with a timeout, a memory ceiling and host-side rate limiting | I | **N/A** — the reader exposes nothing new to extensions. Page images are fetched by the host through the existing page-image lane, not by extension code |
| 3 | Neither the UI nor the domain imports types, errors or symbols from the JS engine | II | **PASS** — enforced by `architecture_test`, which already fails the build on this |
| 4 | Usable without configuring sources; empty, error and fallback states specified and jargon-free | III | **PASS** — the reader is reached from a chapter that exists, so first-use emptiness cannot arise; every other state comes from feature 001's catalogue, with two additions it must gain (FR-030) rather than wording invented here |
| 5 | If it touches the reader or image loading, it declares its budgets and how they are measured | IV | **PASS** — the spec's Non-Functional Budgets restate Principle IV's own numbers, and the 96 MB ceiling makes the one unquantified requirement testable. **With one thing recorded rather than hidden: the low-end Android device those budgets are written against does not exist, so SC-002 and SC-003 will have a harness and no verdict** |
| 6 | UI consumes design system tokens exclusively; no animation without semantic function; density adapted | V | **PASS** — `token_enforcement_test` and `motion_inventory_test` already fail the build on both. The reader adds no visual primitives |
| 7 | Every flow completable with keyboard and gamepad, visible focus, AA contrast, screen reader semantics | VI | **PASS** — User Story 6, and feature 002's `Pressable`, `DirectionalFocus` and semantics tests already enforce most of it |
| 8 | New data is local, in the backup export, no server of our own, no telemetry by default | VII | **PASS** — reading positions and preferences are local rows. They join the backup export. **This gate is the reason the observability decision in research R7 is what it is** |
| 9 | Tests first; contract test if the extension API changes; tested migration if the schema changes | VIII, IX | **PASS** — the extension API does not change. The schema does: v2 → v3, with a forward migration tested against v2 data before either table is used |

**Result: nine gates, no FAIL, no Complexity Tracking entry required.**

One gate passes with a caveat rather than cleanly, and it is gate 5. The
budgets are declared and the harness will exist; the device does not. That
is the same position feature 002 recorded, and it is stated here so that
"the budgets passed" is never read as "the budgets were met".

## Project Structure

### Documentation (this feature)

```text
specs/003-chapter-reader/
├── plan.md              # This file
├── research.md          # Phase 0 output
├── data-model.md        # Phase 1 output
├── quickstart.md        # Phase 1 output
├── contracts/           # Phase 1 output
│   ├── reading-progress.md
│   └── reader-surface.md
├── checklists/
│   └── requirements.md
└── tasks.md             # Phase 2 output (/speckit.tasks — not created here)
```

### Source Code (repository root)

```text
lib/
├── domain/
│   └── model/
│       └── reading.dart              # ReadingPosition, ReadingMode, ReadingDirection
├── data/
│   ├── persistence/
│   │   ├── tables.dart               # + ReadingPositions, ReadingPreferences
│   │   ├── database.dart             # schema v3 + migration
│   │   ├── reading_progress_dao.dart # positions, read state, resume query
│   │   └── backup_contribution.dart  # + progress and preferences in the export
│   └── reader/
│       └── chapter_sequence.dart     # the chapter list, cached, with neighbours
├── ui/
│   └── reader/
│       ├── reader_screen.dart        # the surface, chrome, zones
│       ├── paged_reader.dart         # PageView, direction, zoom and pan
│       ├── continuous_reader.dart    # lazy vertical list
│       ├── page_view_model.dart      # one page: loading, loaded, failed
│       ├── reader_chrome.dart        # position, chapter, controls
│       ├── preloader.dart            # 3 forward, 1 back, cancellable
│       └── providers.dart
└── design/
    └── image/
        └── decoded_cache.dart        # the 96 MB ceiling, declared once

test/
├── unit/            # progress, sequence, preloader, cache ceiling, migration
├── widget/          # both modes, direction, chrome zones, failures, a11y
└── performance/     # first-page latency, page-turn cost
integration_test/    # frame budget and cold-to-first-page, profile mode
```

**Structure Decision**: the existing four-layer structure, extended rather
than reshaped. Two new leaves: `lib/data/reader/` for the chapter sequence,
which is data and not presentation, and `lib/ui/reader/` for the surface.
The decoded-cache ceiling goes in `lib/design/` because it is a declared
budget of the design system, not a property of one screen, and because
putting it in the reader would mean it only applies while the reader is
open — which is exactly the bug the gate exists to prevent.

## Constitution Check — re-evaluated after Phase 1

Nothing in the design moved a gate, and two got sharper:

- **Gate 5** is now met by a specific mechanism rather than a promise:
  the 96 MB ceiling is declared once at start-up (R6), preloading is an
  explicit cancellable component with the number in it (R5), and the
  harness is specified along with the honest statement that it will
  report without a verdict (R11).
- **Gate 8** drove a decision rather than merely being satisfied by one.
  Principle IV wants a measured regression to block delivery and
  Principle VII forbids telemetry; R7 resolves the tension by recording
  only two coarse budget misses, locally, to the log that already exists
  and already has a screen — and explicitly rejecting per-frame counters,
  which would be telemetry with the network turned off.

One thing the design revealed that the spec did not say: the reader needs
the **chapter list** to offer continuation, which makes it a consumer of
something the detail screen already fetched. R8 makes that a snapshot
taken once, and records the consequence — a chapter published while the
reader is open will not appear until it is reopened.

## Complexity Tracking

Not required: no gate failed.
