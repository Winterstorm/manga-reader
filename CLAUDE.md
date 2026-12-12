# MangaReader — Agent Context

> Working title. The **final name is still undecided**, and it has to be settled
> before generating the Flutter project: it determines the Android package id,
> the Apple bundle id and the constitution's title.

A manga and comics reader in Flutter, fully cross-platform, with an extension
ecosystem of our own. The user comes from Tachiyomi and uses Mihon daily: they
want that functionality with a far better visual and usability experience.

## Authority

`.specify/memory/constitution.md` (v1.2.0, ratified 2026-09-10) is the source of
truth. Nine principles; three NON-NEGOTIABLE (I, III, VIII). This file derives
from it and **cannot contradict it**. On conflict, the constitution wins.

## Settled decisions — do not reopen without amending the constitution

1. **Portable extensions in JavaScript** on an embedded engine: a
   project-owned Dart FFI binding to QuickJS (quickjs-ng), built from source
   for all five platforms. `flutter_qjs` was the original candidate and is
   **out** — last published four years ago; `flutter_js` is out because it uses
   JavaScriptCore on Apple platforms, which has no public memory-limit API and
   so cannot satisfy the per-call memory ceiling that Principle I requires. See
   `specs/001-extension-engine-contract/research.md` R1. **Never APKs** from
   Tachiyomi/Mihon/Keiyoushi:
   that is Dalvik bytecode and would irreversibly drop iOS, macOS, Windows and
   Linux. We adopt Keiyoushi's repository *model* (remote JSON index, extensions
   versioned per source, install/update/uninstall/configure from inside the
   app), not its binary format.
2. **Strict sandbox**: all extension I/O goes through an explicit host API (HTTP
   with host-enforced rate limiting, preferences scoped to the extension,
   HTML/JSON parsing). No file system, library or credential access. Timeout and
   memory ceiling per execution.
3. **Runtime-agnostic domain**: a `SourceRepository` interface; neither the UI
   nor the domain knows about the JS engine.
4. **Online with downloads for offline reading.** Library, progress and
   downloads are first-class local data, exportable. No backend of our own.
5. **Cold start solved**: a default source embedded and active from first
   launch, plus a preconfigured repository. Managing extensions is advanced,
   never mandatory. The default is **ComicK** since constitution v1.2.0. MangaDex stopped
   answering; MangaPlus was tried in v1.1.0 and abandoned, because buying
   survivability with the entire catalogue is a bad trade for a reader.
   Reachability is still unverified — see the amendment.
6. **Distribution outside the stores**: APK sideloading, our own F-Droid
   repository, signed desktop binaries from CI. Neither Play Store nor App Store
   is assumed.
7. **Layout inspiration: Steam Big Picture** — hero, horizontal shelves, curated
   storefront, explicit focus. **Adapted, never copied**: its language is meant
   for a controller at 3 m, not a phone at 30 cm. It does apply literally on a
   TV/desktop target driven with a gamepad.

Rejected and why: a Kotlin host loading Keiyoushi APKs (Android-only, kills
cross-platform); a Suwayomi-Server client (requires a running server, breaks
offline use on the move).

## Methodology

Spec-Driven Development with GitHub Spec Kit. Mandatory order:

```
/speckit-constitution  → done (v1.2.0, twice amended: default source)
/speckit-specify       → done (001-extension-engine-contract)
/speckit-clarify       → done (5 questions resolved)
/speckit-plan          → done for 001 and 002
/speckit-tasks         → next (002)
/speckit-implement
```

Optional quality steps: `/speckit-checklist` (after plan), `/speckit-analyze`
(after tasks). No feature is implemented without a written spec and plan.

The templates in `.specify/templates/` are already aligned with the constitution:
- `plan-template.md` carries the **nine gates** of the Constitution Check.
- `spec-template.md` requires filling in **Empty States/Errors/Fallbacks** and
  **Non-Functional Budgets**.
- `tasks-template.md`: tests are **not optional** (Principle VIII), and it
  defines the `[TEST] [CONTRACT] [MIGRATION] [DESIGN] [A11Y] [EMPTY] [PERF]`
  labels.

## Current status

- [x] Git repo initialized, spec-kit installed (`--ai claude`)
- [x] Constitution v1.0.0 ratified and propagated to the 3 templates
- [x] `.gitignore` for cross-platform Flutter
- [x] Constitution and templates translated to English (v1.0.1)
- [x] Feature 001 implemented: the engine, sandbox, host API, package loader and
      source contract. What remains is Phase 4 (sessions and sign-in) plus a
      measurement on real low-end hardware
- [x] Feature 002 implemented: 84 of 85 tasks. The one open task needs real
      covers for the ambient contrast corpus, which needs a reachable source
- [x] **The app runs on Android and on an iPhone**, browsing, searching and
      listing chapters from WeebCentral — a JavaScript extension shipped inside
      the binary, sandboxed and rate limited like any other
- [x] Feature 003 in progress: a chapter opens and is read, right to left by
      default, paged or continuous, with zoom, keyboard and three tap zones.
      Reading position survives a kill, the chapter list says what has been
      read, and a title offers to continue. Verified on a physical iPhone.
      US3 onwards (chapter boundaries, per-title settings, failures) is next
- [x] **Fixed defect**: on the iPhone, opening a title or chapter reported
      `UnusableResponse`. The cause was QuickJS measuring its stack ceiling
      from the thread where the runtime was created; a Dart isolate hops
      between OS threads, so a call on a lower stack was refused as
      "Maximum call stack size exceeded". Every native entry point now
      re-anchors with `JS_UpdateStackTop`
      (`test/unit/engine_stack_top_test.dart`). Verified on the iPhone.
      A separate race, which reported network failures as unreadable
      responses, was fixed along the way
- [x] Feature 004 implemented on branch `004-aurora-bento-browse`: Browse
      opens with a Bento highlights block (featured title, the number one,
      Just updated, Continue reading) and shelves that do not repeat it; an
      Aurora backdrop from the featured cover, gated for contrast, with its
      own switch in Appearance. Schema v4, backup v3. Open: frame timing on
      a real device, and a look on the iPhone and the emulator
- [x] Feature 004, User Story 4: the **Aurora UI** direction — a fixed
      brand palette in light and dark, a pastel backdrop, cards with tinted
      shadows, the brand gradient on Continue reading and on a title's
      primary action, worded colour tags, Plus Jakarta Sans for display.
      Cover-derived tint is at its neutral value, still addressable. Every
      golden was regenerated under it, which also retired the 24 that had
      drifted
- [x] Spec 002 written and planned — design system and application shell,
      visual direction chosen (ambient theming) and required to stay
      reversible
- [x] Spec 001 written, clarified and planned — extension engine and source
      API contract, phased, with Phase 4 (sessions and sign-in) deferred until
      the design system exists
- [ ] Reverse-DNS organisation prefix for `flutter create` — blocks Phase 1
- [ ] Final product name — blocks distribution, not development
- [ ] Flutter project generated (`flutter create`) — **does not exist yet**

**Recommended next step**: `/speckit-tasks` for feature 001. The plan's Phase 0
is a throwaway engine spike with measured exit criteria; if it fails, the engine
decision reopens before anything is built on top of it.

## Verified environment (2026-09-10)

| Tool | Version |
|---|---|
| Flutter | 3.41.7 stable (Dart 3.11.5) |
| JDK | 21.0.11 (JBR) |
| Android SDK | present at `~/Library/Android/sdk` |
| git | 2.50.1 |
| specify (spec-kit) | installed at `~/.local/bin/specify` |

`gh` is **not** installed (spec-kit does not need it; `/speckit-taskstoissues`
would). Flutter has a pending update.

## Conventions

- **Everything written into the repository is in English**: constitution, specs,
  plans, task lists, code, identifiers, file names, comments, commit messages,
  configuration files and documentation. This holds regardless of the language
  used in conversation — conversation may be in Spanish, artifacts never are.
- Principle IV budgets (p95 < 1500 ms first page, cold start < 2000 ms, preload
  3+1, frame budget per refresh rate) are **reasoned targets, not measured
  ones**. Validate against a real low-end Android device before the first
  release and adjust with a MINOR bump.
- No magic colour, size or duration values in the UI: everything comes from
  design system tokens (Principle V).
- Tests never touch the network or real sources: recorded responses only.

## Active Technologies
- Dart 3.11.5 / Flutter 3.41.7 (stable) + project-owned FFI binding to QuickJS (quickjs-ng), built from source; `drift` for local persistence and versioned migrations; `dio` for HTTP with a host-enforced interceptor chain; `package:html` for host-side HTML parsing; `webview_flutter` and platform equivalents for Phase 4 only (001-extension-engine-contract)
- SQLite via Drift, with generated per-version schema snapshots and forward migration tests; filesystem for the image cache (001-extension-engine-contract)
- Dart 3.11.5 / Flutter 3.41.7 (stable) + `go_router` 18 for routing; `flutter_riverpod` 3 in the app layer only; everything else from the SDK — `ThemeExtension` for tokens, `ColorScheme.fromImageProvider` for tint extraction, `Hero` for shared-element transitions, `FocusTraversalPolicy` and `Shortcuts`/`Actions` for directional focus, `MediaQuery.disableAnimationsOf` for reduced motion (002-design-system-shell)
- none of its own. The five controls write through feature 001's existing stores (002-design-system-shell)
- Dart 3.11.5 / Flutter 3.41.7 (stable) + nothing new. `PageView`, `InteractiveViewer`, (003-chapter-reader)
- SQLite via drift, schema v2 → **v3**, with a forward migration (003-chapter-reader)
- Dart 3.11.5 / Flutter 3.41.7 (stable) + nothing new. `CustomPainter` and `RadialGradient` for (004-aurora-bento-browse)
- SQLite via drift, schema v3 → **v4**: one new table (004-aurora-bento-browse)

## Recent Changes
- 001-extension-engine-contract: Added Dart 3.11.5 / Flutter 3.41.7 (stable) + project-owned FFI binding to QuickJS (quickjs-ng), built from source; `drift` for local persistence and versioned migrations; `dio` for HTTP with a host-enforced interceptor chain; `package:html` for host-side HTML parsing; `webview_flutter` and platform equivalents for Phase 4 only
