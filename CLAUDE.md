# MangaReader — Agent Context

> Working title. The **final name is still undecided**, and it has to be settled
> before generating the Flutter project: it determines the Android package id,
> the Apple bundle id and the constitution's title.

A manga and comics reader in Flutter, fully cross-platform, with an extension
ecosystem of our own. The user comes from Tachiyomi and uses Mihon daily: they
want that functionality with a far better visual and usability experience.

## Authority

`.specify/memory/constitution.md` (v1.0.1, ratified 2026-09-10) is the source of
truth. Nine principles; three NON-NEGOTIABLE (I, III, VIII). This file derives
from it and **cannot contradict it**. On conflict, the constitution wins.

## Settled decisions — do not reopen without amending the constitution

1. **Portable extensions in JavaScript** on an embedded engine (QuickJS via
   `flutter_qjs` or equivalent). **Never APKs** from Tachiyomi/Mihon/Keiyoushi:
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
5. **Cold start solved**: MangaDex embedded and active from first launch, plus a
   preconfigured repository. Managing extensions is advanced, never mandatory.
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
/speckit-constitution  → done (v1.0.1)
/speckit-specify       → next
/speckit-clarify       → recommended before plan
/speckit-plan
/speckit-tasks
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
- [ ] Final product name
- [ ] Flutter project generated (`flutter create`) — **does not exist yet**
- [ ] First spec

**Recommended next step**: `/speckit-specify` on the **extension engine and the
source API contract**. Reason: it is Principle I, it is the most irreversible
decision, and if it goes wrong it invalidates everything built on top. The UI
aesthetic will be iterated dozens of times and that is better done on a source
layer that already returns real data, not on mocks.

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
