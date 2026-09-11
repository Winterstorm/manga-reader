# Feature Specification: Extension Engine and Source API Contract

**Feature Branch**: `001-extension-engine-contract`  
**Created**: 2026-09-10  
**Status**: Draft  
**Input**: User description: "Extension engine and source API contract. Define the portable JavaScript extension runtime, its sandbox boundary, the host API surface an extension may call (HTTP with host-enforced rate limiting, extension-scoped preferences, HTML/JSON parsing), the extension package format and manifest, the versioned contract between host and extension, and the runtime-agnostic SourceRepository domain interface the app consumes. Include the embedded MangaDex default source required by Principle III. Out of scope: repository browsing and extension install/update UI, library, reader, and downloads."

## Clarifications

### Session 2026-09-10

- Q: When an extension update changes or drops a source identifier that saved data already references, what happens? → A: Identifiers are immutable, and a manifest may declare an explicit old→new alias map the host applies once to migrate saved references; anything not aliased leaves its references orphaned but preserved.
- Q: What does this layer contribute to the backup export? → A: Installed package references (identifier, version, originating repository), which sources are enabled, and all source preferences. Sessions and credentials are excluded and must be re-established after a restore.
- Q: How are source responses cached? → A: On disk, all response kinds, with expiry by kind (listings and searches in minutes, details and chapter lists in hours, covers indefinitely), user-clearable, excluded from the backup, and served offline marked as possibly out of date.
- Q: What are the default concurrency and rate limits? → A: Per source and per request kind. Metadata defaults to 2 in flight and 1 per second; page images get a wider lane defaulting to 6 in flight. A source may declare its own, clamped by a host ceiling it cannot exceed.
- Q: What does the app do with a source's adult-content declaration? → A: Adult sources are hidden by default behind a single setting, never asked about during onboarding, with no repeated warnings once enabled. Individual results from non-adult sources are not filtered.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Read from a working source on first launch (Priority: P1)

Someone installs the app and opens it for the first time. Without knowing what an
extension or a repository is, they search for a title, open it, see its chapters
and read one. The content comes from the source that ships inside the app.

**Why this priority**: it is the only story that delivers standalone value to a
reader, and it exercises the whole source contract — browse, search, details,
chapters, pages — end to end against a real service. Principle III makes it
mandatory independently of everything else.

**Independent Test**: fresh install, no configuration; complete browse → search →
title → chapter list → page retrieval without opening a single settings screen.

**Acceptance Scenarios**:

1. **Given** a fresh install with no extensions installed and no repositories added, **When** the user opens the browse view, **Then** a popular listing from the built-in source is returned.
2. **Given** the browse view, **When** the user enters a search query, **Then** matching results from the built-in source are returned with title, cover and source attribution.
3. **Given** a search result, **When** the user opens it, **Then** its details (description, status, authors, tags, cover) and its chapter list are returned.
4. **Given** a chapter, **When** the user opens it, **Then** the page image references for that chapter are returned in reading order.
5. **Given** a listing longer than one page of results, **When** the user reaches the end of the loaded results, **Then** the next page is requested and appended without losing the current position.

---

### User Story 2 - A third-party source behaves exactly like the built-in one (Priority: P2)

An extension author writes a source as a portable package against the documented
host API. Once loaded, the app treats it identically to the built-in source: same
operations, same result shapes, same error handling. No application code knows
which one it is talking to.

**Why this priority**: this is the entire reason the engine exists. Without it the
built-in source would not need an engine at all. It is also the point at which
Principle II is either satisfied or permanently lost.

**Independent Test**: load a synthetic reference extension packaged like a real
one and run against it the identical contract test suite that the built-in source
passes, with recorded responses and no network.

**Acceptance Scenarios**:

1. **Given** a valid extension package, **When** it is loaded, **Then** each source it declares becomes selectable, carrying its name, language and icon.
2. **Given** a loaded extension source, **When** any contract operation is invoked, **Then** the returned data conforms to the same shapes and constraints as the built-in source's.
3. **Given** an extension source that declares its own settings, **When** those settings are read or written, **Then** the values persist scoped to that source and are invisible to every other extension.
4. **Given** both a built-in and an extension source are available, **When** domain code invokes a source operation, **Then** it does so through a single interface with no branch on the source's origin and no reference to the execution engine.
5. **Given** a loaded extension, **When** it is unloaded, **Then** its sources disappear, its in-flight work is cancelled, and its stored preferences survive for a later reload.
6. **Given** a package declaring several sources, **When** the user disables one of them, **Then** that source stops appearing while the package's other sources keep working normally.

---

### User Story 3 - A broken or hostile extension cannot damage the app (Priority: P3)

A package that loops forever, allocates without bound, returns garbage, or
deliberately reaches for data it should not have, is contained. The person using
the app sees a clear message about that one source, and everything else keeps
working.

**Why this priority**: Principle I is NON-NEGOTIABLE and this is the story that
proves it. The app executes third-party code fetched from a URL the user typed;
containment is not a hardening pass, it is the feature.

**Independent Test**: a suite of deliberately hostile synthetic extensions, one
per failure mode, run without network; assert the app process survives, user data
is unchanged, and every other source still answers.

**Acceptance Scenarios**:

1. **Given** an extension whose operation never returns, **When** the per-call timeout elapses, **Then** the call is terminated, a source error is surfaced, and the app remains responsive.
2. **Given** an extension that allocates beyond its memory ceiling, **When** the ceiling is reached, **Then** execution is aborted and the rest of the app is unaffected.
3. **Given** an extension that throws or returns malformed data, **When** the result is validated, **Then** it is rejected as a source error rather than propagated into the app's data.
4. **Given** an extension that attempts to reach the file system, the library data, stored credentials, or another extension's preferences, **When** the attempt is made, **Then** it fails, returns nothing usable, and the attempt is recorded in a log the user can inspect.
5. **Given** an extension fails mid-chapter, **When** the failure surfaces, **Then** reading progress already recorded is intact and the user is offered a retry or another source.
6. **Given** one extension is failing repeatedly, **When** other sources are used, **Then** their latency and success rate are unaffected.

---

### User Story 4 - Version incompatibility is refused in plain language (Priority: P4)

An extension built against a newer or incompatible version of the host API does
not half-work. It is refused at load time with a message that says what happened
and what to do about it.

**Why this priority**: Principle IX. The cost of getting this wrong is not felt at
launch, it is felt at the first breaking change, when silent partial failures
would be attributed to the sources rather than to the host.

**Independent Test**: manifests declaring versions above, below and equal to the
host's supported range, plus malformed manifests, loaded offline.

**Acceptance Scenarios**:

1. **Given** an extension requiring a host API MAJOR version the host does not implement, **When** it is loaded, **Then** loading is refused, no source is registered, and the message names the app version needed.
2. **Given** an extension requiring an older but still supported version, **When** it is loaded, **Then** it loads and works.
3. **Given** a manifest that is malformed or missing required fields, **When** it is loaded, **Then** loading is refused with the specific reason.
4. **Given** two loaded extensions declaring the same source identifier, **When** the second is loaded, **Then** the conflict is refused and reported rather than silently overriding the first.

---

### User Story 5 - Reaching a source that needs a person (Priority: P5)

Some sources demand something no program should fake: proof that a human is
present, or a sign-in. The app treats both the same way. It asks the person once,
keeps the resulting secret itself, and the extension never sees it.

**Why this priority**: every earlier story works without it, which is why it is
last. But it decides how much of the real catalogue is reachable at all, and it
is the exact point where the credential rules of Principle VII are either
honoured or quietly broken.

**Independent Test**: a synthetic source that answers with a challenge, and a
synthetic source that refuses everything until an authenticated request arrives.
Assert in both cases that the extension never observes the secret.

**Acceptance Scenarios**:

1. **Given** a source answers with a bot-protection challenge, **When** the user chooses to continue, **Then** an embedded browser opens for that source, and once the challenge is completed the original operation succeeds on retry.
2. **Given** a session earned through that flow, **When** the same source is used later, **Then** the host attaches the session automatically without asking again.
3. **Given** a source that requires a sign-in, **When** the user enters their credentials, **Then** the credentials go to the platform secure store and the extension receives only the successful responses, never the secret.
4. **Given** a stored session or sign-in has expired, **When** an operation is attempted, **Then** it fails with a "needs you to sign in again" state and a direct way to do so, not with a generic error.
5. **Given** any of the above has happened, **When** extension code inspects everything reachable to it, **Then** no credential, cookie or session token is present.
6. **Given** a platform with no embedded browser available, **When** a challenged source is used, **Then** it fails with the standard unreachable-source message and its recovery actions.
7. **Given** the user signs out of a source, **When** the next request is made, **Then** the stored secret and session are gone and the source behaves as if never authenticated.

---

### Edge Cases

- A source returns a successful response containing zero results — distinguished from a failure, and presented as "nothing found", not as an error.
- A paginated listing succeeds on page 1 and fails on page 3 — already-loaded results stay on screen; only the failed page reports an error and offers retry.
- A chapter contains zero page references.
- Page images require specific request headers (such as a referer) that differ from the headers used for metadata requests.
- The source is reachable but rate-limits us, or returns `Retry-After` — the wait is honoured and the user is told the source is throttling, not that it is broken.
- The device is offline when a source call is made — reported as a connectivity problem, distinct from a source problem.
- An extension is unloaded or updated while one of its calls is in flight.
- A source returns chapter numbers that are duplicated, non-sequential, or absent.
- Chapter publication dates arrive in an unexpected format or timezone.
- A chapter list with several thousand entries.
- The same title exists in several sources with different identifiers.
- A source responds with valid data but an unexpectedly large payload.
- A bot-protection challenge appears mid-chapter, after page references were already retrieved.
- A stored session expires between the chapter list request and the page request.
- The user completes a challenge in the embedded browser but the source still refuses.
- A source demands a sign-in only for some of its content, and browsing must keep working for the rest.
- A package declares a source the user has disabled, and something saved earlier still refers to it.
- A package update drops a source entirely, or renames its identifier without declaring a mapping.
- A declared mapping points at a replacement identifier that does not exist, or forms a chain across several updates.
- A source changes its adult-content declaration in an update, in either direction, while saved data references it.
- A source declares a rate limit above the host's absolute ceiling.
- A source starts throttling while several page images from it are already in flight.
- Cached content still lists a title the source has since removed.
- The cache reaches its ceiling in the middle of a browsing session.
- A backup written by a newer app version is restored into an older one.
- A backup is restored onto a device that already has some of the same packages installed at different versions.

## Empty States, Errors and Fallbacks *(mandatory — Principle III)*

| Situation | What the user sees | Action offered |
|-----------|--------------------|----------------|
| No data yet (first use) | The built-in source's popular listing, already populated — the user never faces an unconfigured app | None needed; browsing works immediately |
| No results for their search or filter | "No titles match *<query>* in *<source name>*." | Clear the search, adjust filters, or switch to another available source |
| No network connection | The last known content, labelled "Saved from <when>, may be out of date". Only where nothing was ever loaded: "You're offline, so new titles can't be loaded." | Retry, and open what is already downloaded |
| The source returns an error or does not respond | "*<Source name>* isn't responding right now." No status codes, no stack traces. | Retry, switch source, or open that source's settings |
| The user has installed no extensions | Never a dead end: the built-in source is always present and active. Extension management is presented as optional. | Browse with the built-in source, or explore extensions if they choose to |

Additional states specific to this feature:

| Situation | What the user sees | Action offered |
|-----------|--------------------|----------------|
| An extension is refused for version incompatibility | "*<Extension name>* needs a newer version of the app." | Check for an app update, or remove the extension |
| An extension is stopped for timing out or exceeding its memory ceiling | "*<Source name>* stopped responding and was shut down to keep the app running." | Retry, disable that source, or report it |
| A source is throttling us | "*<Source name>* is asking us to slow down." Countdown rather than failure. | Wait (automatic), or switch source |
| A source demands human verification | "*<Source name>* wants to check you're a person." No mention of the protection vendor. | Open the check and complete it, or switch source |
| Human verification is impossible on this platform | Treated exactly as an unreachable source; no dead-end explaining a capability the platform lacks. | Retry, switch source, or open downloaded content |
| A source requires signing in | "*<Source name>* needs you to sign in before it will show this." | Sign in, or switch source |
| Every installed source is hidden by the adult-content setting | "You have sources installed, but your content setting is hiding them." | Change the setting, or browse with the built-in source |
| A restored backup references a package that can no longer be downloaded | "*<Package name>* isn't available any more. The titles you saved from it are still here, marked unavailable." | Find a replacement source, or export and keep the affected titles |
| A stored sign-in has expired | "Your sign-in for *<Source name>* has expired." | Sign in again, or sign out and browse what is public |

## Non-Functional Budgets *(mandatory if it touches the reader, the network or image loading — Principle IV)*

These are reasoned initial targets, not measured ones, consistent with
`TODO(PERF_BUDGETS)` in the constitution. They MUST be validated against a real
low-end Android device before the first release.

- **Latency**: engine overhead — the time spent loading, executing and validating
  an extension call, excluding network time — p95 under 50 ms for the reference
  listing payload, and under 150 ms for a chapter list of 1000 entries. The
  reference listing payload is fixed, not descriptive: 20 items in the
  built-in source's own wire format, approximately 77 KB, stored as
  `test/fixtures/recorded/listing_reference.json`, so the number means the
  same thing in every run. The 50 KB first estimated when this was clarified
  was wrong: twenty real entries are larger than that.
  Cold engine initialization for the first call after app start: p95 under
  200 ms, and it MUST NOT block the app's first interactive frame. End to end,
  the source layer MUST leave the constitution's budget of p95 < 1500 ms to first
  chapter page intact. Steps that wait for a person — completing a verification
  check, signing in — are excluded from every latency budget; what is measured
  there is the overhead the host adds around them, which MUST stay under 100 ms.
  The page image lane MUST be able to sustain the constitution's 3-forward and
  1-back preload without exceeding its concurrency ceiling.
- **Frames**: no source call runs on the UI thread. No extension execution causes
  a dropped frame in a scrolling listing; frame build and raster stay within the
  device's refresh budget while results stream in.
- **Memory**: an explicit per-extension memory ceiling, enforced and tested, with
  an initial target of 32 MB of engine heap per extension instance. Total engine
  overhead with three sources loaded stays under 100 MB. Decoded images are not
  the engine's concern: the contract returns page references, never image bytes.
- **Storage**: the response cache has an explicitly configured ceiling with
  least-recently-used eviction, with an initial target of 200 MB, and it MUST
  never grow without bound. Cover images are counted against that ceiling.
- **Offline behaviour**: an operation with usable cached content MUST answer
  from the cache, marked as possibly out of date, rather than failing. Where
  nothing is cached, it MUST fail fast and distinguishably — a connectivity
  error, never a source error and never a hang. No source call waits longer than
  its declared timeout, offline or not. Nothing in this feature is required for
  already-downloaded content to be read.
- **Measurement method**: instrumented benchmarks over recorded responses for
  engine overhead, so the numbers exclude network variance and stay reproducible
  in CI; a device profile run on a real low-end Android for cold start and frame
  budgets. Each budget above has a corresponding automated check that fails the
  build on regression.

## Requirements *(mandatory)*

### Functional Requirements

**Source contract**

- **FR-001**: The system MUST define a single source contract exposing, at minimum: list popular titles, list latest titles, search titles with a query, retrieve title details, retrieve a title's chapter list, and retrieve a chapter's page references.
- **FR-002**: Every listing operation MUST be paginated and MUST report whether more results exist.
- **FR-003**: Search MUST accept a free-text query and MAY accept source-declared filters; a source MUST be able to declare which filters it supports so the app can present only those.
- **FR-004**: Every operation MUST be cancellable, and cancellation MUST stop the underlying work rather than merely discarding its result.
- **FR-005**: The contract MUST distinguish, in its failure results, between: no connectivity, source unreachable, source throttling us, source requires human verification, source requires sign-in or the stored sign-in expired, source returned unusable data, and the operation was cancelled. Callers MUST be able to act on each without parsing message text.
- **FR-006**: Page references MUST carry whatever request parameters are needed to fetch the image successfully, including source-specific headers.

**Extension packaging and lifecycle**

- **FR-007**: An extension MUST be distributed as a portable, interpreted package. The system MUST NOT load, link or execute platform-native binaries as extensions.
- **FR-008**: Every package MUST carry a manifest declaring at minimum: package identifier, human-readable name, package version, required host API version, and the sources it provides. It MAY additionally declare a map of retired source identifiers to their replacements.
- **FR-009**: Each declared source MUST carry a stable identifier, a display name, a language, an icon, and whether it contains adult content.
- **FR-009a**: A source declared as containing adult content MUST be hidden by default: it MUST NOT appear in browsing, in search, or in source lists until the user turns it on.
- **FR-009b**: Revealing adult sources MUST be a single setting, applied once and remembered. It MUST NOT be part of onboarding, and once enabled the app MUST NOT repeat warnings or confirmations.
- **FR-009c**: Results from sources not declared as adult MUST NOT be filtered by content. Per-result content filtering is out of scope for this feature.
- **FR-010**: The system MUST support loading, unloading and reloading an extension while the app is running, without restarting the app.
- **FR-011**: Source identifiers MUST be unique across all loaded extensions; a collision MUST be refused and reported, never silently resolved.
- **FR-011a**: A source identifier MUST be immutable once published. A package update that changes an identifier MUST be treated as introducing a different source, never as renaming the existing one.
- **FR-011b**: A manifest MAY declare an explicit map from retired source identifiers to their replacements. The host MUST apply each mapping exactly once, migrate saved references to the replacement, and record that the migration happened so it is neither repeated nor silent.
- **FR-011c**: Saved references to a source that is no longer available and not covered by such a mapping MUST be preserved read-only and shown to the user as belonging to an unavailable source. They MUST NOT be deleted, and MUST NOT be silently re-pointed at a different source.
- **FR-012**: One package MAY declare several sources, so a single codebase can serve many sites of the same family, or one site in many languages.
- **FR-012a**: The user MUST be able to enable and disable each source individually, even when several arrive inside the same package. Installation and removal operate on the package; visibility and use operate on the source.
- **FR-012b**: Removing a package MUST remove every source it provides. If any of them is in use or referenced by saved data, the user MUST be told which ones before the removal proceeds.
- **FR-012c**: A package declaring many sources MUST NOT pay for all of them at once: sources the user has not enabled MUST NOT consume engine memory or execution time.

**Host API surface**

- **FR-013**: An extension MUST be able to perform HTTP requests only through the host, which MUST apply rate limiting, timeouts, a project-identifiable User-Agent, and `Retry-After` compliance on the extension's behalf.
- **FR-013a**: Rate limiting MUST be applied per source and per request kind. Metadata requests default to at most 2 in flight and at most 1 per second. Page image requests use a separate, wider lane defaulting to at most 6 in flight, so the reader's preload requirement is reachable without loosening the metadata limits.
- **FR-013b**: A source MAY declare its own limits. The host MUST enforce an absolute ceiling that a declared limit cannot exceed; a declaration above the ceiling MUST be clamped to it and the clamping recorded in the log the user can inspect, never silently honoured.
- **FR-013c**: The host MUST honour a source's throttling responses, including `Retry-After`, by pausing that source's lanes for the requested time. Other sources MUST be unaffected.
- **FR-013d**: Rate limiting MUST be enforced by the host. Extension code MUST NOT be able to bypass, raise or disable it, including through its declared limits.
- **FR-014**: The host MUST provide HTML and JSON parsing utilities to extensions, so that parsing does not require capabilities beyond the sandbox.
- **FR-015**: The host MUST provide each extension a preference store scoped to that extension, readable and writable only by it.
- **FR-016**: An extension MUST be able to declare user-facing settings (such as preferred language or content filters), and the host MUST expose those declarations as data — type, label, default, options — so the app can render them without knowing the extension's internals.
- **FR-017**: The host API MUST expose no capability beyond those explicitly specified; anything not granted is denied by default.
- **FR-018**: When a source responds with a bot-protection challenge, the host MUST offer assisted manual resolution: it opens an embedded browser for that source, the person completes the challenge themselves, and the host keeps the resulting session. The host MUST NOT attempt to defeat challenges automatically.
- **FR-018a**: A session obtained this way MUST be held by the host, scoped to the source that earned it, and attached to that source's requests by the host. Extension code MUST NOT be able to read it — a specific case of FR-020, restated because it is the one most likely to be eroded by a convenience shortcut.
- **FR-018b**: On a platform where no embedded browser is available, a challenged source MUST fail with the same plain-language message and recovery actions as any unreachable source. It MUST NOT hang, and MUST NOT retry indefinitely.
- **FR-019**: A source that requires a sign-in MUST declare that need declaratively rather than implementing it. The host performs the authentication exchange, stores the resulting secret in the platform secure store scoped to that source, and attaches it to that source's requests.
- **FR-019a**: Extension code MUST NOT receive, read, or be able to derive the person's credentials or the resulting session secret, at any point in any operation — a specific case of FR-020, restated for the same reason as FR-018a.
- **FR-019b**: When authentication is absent, expired or rejected, the operation MUST fail with its own distinct failure type, never as a generic source error.
- **FR-019c**: Signing out of a source MUST erase its stored secret and its stored session, and MUST take effect on the next request without an app restart.

**Response caching**

- **FR-038**: The host MUST cache source responses on disk, scoped per source, with an expiry fixed per kind of response: popular and latest listings 10 minutes, search results 10 minutes, chapter lists 1 hour, title details 24 hours, cover images never. These are defaults; a source MAY declare a shorter expiry but MUST NOT declare a longer one.
- **FR-038a**: An explicit refresh requested by the user MUST bypass the cache for the content being refreshed and replace it, regardless of its remaining lifetime.
- **FR-039**: A cache hit MUST NOT consume the source's rate limit budget and MUST NOT reach the network.
- **FR-040**: Cached content MUST be served when the device is offline or the source is unreachable, and MUST be presented as possibly out of date rather than as fresh.
- **FR-041**: The user MUST be able to see how much space the cache occupies and clear it, both per source and entirely, without affecting the library, reading progress or downloaded chapters.
- **FR-042**: The cache MUST be excluded from the backup export.
- **FR-043**: Removing a package MUST discard its sources' cached responses. Signing out of a source MUST discard every cached response that was retrieved using that sign-in.

**Sandbox and isolation**

- **FR-020**: Extension code MUST have no access to the file system, the library data, stored credentials, other extensions' data, or any device capability not mediated by the host API.
- **FR-021**: Every extension call MUST run under an enforced timeout and an enforced memory ceiling; exceeding either MUST abort that call only.
- **FR-022**: An extension failure of any kind MUST NOT terminate the app, corrupt stored data, or degrade other sources.
- **FR-023**: Data returned by an extension MUST be validated against the contract before it reaches the domain; unvalidated data MUST NOT be persisted or displayed.
- **FR-024**: Denied capability attempts MUST be recorded in a log the user can inspect, identifying the extension and what it attempted.

**Versioning**

- **FR-025**: The host API MUST be versioned with semantic versioning, and its version MUST be readable by extensions at runtime.
- **FR-026**: The host MUST refuse to load an extension whose required host API MAJOR version it does not implement, and MUST explain the refusal in plain language.
- **FR-027**: A breaking change to the host API MUST increment its MAJOR version, and the contract test suite MUST cover every supported version.

**Built-in default source**

- **FR-028**: A working default source MUST be embedded in the application binary and active from first launch, with no configuration and no network dependency to become available.
- **FR-029**: The built-in source MUST implement the identical contract as third-party sources, and MUST be exercised by the identical contract test suite.
- **FR-030**: The built-in source MUST respect its provider's published rate limits and identify the client honestly.

**Portability and backup**

- **FR-034**: The backup export MUST include, from this layer: the identifier, version and originating repository of every installed package; which of their sources are enabled; and every source preference value.
- **FR-035**: The backup export MUST NOT contain sessions, credentials or any other secret, in any form. After a restore, sign-ins and verification checks MUST be performed again.
- **FR-036**: A restore MUST complete even when a referenced package can no longer be obtained. The affected sources MUST be reported as unavailable and their saved references preserved under FR-011c, rather than failing the restore.
- **FR-037**: This layer's contribution to the backup MUST be versioned and documented, and a later app version MUST be able to read what an earlier one wrote.

**Domain abstraction**

- **FR-031**: The application's domain and user interface MUST depend only on the source contract, never on the extension execution engine, its types, or its errors.
- **FR-032**: It MUST be possible to satisfy the source contract with a test implementation requiring no engine and no network, and the full domain test suite MUST run that way.
- **FR-033**: It MUST be possible to replace the execution engine, or add a second one alongside it, without modifying any screen or any domain type.

### Key Entities

- **Extension Package**: a distributable unit of source code and metadata. Identifier, name, version, required host API version, the one or more sources it provides, its granted capability set, and optionally a map of retired source identifiers to their replacements.
- **Source**: one browsable content provider. Stable identifier, name, language, icon, adult-content flag, supported filters, declared settings. May be built-in or provided by an extension; the distinction is invisible to the domain.
- **Title**: a work offered by a source. Source-scoped identifier, name, cover reference, description, authors, status, tags.
- **Chapter**: an ordered unit of a title. Source-scoped identifier, number, name, publication date, scanlator or group, language.
- **Page Reference**: an ordered pointer to one image of a chapter, plus the request parameters needed to fetch it. Never the image bytes themselves.
- **Paged Result**: a slice of a listing plus whether more exists and how to ask for it.
- **Rate Limit Policy**: the per-source, per-request-kind concurrency and rate allowance actually in force, whether it came from the default, from the source's declaration, or from a host clamp.
- **Cached Response**: a stored source answer with the source it came from, when it was retrieved, when it expires, and whether it was retrieved under a sign-in. Never included in a backup.
- **Source Preference**: a value declared by a source and set by the user, stored scoped to that source.
- **Source Failure**: a typed, actionable description of why an operation did not succeed.
- **Source Session**: host-held state that makes a source's requests succeed — a verification cookie, a sign-in token — scoped to one source, stored in the platform secure store when it is a secret, and never readable by extension code.
- **Authentication Descriptor**: a source's declarative statement of what signing in requires, which the host executes on the extension's behalf.
- **Host API Version**: the semantic version of the contract the host implements and an extension requires.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A first-time user reaches a readable chapter page from a cold first launch without opening any settings screen, in under 60 seconds and without encountering the words "extension" or "repository".
- **SC-002**: The same contract test suite passes, unmodified, against the built-in source and against the reference extension — 100% of contract cases, both.
- **SC-003**: Across the full set of hostile-extension scenarios, zero cause an app crash, zero cause loss or corruption of user data, and zero degrade another source's success rate.
- **SC-004**: 100% of source failure paths presented to the user offer at least one concrete recovery action, and none expose a status code, an exception name, or a stack trace.
- **SC-005**: 95% of chapter openings on a normal connection show the first page within 1.5 seconds, with the source layer accounting for no more than 10% of that budget.
- **SC-006**: An extension author, given only the published contract documentation and the reference extension, can produce a working source for a new site without reading the app's source code.
- **SC-007**: A breaking host API change is detected by the contract test suite before release in 100% of cases, and every affected extension is refused at load time with an actionable message rather than failing at use time.
- **SC-008**: The domain test suite runs to completion with no execution engine present and no network access.
- **SC-009**: Across every scenario involving a verification check or a sign-in, extension code observes zero credentials, cookies or session tokens — verified by an automated test that inspects everything reachable from inside the sandbox, not by review.
- **SC-010**: Across extension updates that rename or drop sources, zero saved references are lost or silently re-pointed; every one is either migrated through a declared mapping or preserved and shown as unavailable.
- **SC-011**: Restoring a backup on a new device reproduces the previous source configuration exactly — same packages, same enabled sources, same preferences — with no manual step beyond signing in again where a source requires it.
- **SC-012**: Opening the app with no connectivity, after content was loaded at least once, shows that content within the normal cold-start budget and never a blank screen — 100% of the time — with its staleness stated.
- **SC-013**: Under load, no source ever receives more concurrent requests or a higher request rate than its policy permits — zero violations across the automated concurrency tests, including while the reader is preloading.
- **SC-014**: A first-time user reaches a readable page without seeing adult content and without being asked a single content question — no onboarding step, no confirmation dialog.

## Assumptions

- The extension package format is an archive containing a manifest, the executable code bundle and an icon, rather than a bare code file. This follows from FR-008 and FR-009 needing metadata and an icon before the code is ever executed.
- One source belongs to exactly one language; a site published in several languages is modelled as several sources, which one package may declare together (FR-012). This matches how readers actually pick a source and keeps filtering simple.
- Integrity of a downloaded package is verified by a checksum published in the repository index. Cryptographic code signing of extensions is out of scope for this feature; the sandbox, not provenance, is the primary containment mechanism.
- Extensions are stateless between calls. Any state an extension needs across calls goes through its scoped preference store.
- Rate limits are configured per source and enforced by the host, with a conservative default applied to any source that does not declare one.
- The reference extension used for contract testing is synthetic and served from recorded responses; no test in this feature contacts a real source.
- The built-in source is **MangaPlus** as of constitution v1.1.0. MangaDex, the original choice, stopped being reachable; the amendment records what that substitution costs — no documented API, no published limits, a protobuf wire format, and one publisher's catalogue. The specification deliberately names no source in its requirements: FR-028 asks for *a* working default, and which one it is belongs to the constitution, not here.
- Embedded-browser availability differs by platform. Where it is missing, sources requiring human verification are simply unreachable (FR-018b); this is an accepted, explicit gap rather than a defect, and it degrades to the ordinary unreachable-source path.
- Automatic defeat of bot-protection challenges is rejected on purpose: it is an unwinnable maintenance race and it enlarges the sandbox's attack surface for a benefit that expires with each vendor update.
- Choosing the specific JavaScript engine, the package archive format, the embedded-browser component per platform, and the on-disk layout are implementation decisions for `/speckit-plan`, not for this specification.
- Browsing extension repositories, installing, updating and removing extensions through the interface is a separate feature. This specification covers loading a package that is already present, and the contract it must satisfy.
- Five capabilities specified here are reached by the user through a control this feature does not draw: the adult-content switch (FR-009b), per-source enable and disable (FR-012a), source-declared settings (FR-016), inspecting the denied-capability log (FR-024), and seeing and clearing the cache (FR-041). This feature owns their state and their operations and MUST expose both; the later user-interface feature owns their screens. The keyboard, gamepad, focus, contrast and screen-reader obligations of Principle VI travel with the controls to that feature — they are deferred, never waived.
