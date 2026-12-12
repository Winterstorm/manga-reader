# Feature Specification: Design System and Application Shell

**Feature Branch**: `002-design-system-shell`  
**Created**: 2026-09-11  
**Status**: Draft  
**Input**: User description: "Design system and application shell. Define the single design system every screen consumes — colour, typography, spacing, elevation, motion curves and durations as tokens, with no magic values anywhere in UI code — and the screens that render what feature 001 already produces: browse, search, title detail, chapter list, and the source and settings surfaces. Adapt the Steam Big Picture composition language (hero, horizontal shelves, curated storefront feel, explicit focus) to each platform and viewing distance rather than copying it: touch at arm's length, desktop with keyboard and mouse, and living room with a gamepad. Include a motion system of purposeful micro-interactions — loading and skeleton states, hover and focus affordances, shared-element transitions from cover to detail, list entry staggering — where every animation communicates hierarchy, origin, continuity or progress, and none is ornament; with a declared frame budget, and full respect for the platform's reduced-motion setting. Render the empty, loading and error states from feature 001's message catalogue, and give a home to the five user-facing controls feature 001 owns as state but not as screens: the adult-content switch, per-source enable and disable, the denied-capability log, cache usage and clearing, and source-declared settings. Out of scope: the extension engine and source contract (feature 001), repository browsing and extension installation, the reader itself, the library, and downloads."

## Clarifications

### Session 2026-09-11

- Q: Which input profiles does this feature build, and which does it only design for? → A: Touch and desktop pointer/keyboard are built here. The living-room gamepad profile is designed for — focus model, directional navigation, density tokens — and built in a later feature, so that it is a layer rather than a rebuild.
- Q: What visual direction should the palette and typography take? → A: Ambient theming — the interface takes its light from whatever is in focus, with layered surfaces and depth. Chosen from three drafted directions compared side by side. With the condition that the direction must remain changeable later, which makes it a requirement rather than a preference (FR-003a, FR-003b).
- *Amended 2026-12-12 by feature 004 (User Story 4, FR-024 to FR-029)*: the direction is now **Aurora UI** — a fixed brand palette in light and dark, a fixed pastel backdrop, cards with a large radius and tinted shadows, one brand gradient used sparingly. Cover-derived tinting is kept as an addressable treatment at its neutral value. FR-003a's structure — a direction is token values plus treatments, never screen structure — is unchanged, and this change was made exactly that way. FR-005 no longer applies while the tint treatment is neutral.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Browsing feels alive and reads at a glance (Priority: P1)

Someone opens the app and is looking at covers. They scan a shelf, something catches
their eye, they open it, and the title's page tells them what it is and what they
can read. Nothing stutters, nothing pops in abruptly, and at no point are they
looking at a grey rectangle wondering whether the app is working.

**Why this priority**: this is the product's stated differentiator. The underlying
capability already exists and is tested; what does not exist is any reason for a
person to prefer this app over the one they already use. That reason is built here
or nowhere.

**Independent Test**: with the app pointed at recorded content, complete browse →
scan a shelf → search → open a title → read its chapter list, on one platform, and
judge it against the motion and legibility requirements below.

**Acceptance Scenarios**:

1. **Given** the app has just opened, **When** the first shelf of covers arrives, **Then** the covers appear in a way that communicates they are arriving, rather than replacing a blank area in one jump.
2. **Given** a shelf of covers, **When** the user scrolls it, **Then** scrolling holds the device's frame budget and covers that are not yet loaded show a placeholder of the correct final size, so nothing shifts position when they arrive.
3. **Given** a cover, **When** the user opens it, **Then** the transition carries that cover into the detail view, so the person can see where they came from without being told.
4. **Given** a title's detail view, **When** it is displayed, **Then** its description, status, authors, tags and chapter count are legible at a glance without scrolling on a phone.
5. **Given** a chapter list of several thousand entries, **When** the user scrolls it, **Then** it scrolls as smoothly as a list of ten.
6. **Given** the browse surface, **When** the user searches for a title, **Then** results appear in the same tile vocabulary as the shelves, and a query matching nothing says so rather than looking broken.

---

### User Story 2 - Motion that means something, and costs nothing (Priority: P2)

Every animation in the app is doing a job: showing that content is arriving, showing
that something can be pressed, showing where a screen came from. A person who dislikes
motion, or is made unwell by it, turns it off in their operating system and the app
becomes still without becoming broken.

**Why this priority**: Principle V forbids animation without semantic function, and
Principle IV makes dropped frames a delivery blocker. Motion that is merely decorative
is the fastest way to make an app feel cheap, and motion that stutters is worse than
none. This story is what keeps "visually delicious" from becoming "visually busy".

**Independent Test**: enumerate every animation in the app; each must be traceable to
one of hierarchy, origin, continuity or progress. Then run the same flows with the
platform's reduced-motion setting on and confirm every one is still completable.

**Acceptance Scenarios**:

1. **Given** any animation in the app, **When** it is reviewed, **Then** it communicates hierarchy, origin, continuity or progress — and one that communicates none of these is removed rather than shortened.
2. **Given** the platform's reduced-motion setting is on, **When** the user moves through the app, **Then** movement is replaced by immediate state change or a simple fade, every flow remains completable, and nothing becomes invisible or unreachable.
3. **Given** any animation, **When** it plays on the target device, **Then** it holds the device's frame budget for its whole duration.
4. **Given** content is loading, **When** it takes longer than a moment, **Then** the placeholder conveys the shape of what is coming rather than a generic spinner in the middle of the screen.
5. **Given** a pointer rests on an interactive element, **When** it does, **Then** the element responds in a way that says it can be acted on — and the same element communicates the same thing when reached by keyboard or gamepad instead.

---

### User Story 3 - The same app at two distances, built ready for a third (Priority: P3)

The app is used on a phone held at arm's length and on a desktop with a keyboard and
a mouse. It is recognisably the same app in both and awkward in neither. A television
across a room with a gamepad is not built here, but everything that makes it possible
later — an input-agnostic focus model, directional navigation, density expressed as
tokens rather than as fixed sizes — is built now.

**Why this priority**: Principle VI makes input parity a requirement rather than an
accessibility afterthought, and the constitution puts desktop in scope explicitly.
Retrofitting a gamepad onto a design built only for thumbs is a rebuild rather than
an adjustment, which is why the focus model is built now even though the gamepad
profile is not.

**Independent Test**: complete browse → search → open a title → open its chapter list
using only a touchscreen, then using only a keyboard, with no flow becoming impossible
or requiring a different route. Separately, confirm that focus is driven by a model
that takes a direction rather than a pointer position, so a gamepad becomes an input
adapter later and not a redesign.

**Acceptance Scenarios**:

1. **Given** a phone, **When** the app is used with one thumb, **Then** every primary action is reachable and every target is large enough to hit reliably.
2. **Given** a desktop, **When** the app is used with a keyboard only, **Then** focus order follows what a person would read, the focused element is unmistakable, and no action requires a pointer.
3. **Given** the focus system, **When** a direction is requested, **Then** focus moves to the neighbouring element in that direction — the behaviour a gamepad will need, exercised here by the keyboard's arrow keys.
4. **Given** either profile, **When** the window or screen changes size, **Then** the layout adapts its density rather than scaling a design meant for a different distance.
5. **Given** the density and target-size tokens, **When** a third profile is added later, **Then** it is expressible by new token values and an input adapter, without changing any screen.
6. **Given** the system font size is increased, **When** the app is used, **Then** text grows and the layout accommodates it without clipping or overlapping.

---

### User Story 4 - Nothing is ever an unexplained blank (Priority: P4)

Whatever is happening — first launch, no results, no signal, a source that is
misbehaving, content that is older than it looks — the screen says so in plain words
and offers something to do about it.

**Why this priority**: Principle III is NON-NEGOTIABLE and feature 001 already wrote
the words. What it could not do is put them anywhere. Until this story lands, every
one of those messages exists only in a test.

**Independent Test**: force each situation in feature 001's message catalogue and
confirm the screen shows its message and offers its action.

**Acceptance Scenarios**:

1. **Given** any situation in the message catalogue, **When** it occurs, **Then** the screen shows that message and offers at least one of its actions.
2. **Given** content is being served from an earlier session because the network is unreachable, **When** it is shown, **Then** the screen says how old it is without hiding the content behind a warning.
3. **Given** a search returns nothing, **When** it is shown, **Then** the screen distinguishes "nothing matched" from "something went wrong" by what it says and what it offers.
4. **Given** a cover image fails to load, **When** the tile is displayed, **Then** it keeps its shape and shows the title's name rather than collapsing or showing a broken image.
5. **Given** an error message, **When** it is read, **Then** it contains no status code, exception name or technical jargon.

---

### User Story 5 - The controls feature 001 owns finally have a home (Priority: P5)

Five capabilities exist and work, and none of them can be reached: hiding or showing
adult sources, turning individual sources on and off, seeing what an extension tried
to do and was not allowed to, seeing how much space the cache uses and clearing it,
and changing a source's own settings.

**Why this priority**: this is recorded debt. Feature 001's analysis found these had
no owner, and the accessibility obligations that come with them were explicitly
deferred to this feature rather than discharged.

**Independent Test**: reach and operate all five from a fresh install, using each of
the three input methods.

**Acceptance Scenarios**:

1. **Given** the settings surface, **When** the user turns on adult sources, **Then** those sources become browsable, the choice is remembered, and they are not asked again.
2. **Given** several sources, **When** the user disables one, **Then** it stops appearing in browse and search while the others are unaffected.
3. **Given** a source with declared settings, **When** the user opens it, **Then** its settings are shown and changing one takes effect on the next request.
4. **Given** the cache, **When** the user views it, **Then** they see how much space it uses per source and can clear one or all of it, and are told plainly that this does not affect anything they saved.
5. **Given** an extension has been denied something, **When** the user opens the log, **Then** they see which source, what it tried, and when, in words they can understand.

---

### Edge Cases

- A cover is a wildly different aspect ratio from every other cover in the shelf.
- A title has no cover at all, or the cover loads after the user has scrolled past it.
- A title's name is one word, or three hundred characters.
- A description is empty, or is longer than the screen in any font size.
- The device is in landscape on a phone, or the window is narrower than a phone on desktop.
- A shelf contains exactly one item, or is still loading when the user scrolls to it.
- The user opens a title and navigates back before the transition finishes.
- The system theme changes from light to dark while the app is open.
- Reduced-motion is turned on while an animation is playing.
- A cover's dominant colour is nearly the same as the text that must sit on it.
- The user holds a direction on the gamepad, moving focus faster than content loads.
- Every source is disabled, or every source is hidden by the content setting.
- The system theme changes, or reduced motion is switched on, while an animation is mid-flight.
- A shelf holds exactly one item, or is still loading when the user reaches it.
- A search is still running when the user changes the source or clears the query.

## Empty States, Errors and Fallbacks *(mandatory — Principle III)*

This feature renders the catalogue feature 001 already defines, so the wording is
inherited rather than reinvented. What is specified here is where it appears and
what it looks like.

| Situation | What the user sees | Action offered |
|-----------|--------------------|----------------|
| No data yet (first use) | Shelves of placeholders in the shape of covers, replaced as content arrives. Never an empty screen with a spinner | None needed; content is on its way |
| No results for their search or filter | The catalogue's "nothing matched" message, in the content area, with the search still visible and editable | Clear the search, adjust filters, switch source |
| No network connection | The content already loaded, labelled with its age; only when nothing was ever loaded, the catalogue's offline message | Retry, open downloaded content |
| The source returns an error or does not respond | The catalogue's message for that failure, in place, without losing what is already on screen | Retry, switch source, open that source's settings |
| The user has installed no extensions | Never reached: the built-in source is always present. Extension management appears as an option, never as a prompt | Browse; explore extensions if they choose |
| A cover image fails to load | The tile keeps its exact size and shows the title's name on a neutral surface | Nothing; the tile stays usable |
| Every source is disabled or hidden | A plain statement that sources exist but are switched off, naming which setting is doing it | Open that setting |
| Content is older than its lifetime | The content, with its age stated unobtrusively | Refresh |

## Non-Functional Budgets *(mandatory if it touches the reader, the network or image loading — Principle IV)*

- **Frames**: every animation and every scroll holds the device's refresh budget —
  16.6 ms at 60 Hz, 8.3 ms at 120 Hz — for p99 of frames, on the target low-end
  device. A frame budget violation in a shipped animation is a defect of the same
  severity as a crash in a list, because it is what the person actually perceives.
- **Latency**: from opening the app to the first shelf being visible, p95 under
  1000 ms with content already cached; this is the shell's half of the
  constitution's 2000 ms cold-start budget. From tapping a cover to the detail view
  being readable, p95 under 300 ms, since the data is already in hand.
- **Memory**: covers are decoded at the size they are displayed, never at their
  native resolution, and the decoded image cache has an explicit ceiling that is
  enforced and verified. A shelf that has been scrolled past releases its images.
- **Motion**: no single micro-interaction runs longer than 300 ms, and no transition
  longer than 500 ms. Anything slower stops reading as responsiveness and starts
  reading as waiting.
- **Offline behaviour**: every screen renders from what is already stored, with no
  network call required to reach a usable state.
- **Measurement method**: automated frame timing over scripted scroll and navigation
  runs on a real low-end Android device, failing the build on regression; widget
  tests for every state of every screen; and a golden-image check for each screen in
  light and dark, at default and largest font size.

## Requirements *(mandatory)*

### Functional Requirements

**The design system**

- **FR-001**: There MUST be exactly one design system, and every screen MUST consume it. Colour, typography, spacing, elevation, corner radius, motion curve and motion duration MUST each be expressed as named tokens.
- **FR-002**: UI code MUST NOT contain literal colour, size, duration or curve values. This MUST be enforced by an automated check, not by review.
- **FR-003**: The system MUST define light and dark themes, MUST follow the platform's setting by default, and MUST allow the user to override it.
- **FR-003a**: The visual direction is ambient theming: surfaces take their tint from the dominant colour of what is in focus, over layered translucent panels with depth. This direction MUST be expressible as token values plus named treatments, and MUST NOT be expressed in the structure of any screen — so that changing direction later is a data change and not a rewrite.
- **FR-003b**: Each treatment that carries the direction — ambient tinting, surface translucency and blur, texture overlay, corner radius scale, shadow model, motion amplitude — MUST be an independently addressable parameter with a neutral value. Turning every treatment to neutral MUST yield a coherent, legible screen rather than a broken one, because that is what makes the direction reversible rather than merely configurable.
- **FR-003c**: Ambient tinting MUST be derived from the focused or featured content and MUST pass the same contrast verification as any other palette (FR-004). A source image that cannot yield a compliant tint MUST fall back to the neutral palette rather than reduce legibility — the direction yields to the principle, never the other way round.
- **FR-003d**: The light/dark override FR-003 requires MUST have a reachable control in this feature. A setting that exists in the theme but nowhere in the interface is the same defect feature 001's analysis found five times, and repeating it knowingly would be worse than finding it late.
- **FR-004**: Every token pairing that can place text or an icon on a surface MUST meet WCAG AA contrast, and this MUST be verified automatically rather than inspected.
- **FR-005**: Ambient derivation applies wherever content is featured or focused, not only in a detail view: the browse hero and the focused tile tint their surroundings by the same rule and the same verification as FR-003c.

**Search**

- **FR-006a**: A search affordance MUST be reachable from the browse surface without navigating away from it, and MUST show which source it will search.
- **FR-006b**: Results MUST be presented in the same tile vocabulary as browse, so a person recognises them as the same kind of thing rather than learning a second layout.
- **FR-006c**: The filters a source declares (feature 001, FR-003) MUST be offered, and only those. A filter the active source does not support MUST NOT appear.
- **FR-006d**: A query returning nothing MUST be distinguished from a query that failed, by what the screen says and by what it offers — the two are different situations in feature 001's catalogue and must not collapse into one.
- **FR-006e**: Changing the source or a filter while a search is in flight MUST cancel the in-flight search rather than race it, using the cancellation feature 001's contract already provides.

**Composition and density**

- **FR-006**: The browse surface MUST be composed of a hero and horizontal shelves, presenting a curated storefront rather than an undifferentiated grid.
- **FR-007**: Density, target size and type scale MUST adapt to the platform and viewing distance: touch at arm's length, desktop with pointer, and living room at a distance. The same design scaled up or down MUST NOT be used in place of adapting it.
- **FR-007a**: This feature MUST deliver the touch and desktop profiles. The living-room profile MUST NOT be built here, and MUST remain expressible later purely as new token values plus an input adapter — which requires that no screen hard-code a density, a target size or a pointer assumption.
- **FR-008**: Layout MUST adapt to window size, including windows narrower than a phone and wider than the design's natural maximum.
- **FR-009**: The system font size setting MUST be respected up to the platform's maximum without clipping, overlap or loss of function.

**Motion**

- **FR-010**: Every animation MUST communicate hierarchy, origin, continuity or progress. An animation that communicates none of these MUST NOT ship.
- **FR-011**: Opening a title from a cover MUST carry that cover into the detail view, so origin is shown rather than stated.
- **FR-012**: Content arriving MUST be announced by motion — entry, settling, or reveal — rather than appearing in a single frame.
- **FR-013**: Loading MUST be represented by a placeholder in the shape and size of the content that is coming, so that nothing moves when it arrives.
- **FR-014**: Interactive elements MUST respond to pointer hover, and MUST give the equivalent response to keyboard and gamepad focus. Hover MUST NOT be the only way an element indicates it is interactive.
- **FR-015**: When the platform's reduced-motion setting is on, movement MUST be replaced by an immediate state change or a simple opacity change. No flow may become impossible, and no element may become invisible or unreachable.
- **FR-016**: An animation MUST be interruptible: navigating away, or reversing, MUST take effect immediately rather than after it completes.

**Input parity and accessibility**

- **FR-017**: Every flow MUST be completable with touch alone and with a keyboard alone. Gamepad completability is not required of this feature, but nothing here may make it unreachable later.
- **FR-018**: The focused element MUST be unmistakable at every viewing distance, and focus MUST NOT be conveyed by colour alone. This overlaps FR-014 on purpose: one states that focus matches hover, the other that neither may rely on colour, and both are worth restating because they are the first things to erode when a screen looks crowded.
- **FR-019**: Focus MUST be driven by a direction rather than by a pointer position, so that arrow keys today and a directional pad later are the same mechanism with different adapters. Focus MUST NOT be trapped anywhere without an explicit way out.
- **FR-020**: Every image and every control MUST expose a screen-reader label; an icon-only control without one MUST NOT ship.
- **FR-021**: Touch targets MUST be at least 44 logical pixels on mobile, verified automatically across every interactive widget rather than measured by hand.

**States**

- **FR-022**: Every screen MUST define and render an empty state, a loading state and an error state, drawn from feature 001's message catalogue.
- **FR-023**: A failure MUST be shown in place, without discarding content already on screen.
- **FR-024**: Content served past its freshness MUST be shown with its age stated, and MUST NOT be hidden behind a warning.
- **FR-025**: No message shown to a user may contain a status code, an exception name, or a stack trace.

**The five controls**

- **FR-026**: The user MUST be able to turn adult sources on and off from one setting, which is remembered and never asked again.
- **FR-027**: The user MUST be able to enable and disable each source individually, including sources that arrived together in one package.
- **FR-028**: The user MUST be able to see each source's declared settings and change them, without the app knowing anything about that source's internals.
- **FR-029**: The user MUST be able to see how much space the cache uses, per source and in total, and clear it per source or entirely, and MUST be told plainly that clearing it does not affect saved content.
- **FR-030**: The user MUST be able to read the log of what extensions attempted and were denied, showing which source, what was attempted, and when.

### Key Entities

- **Design Token**: a named value — a colour role, a type style, a spacing step, an elevation level, a motion curve, a motion duration — that UI code references by name and never by value.
- **Theme**: a complete set of token values for one appearance, light or dark, including a derived variant when ambient theming applies.
- **Surface**: a screen or a region of one, with its own empty, loading, error and content states.
- **Shelf**: a horizontally scrolling row of covers with a heading, the unit the browse surface is composed from.
- **Cover Tile**: the presentation of one title, which must hold its size and remain usable whether or not its image ever arrives.
- **Motion Role**: the job an animation does — hierarchy, origin, continuity or progress — recorded so that an animation without one can be identified.
- **Input Profile**: the density, target size and navigation model for one combination of platform and viewing distance.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Every flow in the app can be completed with touch alone and with a keyboard alone — 100% of flows, verified by walking each one twice. Separately, zero screens read a pointer position to decide focus, verified by an automated check, which is what keeps the third profile a later addition rather than a later rewrite.
- **SC-002**: Zero literal colour, size, duration or curve values exist in UI code, enforced by a check that fails the build.
- **SC-003**: Every text-on-surface pairing in both themes meets WCAG AA, including every ambient palette derived from a cover — zero failures, verified automatically rather than by eye, over a corpus of covers chosen to include the awkward cases: near-white, near-black, and highly saturated.
- **SC-003a**: The same screens render coherently under at least two complete direction configurations — the chosen one and an all-neutral one — verified by golden images of every screen under both. This is what "changeable later" means in practice, and it is checked rather than promised.
- **SC-004**: Scrolling a shelf and a several-thousand-entry chapter list holds the device's frame budget for p99 of frames on the target low-end device.
- **SC-005**: Every animation in the app is traceable to a communicative role; an inventory of animations and their roles exists, and an animation without one does not ship.
- **SC-006**: With reduced motion enabled, 100% of flows remain completable and no element becomes invisible or unreachable.
- **SC-007**: From launch to the first shelf being visible, p95 under 1000 ms with content already cached.
- **SC-008**: Every situation in feature 001's message catalogue is reachable in the running app and shows its message and at least one of its actions — 100% coverage, with a test per situation.
- **SC-009**: A first-time user reaches a title's chapter list within 60 seconds of first launch without opening a settings screen, and without encountering the words "extension" or "repository" — verified by a scripted first-run journey, not by opinion.
- **SC-010**: All five controls from feature 001 are reachable from a fresh install using touch alone and using a keyboard alone.
- **SC-011**: Every screen renders correctly at the platform's largest system font size, with no clipping, overlap or loss of function — verified by a golden image per screen per theme at that size.

## Assumptions

- The direction was chosen from three drafted alternatives rather than from a description, and the two rejected ones are kept as a record rather than deleted, so a later change of direction starts from something seen rather than from scratch.
- Ambient theming being the most structurally invasive of the three directions is the reason it is safe to pick: an abstraction that carries it carries the simpler ones by turning treatments off. Choosing a simpler direction first and adding ambient later would have been the rebuild.
- The app is dark by default, following the platform setting where one is expressed. Manga is read as images on a surface, and a bright interface around a dark page is a worse frame for it.
- Content comes from feature 001 through its existing contract; this feature adds no data source, no network call and no persistence of its own beyond the settings the five controls write.
- Search runs against one source at a time, with a visible source picker. Searching every enabled source at once is a genuinely different feature — it needs result grouping, per-source failure, and results that arrive progressively — and feature 001's contract is per-source by design. The placeholder text in the drafted mockups reads "Search every source", which overstates what this feature delivers and will be corrected when the surface is built.
- "Surface" and "screen" mean the same thing throughout these documents; "surface" is the canonical term because some of them are regions rather than whole screens.
- The reader itself — the page-turning surface — is deliberately not here. It is the screen where Principle IV is decided, and mixing it with the founding of a design system would make two demanding things into one impossible one.
- The library is not here either. Browse is the home surface for now, and a library surface will be added when saved titles exist to put in it.
- Golden-image tests are the mechanism for judging that a screen looks right, accepting that they detect change rather than beauty; beauty is judged by a person, and the tests exist so that a person's judgement is not silently undone later.
- Sources of content for screenshots and tests are the recorded fixtures from feature 001, so the design can be iterated with no reachable source.
- The living-room profile is deferred rather than dropped. The constitution keeps television and gamepad in scope, and deferring the build while requiring the focus model now is what makes that promise cheap to keep instead of expensive to discover.
- "Big Picture inspired" governs composition — hero, shelves, storefront, explicit focus — and not visual style. Its own look belongs to another product.
