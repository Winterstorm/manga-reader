<!--
SYNC IMPACT REPORT
==================
Version change: 1.3.0 → 1.4.0
Bump rationale: MINOR. The default source is named again, this time from a
source that was verified end to end rather than reported. No principle was
added, removed or redefined.

Amendment 1.4.0 (2026-09-11) — WeebCentral, verified rather than reported
  1.2.0 chose ComicK partly because it "reportedly sits behind no
  bot-protection challenge, which also keeps the deferred Phase 4 out of the
  first-launch path". That was tested on 2026-09-11 and is false:

    api.comick.dev/v1.0/search      200, usable JSON
    api.comick.dev/comic/<id>       403, Cloudflare interstitial
    api.comick.dev/comic/<id>/...   403, Cloudflare interstitial
    api.comick.dev/chapter/...      403, Cloudflare interstitial

  Confirmed after a cooldown and with browser headers, so it is a standing
  challenge rather than rate limiting. ComicK can therefore list titles and
  cannot open one. A default source a reader cannot read from is not a
  default source, and resolving the challenge needs exactly the Phase 4
  flow that choosing ComicK was meant to avoid.

  What changed: the default source becomes **WeebCentral**, verified end to
  end from this network on the same day — search, series page, full chapter
  list and a chapter's page images, all reachable with the app's own
  User-Agent and no challenge.

  What was traded away: it is an HTML site rather than a JSON API, so the
  source is a scraper and will break when the site is redesigned. That cost
  is accepted for two reasons. It is *visible* — a scraper that breaks
  reports an unusable response, where a silently changed JSON field is
  wrong data that looks right. And the site emits an explicit "no results"
  notice, which lets the source tell an empty search from a page it no
  longer understands; without that distinction a redesign becomes a source
  that quietly has no titles forever.

  The larger change: the default source is now **an extension**, not Dart.
  It is written in JavaScript, sandboxed, rate limited and loaded by the
  package loader exactly like one a reader installs. Settled decision 5 is
  met by a package that ships in the binary rather than by privileged code.
  This is deliberate and load-bearing: until now the engine, the sandbox,
  the host API and the loader had one consumer between them, a synthetic
  test fixture, and nothing in production exercised any of it. Now a bug in
  any of them takes the default source down first, where it cannot be
  ignored.

Version change: 1.2.0 → 1.3.0
Bump rationale: MINOR. The embedded source is removed and not replaced, so a
settled decision is now unmet in code. No principle was added, removed or
redefined.

Amendment 1.3.0 (2026-09-11) — the embedded source is removed, and the
question 1.2.0 left open is answered
  1.2.0 ended by asking whoever read it next to test whether the previous
  source was blocked by a resolver rather than removed from the internet,
  before amending a third time. That was tested on 2026-09-11 from the
  development network:

    api.mangadex.org   does not resolve
    api.mangadex.dev   does not resolve
    weebcentral.com    answers
    mangapark.net      answers
    comick.io          answers
    api.comick.dev     answers, with usable JSON
    api.comick.dev     does not resolve

  So it is not a blanket block on manga hosts: other sources are reachable
  from exactly the network MangaDex is not. 1.1.0's premise was sound, and
  1.2.0's accepted risk — that ComicK's reachability was unverified — is
  now discharged in ComicK's favour. One correction: the host named in
  1.2.0, `api.comick.dev`, no longer resolves. The API lives at
  `api.comick.dev`.

  What changed: `MangaDexSource`, its fixtures and its tests were removed
  from the repository on the user's instruction, and nothing replaced them.
  `SourceRegistry` now tolerates having no embedded source and the app
  renders an honest empty state.
  What this costs, stated rather than buried: **settled decision 5 — a
  default source embedded and active from first launch — is unmet in code
  until ComicK is written.** A fresh install currently browses nothing.
  That is a regression against Principle III accepted deliberately and for
  a bounded time, not an oversight, and it is the reason T024b is now the
  highest-value task in the project.
  Also recorded: the MangaDex fixtures were never captures. They were
  authored from published documentation because the host never resolved,
  which means the contract tests passed against a description of the API
  rather than the API. ComicK's fixtures must be captured.

Amendment 1.2.0 (2026-09-10) — default source, second attempt
  Motivating information: 1.1.0 chose MangaPlus for survivability and paid
  for it with everything else — no public documentation, Protocol Buffers,
  one publisher's catalogue, and only part of each series readable. Weighed
  against the actual product, which exists to replace a reader whose whole
  value is catalogue breadth, that price was too high. ComicK offers a JSON
  interface, aggregates many scanlation groups, and reportedly sits behind no
  bot-protection challenge, which also keeps the deferred Phase 4 out of the
  first-launch path.
  What was traded away: first-party legitimacy. MangaPlus could not be taken
  down; ComicK can, exactly as MangaDex was. This amendment accepts
  takedown exposure in exchange for the app being worth opening.
  Recorded as an accepted risk, not an oversight: ComicK's reachability has
  not been verified from any network available while writing this. The
  hypothesis that the previous source was blocked by a resolver rather than
  removed from the internet was raised twice and left untested, and if it is
  correct then this amendment and the previous one were both premature.
  Whoever reads this next should test it before amending a third time.

Amendment 1.1.0 (2026-09-10) — default source
  Motivating information: MangaDex stopped being reachable from two
  independent networks, after a DMCA wave in which roughly 7,000 titles were
  removed and site management moved to a different operator. A default source
  that cannot be reached cannot satisfy FR-028 or Principle III, and no code
  change fixes that.
  What changed: the default source becomes MangaPlus, Shueisha's official
  service.
  What was traded away, stated rather than buried: MangaPlus has no public
  API documentation and no published rate limits, and it speaks Protocol
  Buffers rather than JSON. The old criterion selected for *predictability*;
  the new one selects for *survival*, because an official first-party service
  does not get taken down. Catalogue breadth is materially worse.
  Consequence accepted: the built-in source will decode a wire format no
  extension can, since the host API offers only HTML and JSON (FR-014). This
  is permitted because a decoder is not a capability — it opens no new I/O,
  reaches no new data, and leaves the sandbox boundary exactly where it was.
  Widening the host API to protobuf is explicitly NOT implied.

History:

  1.0.1 (2026-09-10) — PATCH. Editorial only: the whole document was
  translated from Spanish to English to comply with the project-wide
  English-only rule for all artifacts. No normative meaning changed.
  1.0.0 (2026-09-10) — MAJOR initial ratification. Nine founding principles and
  three normative sections defined.
    [PRINCIPLE_1] → I. Portable extensions with a strict sandbox
    [PRINCIPLE_2] → II. The domain is runtime-agnostic
    [PRINCIPLE_3] → III. Usable with zero configuration
    [PRINCIPLE_4] → IV. The reader is the product
    [PRINCIPLE_5] → V. Visual excellence on a measurable budget
    (added on top of the 5-principle template)
                    VI. Input parity and accessibility
                    VII. Local-first and data sovereignty
                    VIII. Test-first for domain, engine and critical flows
                    IX. Versioned contracts and reversible migrations
    [SECTION_2] → Technical Constraints
    [SECTION_3] → Development Workflow and Quality Gates
    Governance → completed

Sections removed: none.

Dependent templates and artifacts:
  ✅ .specify/templates/plan-template.md — nine concrete Constitution Check
     gates, translated to English in this change
  ✅ .specify/templates/spec-template.md — mandatory empty-state/fallback and
     non-functional budget sections, translated to English in this change
  ✅ .specify/templates/tasks-template.md — task categories aligned with
     principles V, VI, VIII and IX, translated to English in this change
  ✅ CLAUDE.md — translated to English; records the English-only convention
  ⚠ README.md — pending: the repository still has no README

Deferred TODOs:
  TODO(PROJECT_NAME): "MangaReader" is a working title. When the final name is
  chosen, replace it here and bump PATCH.
  TODO(PERF_BUDGETS): the numbers in Principles IV and V are reasoned initial
  targets, not measured ones. They MUST be validated against a real low-end
  Android device and adjusted with a MINOR bump before the first public release.
-->

# MangaReader Constitution

A cross-platform manga and comics reader built in Flutter on top of a portable,
user-manageable extension ecosystem of our own.

This document defines non-negotiable constraints. When a design decision, a plan
or a task conflicts with a principle stated here, the principle wins; the only
alternative is to amend the constitution explicitly as described in the
*Governance* section.

The words MUST, MUST NOT, SHOULD and MAY are used as defined in RFC 2119.

## Core Principles

### I. Portable extensions with a strict sandbox (NON-NEGOTIABLE)

Content sources are distributed as portable interpreted packages (JavaScript on
an embedded engine such as QuickJS), never as per-platform native binaries.

- The project MUST NOT load, link or execute extensions packaged as Android APKs
  (Tachiyomi / Mihon / Keiyoushi). That is Dalvik bytecode: adopting it would
  irreversibly drop iOS, macOS, Windows and Linux from scope.
- The project MUST adopt the Keiyoushi repository *model*: a remote JSON index,
  extensions versioned per source, and a full install / update / uninstall /
  per-extension settings cycle driven from inside the application. The user MUST
  be able to add and remove repositories without recompiling or leaving the app.
- All extension I/O MUST go through an explicit, auditable host API: HTTP with
  host-enforced rate limiting, preference storage scoped to the extension, and
  HTML/JSON parsing utilities. An extension MUST NOT have access to the file
  system, to the library database, to tracker credentials, or to any device
  capability not mediated by that API.
- A crash, an infinite loop or a malicious package MUST stay contained: it runs
  under a timeout and a memory ceiling, and its failure MUST NOT bring the app
  down or corrupt user data.

Rationale: the extension format is the most irreversible decision in the project
and its largest attack surface. It executes third-party code that the user
installs from an arbitrary URL.

### II. The domain is runtime-agnostic

There is a domain interface (`SourceRepository` and its associated models) that
expresses source operations — search, list popular, fetch details, list
chapters, fetch pages — with no reference whatsoever to the extension engine.

- The UI and domain layers MUST NOT import, mention or depend on the JS engine,
  its types, or its errors.
- Every source engine MUST be an interchangeable implementation behind that
  interface. It MUST be possible to replace the engine, or add a second backend,
  without touching a single screen.
- The domain MUST be testable with fake implementations, with no JS engine and
  no network.

Rationale: the extension engine is the piece most likely to be replaced over the
life of the project. Coupling the UI to it turns that replacement into a rewrite.

### III. Usable with zero configuration (NON-NEGOTIABLE)

The app MUST be useful on first launch, without the user knowing what an
extension or a repository is.

- At least one working default source MUST be embedded in the binary and active
  from first launch.
- At least one extension repository MUST ship preconfigured.
- Extension management is an advanced capability; it MUST NOT be an entry
  requirement, and MUST NOT appear as a mandatory onboarding step.
- No dead-end empty states: every empty screen, every network error and every
  broken source MUST offer at least one concrete action that puts the user back
  on a useful path, worded without technical jargon.
- Every user-facing feature spec MUST explicitly describe its empty state, its
  error state and its fallback.

Rationale: Mihon's real barrier is not its reader, it is the cold start with
nothing configured. This is the product's declared differentiator, which is why
it is a principle and not later polish.

### IV. The reader is the product

Reader performance is a hard functional requirement, not a later optimization.
Initial budgets:

- Page turn over already-preloaded content: no dropped frames. p99 frame build
  and raster below the device's refresh budget (16.6 ms at 60 Hz, 8.3 ms at
  120 Hz). The reader MUST honour high refresh rates where they exist.
- First page of a chapter from tap, on a normal network: p95 < 1500 ms.
- Minimum preload of 3 pages forward and 1 backward, cancellable on chapter
  change.
- An explicitly configured and verified ceiling for the decoded image cache;
  pages MUST be decoded at presentation resolution, never at full native
  resolution.
- Cold start to interactive library: p95 < 2000 ms.
- Reading progress MUST persist such that an abrupt process kill loses no more
  than one page.

Any measured regression against these budgets MUST block delivery of the feature
that caused it.

Rationale: the user spends 95% of their time in the reader. Jank there destroys
the perception of quality that the entire rest of the project is chasing.

### V. Visual excellence on a measurable budget

Visual quality is an explicit, verifiable requirement, not decoration.

- There is a single design system — colour, typography, spacing, elevation,
  animation curve and duration tokens — and every screen MUST consume it. Magic
  colour, size or duration values MUST NOT appear in UI code.
- Ambient theming: a detail view's palette SHOULD be derived from the cover's
  dominant colour, always passing through a contrast check that MUST satisfy
  Principle VI.
- Every transition MUST have a purpose: communicating hierarchy, origin or
  continuity. Animation without semantic function MUST NOT be added.
- Density and target sizes MUST adapt to the platform and the viewing distance:
  touch up close, desktop with mouse and keyboard, and living room with a
  gamepad.
- Composition draws on Steam Big Picture — hero, horizontal shelves, a curated
  storefront feel, explicit focus — adapted, never copied. Big Picture's
  language is designed for a controller at three metres; transplanting it
  literally to a phone at thirty centimetres MUST NOT be done.
- Visual experimentation is part of the process and is allowed: exploratory
  prototypes MAY bypass the design system, but MUST NOT reach the main branch
  without having been brought back into it.

Rationale: "aesthetic" without verifiable criteria degrades into arbitrary taste
and visual debt. Tokens and budgets make the ambition auditable.

### VI. Input parity and accessibility

- Every flow completable with a finger MUST be completable with a keyboard and
  with a gamepad, with a coherent focus order and a visible focus indicator.
- Minimum WCAG AA contrast (4.5:1 for body text, 3:1 for large text and for
  focus indicators) MUST hold in every theme, including the ambient theming of
  Principle V.
- Touch targets of at least 44 logical pixels on mobile.
- Every image and every control MUST expose semantics usable by a screen reader;
  icon-only controls MUST carry a label.
- System font scaling MUST be honoured without breaking layout.

Rationale: keyboard and gamepad parity is not only accessibility, it is a
product requirement that follows from having desktop and TV in scope. Both needs
are met by the same work.

### VII. Local-first and data sovereignty

- Library, reading progress, categories, settings and downloads are first-class
  local data. The app MUST work fully over already-downloaded content, with no
  network and no server operated by the project.
- The project MUST NOT depend on a service operated by us for any core feature.
- Full backup export and import MUST exist, in a documented and readable format,
  with which the user can migrate devices or leave the app.
- Telemetry: off by default. Any collection MUST be explicitly opt-in, MUST
  explain in plain language what is sent, and MUST NOT include titles read,
  sources used, or any stable user identifier.
- Tracker and source credentials MUST be stored in the platform's secure store,
  never in plaintext preferences, and MUST NOT be reachable by extensions.

### VIII. Test-first for domain, engine and critical flows (NON-NEGOTIABLE)

- All domain logic and the entire extension engine MUST be developed by writing
  the failing test first.
- The extension API contract MUST have a contract test suite, plus a synthetic
  reference extension to exercise it without touching the network.
- These four flows MUST have a green integration test at all times: add a
  repository and install an extension; search for and open a title; read a
  chapter end to end while preserving progress; download a chapter and read it
  in airplane mode.
- Tests MUST NOT depend on the network or on real sources: recorded responses
  are used.
- Widget tests cover the empty, loading and error states of every screen,
  because that is exactly what Principle III demands.

Rationale: in a long-lived project maintained by few people, the test suite is
the only thing that makes fearless refactoring possible, and source parsers
break constantly for external reasons.

### IX. Versioned contracts and reversible migrations

- The API exposed to extensions MUST be versioned with semver. A breaking change
  MUST bump MAJOR, and the host MUST reject, with a clear message, extensions
  whose required version it does not support.
- The local database schema MUST have versioned migrations, tested forward
  against real data from the previous version. A migration that could lose user
  data MUST NOT ship without a prior automatic backup.
- The backup format MUST be versioned and MUST be able to read earlier versions.

## Technical Constraints

**Stack**: Flutter and Dart, stable channel. Extension engine: embedded,
interpreted JavaScript. Embedded local persistence with versioned migrations. No
backend of our own (Principle VII).

**Target platforms**: Android and iOS as primary; macOS, Windows and Linux as a
declared target. No architectural decision MAY exclude a Flutter platform
without amending this constitution.

**Distribution**: outside the official stores. APK sideloading, our own F-Droid
repository, and signed desktop artifacts produced by CI from day one. The
project MUST NOT assume App Store or Play Store approval, nor condition product
decisions on their policies.

**Network citizenship**: rate limiting enforced by the host and not delegated to
the extension; an identifiable User-Agent; respect for `Retry-After` and for
each API's published limits; response caching to avoid repeating requests.
Aggressive or unbounded parallel scraping MUST NOT be implemented.

**Default source**: WeebCentral, chosen because every call the app needs was
verified reachable end to end — search, series, chapter list and page images
— with the app's own User-Agent and no challenge in front of any of it.
ComicK was chosen before it and rejected after testing: it answers listings
and returns a Cloudflare interstitial for every detail and chapter endpoint,
so it can list titles and cannot open one.

The default source MUST ship as an ordinary extension package inside the
binary, not as privileged code. It is sandboxed, rate limited and loaded by
the same loader as one a reader installs. This is not tidiness: it means the
extension format is proved by the app's own default, and a defect in the
engine, the sandbox, the host API or the loader takes that default down
first, where nobody can ignore it.

What this costs, stated rather than buried: WeebCentral is an HTML site, so
the source is a scraper and a redesign will break it. That is accepted
because the breakage is *visible* — a scraper that no longer recognises a
page reports an unusable response, where a silently renamed JSON field is
wrong data that looks right — and because the site emits an explicit
"no results" notice, which lets the source tell an empty search from a page
it no longer understands. Without that distinction a redesign becomes a
source that quietly has no titles, forever, with nothing to report. The host
MUST impose conservative rate limits of its own, because the site publishes
none. Takedown exposure is accepted deliberately: a default source that
survives but nobody wants to open fails Principle III just as completely as
one that is gone.

Selecting a default source MUST weigh three things together — reachability,
takedown exposure, and whether the catalogue makes the app worth opening —
and reachability MUST be verified for **every call the app makes**, not for
the service in general. Optimising any one of them alone has now produced a
wrong answer three times, and the third time the service was reachable: it
was reachable for listings and challenged for everything else.

The default source's obligation is bounded: satisfy Principle III, and
nothing more. Breadth beyond it is the extension ecosystem's job, which is
what Principle I exists to make possible.

A built-in source MAY decode a wire format the host API does not offer to
extensions. A decoder is not a capability: it opens no I/O, reaches no data
and moves no part of the sandbox boundary. This MUST NOT be read as licence
to widen the host API surface (FR-014) without an amendment.

## Development Workflow and Quality Gates

Development follows Spec-Driven Development with spec-kit. The order is
`/speckit-specify` → `/speckit-clarify` → `/speckit-plan` → `/speckit-tasks` →
`/speckit-implement`, and no feature is implemented without a written spec and
plan.

Mandatory gates before a feature is considered delivered:

1. The spec declares its empty state, error state and fallback (Principle III).
2. The spec declares its non-functional budgets when it touches the reader
   (Principle IV).
3. Tests were written first and the full suite is green (Principle VIII).
4. The UI consumes design system tokens exclusively (Principle V).
5. The flow is completable with keyboard and gamepad, and meets contrast
   (Principle VI).
6. No new capability was exposed to extensions without going through the host
   API and without a contract test (Principles I and IX).
7. If the schema changed, there is a tested migration (Principle IX).

Deviations MUST be recorded in the plan's *Complexity Tracking* table, together
with the simpler alternative that was rejected and why. A deviation without a
written justification blocks delivery.

## Governance

This constitution supersedes any other practice, preference or convention in the
project.

**Amendments**: every modification MUST be made through `/speckit-constitution`,
MUST be recorded in the Sync Impact Report at the top of this file, and MUST be
propagated to dependent templates in the same change. An amendment that alters a
principle marked NON-NEGOTIABLE MUST justify in writing what new information
motivates it.

**Versioning**: semver over this document.
- MAJOR: a principle is removed or redefined incompatibly.
- MINOR: a principle or section is added, or guidance is materially expanded.
- PATCH: clarifications, wording, typo fixes with no semantic change.

**Language**: this constitution, all specs, plans, task lists, code,
identifiers, file names, comments, commit messages and configuration files MUST
be written in English, regardless of the language used in conversation. This
keeps every project artifact readable by contributors and tooling that do not
share the maintainer's language.

**Compliance review**: every plan MUST pass the *Constitution Check* before the
research phase and pass it again after design. Every code review MUST verify the
seven gates in the previous section.

**Development-time guidance**: `CLAUDE.md` at the repository root holds the
operational context and the concrete conventions; it derives from this document
and MUST NOT contradict it.

**Version**: 1.4.0 | **Ratified**: 2026-09-10 | **Last Amended**: 2026-09-11
