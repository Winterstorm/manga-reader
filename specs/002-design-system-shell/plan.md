# Implementation Plan: Design System and Application Shell

**Branch**: `002-design-system-shell` | **Date**: 2026-09-11 | **Spec**: [spec.md](./spec.md)
**Input**: Feature specification from `/specs/002-design-system-shell/spec.md`

## Summary

Give the app a face. One token system every screen consumes, an ambient
theming engine that tints the interface from what is in focus and yields to
legibility when it cannot, a motion system where every animation has a
declared job, and the screens that finally render what feature 001 has been
producing into tests.

Two decisions shape everything below. Tokens are `ThemeExtension`s because
ambient theming needs interpolation, not because it is the official
mechanism. And cover images go through feature 001's HTTP client rather than
`Image.network`, because a stock image widget opens its own client and would
route every cover around the rate limiter the constitution requires.

## Technical Context

**Language/Version**: Dart 3.11.5 / Flutter 3.41.7 (stable)  
**Primary Dependencies**: `go_router` 17.5 for routing and `flutter_riverpod` 3.3 in the app layer only — the newest versions Dart 3.11.5 accepts, since both projects' current releases require 3.12 (research R8); everything else from the SDK — `ThemeExtension` for tokens, `ColorScheme.fromImageProvider` for tint extraction, `Hero` for shared-element transitions, `FocusTraversalPolicy` and `Shortcuts`/`Actions` for directional focus, `MediaQuery.disableAnimationsOf` for reduced motion  
**Storage**: none of its own. The five controls write through feature 001's existing stores  
**Testing**: `flutter_test` for widget and golden tests, `integration_test` with `watchPerformance` for frame budgets on a device, source-scanning tests for the token and layering rules  
**Target Platform**: Android and iOS touch profile, and desktop pointer/keyboard profile. The living-room profile is designed for and deliberately not built (FR-007a)  
**Project Type**: the presentation layer of the existing Flutter application  
**Performance Goals**: p99 frame build and raster inside the device refresh budget during scroll and every animation; p95 under 1000 ms from launch to first shelf with content cached; p95 under 300 ms from tapping a cover to a readable detail view; no micro-interaction over 300 ms and no transition over 500 ms  
**Constraints**: zero literal colour, size, duration or curve values in UI code; every text-on-surface pairing AA in both themes and under every ambient tint; covers decoded at presentation size with an enforced cache ceiling; every flow completable by touch alone and by keyboard alone  
**Scale/Scope**: 33 functional requirements, 12 success criteria, 5 user stories, 7 key entities, 4 primary screens plus the settings surfaces

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

*Derived from `.specify/memory/constitution.md` v1.2.0. Mark every gate as
PASS / FAIL / N/A with a one-line justification. A FAIL without an entry in
Complexity Tracking blocks the research phase.*

| # | Gate | Principle | Status |
|---|------|-----------|--------|
| 1 | No extension in a native binary format (APK/Dalvik) is loaded or executed; packages are portable and interpreted | I | **N/A** — this feature loads no extensions. It renders what feature 001's contract returns and never touches a package |
| 2 | Every new capability exposed to extensions goes through the host API, with a timeout, a memory ceiling and host-side rate limiting | I | **PASS** — no capability is added. The one place this feature touches the sandbox's perimeter is cover fetching, and R7 routes it *through* the host client precisely so it stays inside the lanes rather than beside them |
| 3 | Neither the UI nor the domain imports types, errors or symbols from the JS engine; the domain is testable with test doubles | II | **PASS** — screens consume `SourceRepository` and `SourceFailure` only. The architecture test is extended so `lib/domain` and `lib/data` cannot import Riverpod or a widget library either, since a framework-free domain is lost the first time a provider appears in it |
| 4 | The feature is usable without the user configuring sources or repositories; empty state, error state and fallback are specified and jargon-free | III | **PASS** — this is the feature that finally renders feature 001's message catalogue, which until now existed only in tests. FR-022 to FR-025 and SC-008 make every situation reachable and checked |
| 5 | If it touches the reader or image loading, it declares its budgets (frame budget, first-page p95, preload, cache ceiling) and how they are measured | IV | **PASS** — it touches image loading heavily. Frames, latency, memory, motion duration and measurement method are declared in the spec's Non-Functional Budgets; R11 names the mechanism and admits it is a device gate, not a CI one |
| 6 | The UI consumes design system tokens exclusively; no animation without semantic function; density adapted to the target platform | V | **PASS** — this is the feature that creates the obligation and the means to check it. FR-002 with SC-002 for tokens, FR-010 with SC-005 for animation roles, FR-007 for density |
| 7 | Every flow is completable with keyboard and gamepad, with visible focus, AA contrast and screen reader semantics | VI | **PASS with a deferral that is recorded, not waived** — keyboard, focus, contrast and screen-reader semantics are required and checked here. Gamepad completability is deferred to the living-room feature, and FR-019 plus SC-001 require the focus model that makes it an adapter rather than a rebuild. Recorded in Complexity Tracking |
| 8 | New data is local, exportable in the backup, and introduces no dependency on a server of our own and no telemetry by default | VII | **PASS** — the feature stores nothing of its own. The five controls write through feature 001's stores, which already carry their backup behaviour. No network call is added beyond cover fetching, which goes through the existing client |
| 9 | Tests are written first; there is a contract test if the extension API changes and a tested migration if the schema changes | VIII, IX | **PASS** — the extension API does not change and no schema changes. Widget tests cover every screen's empty, loading and error states, which is what Principle VIII asks of a UI feature |

**Post-design re-check**: unchanged. The design added two dependencies, both
confined to the app layer and both fenced by an automated check; it added no
capability, no data and no server.

## Phasing

Each phase ends in something visible, because this is the feature whose whole
purpose is to be looked at and argued with.

### Phase 0 — Tokens and the rule that keeps them

Token families as `ThemeExtension`s, the light and dark themes, the contrast
utility, and the source-scanning test that fails the build on a literal
colour, duration, curve or raw pixel. The enforcement lands with the tokens
rather than after them, because a rule added later is a rule applied to a
backlog.

Covers FR-001 to FR-004, SC-002.

### Phase 1 — Ambient theming and its gate

Tint extraction from an image, the contrast gate that accepts or falls back,
interpolation as focus moves, and the treatment switches that let the whole
direction collapse to neutral.

Gate: the same screen renders coherently with every treatment neutral. That
is what makes the direction reversible rather than merely configurable, and
it is checked here rather than asserted (SC-003a).

Covers FR-003a to FR-003c, FR-005, SC-003, SC-003a.

### Phase 2 — The shell, browse, and every state

Routing, the app skeleton, the browse surface with its hero and shelves, the
project image provider from R7, and every empty, loading and error state
drawn from feature 001's catalogue. Still and static: no motion yet.

Covers User Stories 1 and 4, FR-006, FR-006a to FR-006e, FR-022 to FR-025,
SC-008.

The search surface belongs here and was missing from the first draft of this
plan: the feature description named five surfaces and the requirements
carried four. Search runs against one source at a time — feature 001's
contract is per-source, and searching every enabled source at once needs
result grouping, per-source failure and progressive arrival, which is a
different feature rather than a larger version of this one.

### Phase 3 — Motion

The motion factory that requires a role, the tokens it reads, reduced-motion
collapse, shared-element transition from cover to detail, placeholder-shaped
loading, and hover and focus affordances.

Gate: the animation inventory is derived from the code rather than written by
hand, and every entry has a role (SC-005).

Covers User Story 2, FR-010 to FR-016.

### Phase 4 — Detail and chapter list

The title detail view, ambient-tinted, and a chapter list that scrolls as
well at three thousand entries as at ten.

Completes User Story 1.

### Phase 5 — Desktop profile, focus and keyboard

Density profiles, directional focus traversal through intents, keyboard
completability of every flow, and the check that no screen reads a pointer
position to decide focus.

Covers User Story 3, FR-007 to FR-009, FR-017 to FR-021, SC-001.

### Phase 6 — The five controls

The settings surfaces that finally give feature 001's orphaned capabilities a
home: the adult-content switch, per-source enable and disable, source-declared
settings, cache usage and clearing, and the denied-capability log.

Covers User Story 5, FR-026 to FR-030, SC-010.

### Phase 7 — Measurement

Golden images for every screen in both themes at default and largest font
size, the contrast corpus including the awkward covers, and the frame-budget
runs on a physical device.

Covers SC-003, SC-004, SC-006, SC-007, SC-011.

### Phase numbering

`tasks.md` numbers its phases differently because it adds a Setup phase and a
Polish phase with no design-level counterpart. The mapping is below. This
table exists because feature 001 shipped without it, the analysis pass caught
it, and writing it there did not stop me repeating the omission here — so it
belongs in what a plan contains rather than in what someone remembers.

| plan.md | tasks.md |
|---|---|
| — | Phase 1 Setup |
| Phase 0 Tokens | Phase 2 Foundational, T005–T015 |
| Phase 1 Ambient | Phase 2 Foundational, T016–T019 |
| Phase 2 Shell and browse | Phase 2 Foundational T020–T025, then Phase 3 US1 |
| Phase 3 Motion | Phase 4 US2 |
| Phase 4 Detail | Phase 3 US1, T034 and T035 |
| Phase 5 Desktop and focus | Phase 5 US3 |
| Phase 6 The five controls | Phase 7 US5 |
| Phase 7 Measurement | Phase 8 Polish |
| — | Phase 6 US4, which this plan folds into its Phase 2 |

## Project Structure

### Documentation (this feature)

```text
specs/002-design-system-shell/
├── plan.md              # This file
├── spec.md              # Feature specification
├── research.md          # Phase 0 output — twelve decisions, with what was rejected
├── data-model.md        # Phase 1 output — tokens, profiles, view state
├── quickstart.md        # Phase 1 output — how to run it, change a token, add a screen
├── contracts/           # Phase 1 output
│   ├── design-tokens.md         # The token families and their contract with screens
│   ├── motion.md                # Roles, durations, and the reduced-motion rule
│   └── ambient-theming.md       # Derivation, the contrast gate, and the neutral fallback
├── checklists/
│   └── requirements.md
└── tasks.md             # Phase 2 output (/speckit-tasks — NOT created here)
```

### Source Code (repository root)

```text
lib/
├── design/                     # The system. Knows nothing about sources or screens.
│   ├── tokens/                 # ThemeExtension per family: colour, type, spacing,
│   │                           # elevation, radius, motion, density
│   ├── theme/                  # light and dark assembly, treatment switches
│   ├── ambient/                # tint derivation, contrast gate, neutral fallback
│   ├── motion/                 # the role-carrying animation factory
│   └── contrast.dart           # WCAG luminance and ratio, used by all of the above
├── ui/                         # Screens and the widgets they are made of.
│   ├── shell/                  # routing, scaffolding, density profile resolution
│   ├── browse/                 # hero, shelves, cover tiles
│   ├── detail/                 # title detail, chapter list
│   ├── settings/               # the five controls
│   ├── states/                 # empty, loading and error renderers over the catalogue
│   └── image/                  # the ImageProvider that goes through the host client
├── app/                        # composition root, already exists
├── domain/                     # untouched by this feature
├── data/                       # untouched, except that the image provider consumes it
└── engine/                     # untouched

test/
├── unit/                       # token enforcement, contrast, ambient gate, motion inventory
├── widget/                     # every screen, every state
├── golden/                     # one platform's rendering, both themes, two font sizes
└── performance/                # frame timing harness
```

**Structure Decision**: `lib/design/` is separate from `lib/ui/` and depends
on nothing else in the project. That separation is what makes SC-003a
testable at all — the token system can be instantiated with any treatment
configuration and rendered without a screen, a source or a database. The same
architecture test that has kept the domain free of the engine is extended to
keep `lib/design/` free of everything except Flutter, and to keep
`lib/domain/` and `lib/data/` free of Riverpod and widgets.

## Complexity Tracking

| Violation | Why Needed | Simpler Alternative Rejected Because |
|-----------|------------|--------------------------------------|
| Gate 7: gamepad completability is not delivered by this feature | Building three input profiles at once roughly triples the surface area of the feature whose purpose is to be iterated on, and the owner chose to build two | Deferring the focus *model* along with the profile is the alternative, and it is the expensive one: retrofitting directional focus onto screens built around a pointer is a rebuild. So the model ships now and is checked by SC-001, and only the profile waits |
| Two app-layer dependencies, `go_router` and `flutter_riverpod`, in a project that had none | Routing is needed by every screen and deep links are needed later; the domain returns async results that need loading, failure and cancellation semantics in the UI | Hand-rolled navigation and `ChangeNotifier` avoid both dependencies and re-implement caching, scoping and cancellation that are already solved and tested elsewhere. The risk is contained by fencing both to `lib/ui` and `lib/app` with an automated check, so the domain stays framework-free |
| An ambient theming engine, when a fixed palette would do | It is the chosen visual direction, and it is the most structurally invasive of the three considered — which is why it is built first rather than added later | A fixed palette is simpler and would have to be torn out to add ambient theming afterwards. Building the invasive one and allowing it to collapse to neutral (FR-003b) gets both, and SC-003a proves the collapse works |
