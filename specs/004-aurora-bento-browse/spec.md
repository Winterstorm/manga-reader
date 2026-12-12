# Feature Specification: Aurora Treatment and Bento Highlights on Browse

**Feature Branch**: `004-aurora-bento-browse`  
**Created**: 2026-12-11  
**Status**: Draft  
**Input**: User description: "Aurora ambient treatment and a Bento highlights block on Browse: the ambient tint rendered as soft diffused colour fields taken from the featured cover, as one more independently addressable treatment with a neutral value; and the top of Browse reorganised into a Bento grid holding the featured title, the number one of Popular this week, the most recently updated title, and Continue reading, with the horizontal shelves below starting from their second entry. Bento does not apply to the chapter list or the library. Every spacing, radius and size comes from existing design tokens."

## Clarifications

### Session 2026-12-11

- Q: Today the featured title is the number one of Popular this week, so a separate "#1 Popular" cell would show the same title twice. How is the featured title chosen? → A: By a curation rule built from data Browse already has: the highest-ranked title in Popular this week that also appears in Recently updated — popular *and* with a new chapter. When that title is the number one itself, or no title is in both listings, the featured title is the number one, labelled as such, and there is no separate Popular cell (FR-002, FR-002a). Rotating or arbitrary choices were rejected: curation needs a criterion a reader could guess, and this one costs no extra request.

### Session 2026-12-12

- Q: After seeing Aurora built as a faint tint from the featured cover, the reader pointed at what they had meant: an "Aurora UI" look — a pastel gradient ground, white rounded cards with soft tinted shadows, one vivid violet-to-magenta brand gradient used sparingly, colour-coded tags and a heavy rounded display face. A prototype of Browse and detail in light and dark was approved. Does the colour still come from covers? → A: No. The direction becomes Aurora UI with a fixed brand palette, in light and dark. The backdrop's colours are brand tokens, not derived from a cover; the cover-derived surface tint is turned off as a treatment (its neutral value) and kept addressable. A fixed palette gives the app an identity and does not compete with the covers, which already carry the colour on Browse. This amends feature 002's FR-003a and FR-005 and supersedes FR-018 here (User Story 4, FR-024 onwards).

## Context

Two directions were drafted side by side on 2026-12-11 as a throwaway canvas: the
current Browse composition with the Aurora treatment, and the same screen with its
top reorganised into a Bento block. The second was chosen. The canvas is a record of
what was seen, not a source of values: its spacing was illustrative and was later
redrawn on the design system's real tokens.

This feature changes how Browse is composed and adds one treatment to the ambient
direction feature 002 already chose. It does not change the direction itself.

**Relationship to earlier decisions.**

- *Constitution, composition (Big Picture adapted).* The hero, the horizontal shelves
  and the curated storefront feel all remain. The Bento block is the hero region
  grown to carry more than one highlight; the shelves are unchanged in kind. This is
  an adaptation within the composition language, not a replacement of it.
- *Feature 002, FR-006* ("a hero and horizontal shelves"). Still satisfied, and
  refined here: the hero becomes the largest cell of the highlights block.
- *Feature 002, FR-003a/FR-003b.* Aurora is expressed as a treatment with a neutral
  value, never in the structure of a screen. Turning it off is a data change.
- *Feature 003.* Continue reading reads the reading position feature 003 already
  stores. This feature writes none.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - The top of Browse says what matters today (Priority: P1)

Someone opens the app. Before scrolling, they see what the source is featuring, the
title that just got a new chapter, and — set apart by size — that these are the
highlights, with the ordinary shelves beneath. The most important thing is the
largest thing; nothing is the same size merely because a grid made it so.

**Why this priority**: it is the visible change the feature exists for, and it works
without either of the other stories: a Browse with a highlights block and no Aurora,
for a reader who has never opened a chapter, is complete.

**Independent Test**: with recorded content and no reading history, open Browse and
confirm the highlights block shows the featured title and the most recently updated
title as cells of different sizes, that the shelves begin after the entries already
shown above them, and that no title appears twice above the fold.

**Acceptance Scenarios**:

1. **Given** both listings have loaded, **When** Browse is shown on a phone, **Then** the highlights block appears above the shelves with the featured title as its largest cell and the most recently updated title as a smaller cell, and each cell says why it is there ("Trending · new chapter", "#1 Popular this week", "Just updated").
2. **Given** the third most popular title is the highest-ranked one that also has a new chapter, **When** Browse is shown, **Then** it is featured, and the number one has its own smaller cell.
3. **Given** no popular title appears in Recently updated, **When** Browse is shown, **Then** the number one is featured, labelled as the number one, with no separate Popular cell.
4. **Given** titles are shown in the highlights block, **When** the shelves they came from are drawn, **Then** those shelves leave them out and keep their own order for the rest, so no title is shown twice.
5. **Given** any highlight cell, **When** it is tapped, clicked, or activated with the keyboard, **Then** the title opens exactly as it would from a shelf tile, carrying its cover into the detail view.
6. **Given** the highlights block, **When** focus moves with arrow keys, **Then** it travels through the cells in reading order and leaves the block downward into the first shelf, never trapped.
7. **Given** a window wider than a phone, **When** Browse is shown, **Then** the block rearranges for the width rather than stretching phone-sized cells, and every cover keeps its proportions.

---

### User Story 2 - Pick up where reading stopped, from the first screen (Priority: P2)

Someone who was reading yesterday opens the app. On the first screen, without
opening the library or the title, there is a cell that names what they were reading,
which chapter, and how far into it; one tap takes them back to that page.

**Why this priority**: it turns Browse from a storefront into a place a returning
reader starts from, and it was singled out when the directions were compared. It
depends on the block from Story 1 and on feature 003's stored position, which is
why it is second.

**Independent Test**: with a stored reading position for a chapter part-way through,
open Browse and confirm the Continue reading cell names that title, that chapter and
the progress, and that activating it opens the reader on that page. With no stored
position, confirm the block shows no such cell and leaves no gap.

**Acceptance Scenarios**:

1. **Given** the reader stopped part-way through a chapter, **When** Browse is shown, **Then** a Continue reading cell names the title, the chapter and how far through it the reader got, in words and as a progress indicator that does not rely on colour alone.
2. **Given** that cell, **When** it is activated, **Then** the reader opens on the page where reading stopped, exactly as feature 003's resume does from the title.
3. **Given** the last chapter read was finished, **When** Browse is shown, **Then** the cell offers the next chapter of that title if one is known, and otherwise is not shown.
4. **Given** no reading position exists, **When** Browse is shown, **Then** no Continue reading cell is shown and the remaining cells fill the block without an empty space.
5. **Given** several titles have been read, **When** Browse is shown, **Then** the cell shows the one read most recently.

---

### User Story 3 - The screen takes its light from the featured cover (Priority: P3)

Behind the highlights, soft fields of colour taken from the featured cover glow
through the screen, so Browse feels lit by what it is showing. Text never sits
directly on the glow; it sits on surfaces that stay legible whatever the cover's
colours are. Someone who prefers a plain screen turns the effect off and loses
nothing but the effect.

**Why this priority**: it is the most visible part of the look, but the least
essential to using the app, and it is the one with real risk — contrast and frame
time — so it comes after the structure it decorates.

**Independent Test**: render Browse over the cover corpus (near-white, near-black,
highly saturated, and ordinary covers) with Aurora on and with it at its neutral
value; confirm every text pairing passes contrast in both, that the neutral render is
a coherent screen, and that scrolling holds the frame budget with Aurora on.

**Acceptance Scenarios**:

1. **Given** a featured title with a cover, **When** Browse is shown, **Then** soft colour fields derived from that cover appear behind the content, and no text or icon is drawn directly on them.
2. **Given** a cover from which no compliant colour can be derived, **When** Browse is shown, **Then** Aurora falls back to its neutral value rather than lowering legibility.
3. **Given** Aurora is turned off, **When** Browse is shown, **Then** the screen is the same screen on the neutral ground, complete and legible.
4. **Given** the featured title changes, **When** the new one is shown, **Then** the colour fields change by a transition that shows continuity, and with reduced motion on they change immediately.
5. **Given** a title's detail view, **When** it is shown, **Then** Aurora derives from that title's cover by the same rule, and the reader never shows it.

*Superseded in part by User Story 4 (2026-12-12): the fields' colours now come from the brand palette, not from a cover. Scenarios 1, 2 and 5 read "the brand's backdrop colours" for "colours derived from the cover"; everything else stands.*

---

### User Story 4 - A look of its own: Aurora UI (Priority: P2)

The app looks like itself on every screen: a soft pastel gradient behind
everything, content on white rounded cards (graphite on the dark theme) with
gentle tinted shadows, one vivid violet-to-magenta gradient reserved for the
few things that matter most — the Continue reading cell, a title's main action,
the active place in the navigation — and small coloured tags that say what a
cell is: new, just updated, ranked. In the dark it is the same look in deep
tones, not an inverted one. The reader stays plain.

**Why this priority**: it is what the reader asked for when they said the app
should look better than Mihon, and it was approved from a prototype. It comes
after the block it dresses (P1) and before the cover-derived light it replaces.

**Independent Test**: render Browse, detail, search and settings in light and
dark at default and largest font size; every text pairing — including white on
every stop of the brand gradient and each tag's ink on its own background —
passes WCAG AA, and the backdrop passes the same least-favourable-point gate as
feature 004's Aurora.

**Acceptance Scenarios**:

1. **Given** any screen but the reader, **When** it is shown, **Then** it sits on the brand backdrop, with content on cards from the brand palette.
2. **Given** the Continue reading cell, **When** Browse is shown, **Then** it is drawn on the brand gradient with white text and a white progress bar.
3. **Given** a highlight cell, **When** it is shown, **Then** its reason is a coloured tag with words — coral for a new chapter, mint for just updated, violet for a ranking — and never colour alone.
4. **Given** the dark theme, **When** any screen is shown, **Then** the same look appears in deep tones and every pairing still passes.
5. **Given** the reader, **When** a chapter is open, **Then** none of this appears.

---

### Edge Cases

- Only one listing loads (the other failed or is empty): the block shows the cells it
  can fill, says in place what failed for the other, and still has no hole.
- The featured title and the most recently updated title are the same title — likely,
  since the rule favours titles with a new chapter: it is shown once, as featured,
  and the Just updated cell takes the next most recent title.
- A shelf can lose more than its first entry to the block (the number one and the
  featured title both come from Popular): the shelf omits every title already shown
  above, keeping its own order for the rest.
- The title in Continue reading is also the featured title: both cells are shown,
  because they answer different questions — what the source features, and where the
  reader stopped.
- The reader last read something before this feature was installed: there is no
  stored name or cover for it, so no Continue reading cell is shown until that title
  is opened again (planning finding, research R3).
- The title in Continue reading comes from a source that is now disabled or
  unreachable: the cell is still shown from stored data, and activating it says the
  source is unavailable in place, with the catalogue's actions.
- A listing has a single entry, which the block already shows: its shelf is not
  drawn empty; it is omitted.
- A cover never loads: the cell keeps its size and shape, shows the title's name in
  the placeholder, and Aurora uses its neutral value.
- The largest system font size: cells grow taller rather than clipping, and the
  block may become a single column.
- A very narrow window: the block becomes a single column in the same order.

## Empty States, Errors and Fallbacks *(mandatory — Principle III)*

| Situation | What the user sees | Action offered |
|-----------|--------------------|----------------|
| No data yet (first use) | The block shows Featured and Just updated; no Continue reading cell, and no gap where it would be | None needed: the cells are the action |
| No results for their search or filter | Not applicable: this feature changes no search surface | — |
| No network connection | Cells drawn from cached listings show their age as feature 002 requires; Continue reading is shown from stored data; Aurora works from cached covers or falls back to neutral | The catalogue's offline actions, in place, for anything that could not be loaded |
| The source returns an error or does not respond | The cells that could be filled are shown; the failing part says what happened in place, in the catalogue's words | Retry, as the catalogue defines it |
| The user has installed no extensions | Unchanged from feature 002: the embedded default source is active from first launch, and the existing "no sources" state applies if it is disabled | Go to settings, as today |

## Non-Functional Budgets *(mandatory if it touches the reader, the network or image loading — Principle IV)*

- **Latency**: the highlights block adds no request to be *drawn*. It is drawn from
  the same two listings Browse already asks for, plus stored reading data. Up to two
  chapter-list requests then fill in chapter lines (FR-003a), on the rate-limited
  metadata lane, after the first paint. The
  first-shelf budget of feature 002 (p95 under 1000 ms from launch with content
  cached) applies to the first cell of the block.
- **Frames**: scrolling Browse with Aurora on holds the device's frame budget for p99
  of frames on the target low-end Android device — the same bar as feature 002's
  shelves. Aurora is drawn once per featured cover and does not animate while idle;
  a treatment that cannot meet this on a device is reduced on that device rather than
  allowed to drop frames.
- **Memory**: Aurora holds at most the colour fields for the featured cover and the
  one being transitioned to. Nothing it derives outlives the screen.
- **Offline behaviour**: as in the table above. Continue reading never needs the
  network to be shown.
- **Measurement method**: frame timing over scripted scroll runs with Aurora on and
  at neutral, on a real low-end Android device; widget tests for every state of the
  block; golden images of Browse under both direction configurations; automated
  contrast verification over the cover corpus.

## Requirements *(mandatory)*

### Functional Requirements

**The highlights block**

- **FR-001**: Browse MUST open with a highlights block above its shelves, in which cells differ in size according to importance. The featured title MUST be the largest cell.
- **FR-002**: The featured title MUST be the highest-ranked title in Popular this week that also appears in Recently updated, excluding the title shown in Continue reading. Its cell MUST say why it was chosen ("Trending · new chapter"), and SHOULD name the new chapter once it is known (FR-003a).
- **FR-002a**: When the title FR-002 selects is the number one of Popular this week, or when no title qualifies, the featured title MUST be the number one, labelled as the number one, and there MUST NOT be a separate Popular cell. Otherwise the number one MUST have a cell of its own, labelled "#1 Popular this week", smaller than the featured cell.
- **FR-002b**: The rule MUST be decided from the listings already loaded for Browse. Choosing the featured title MUST NOT cost a request of its own.
- **FR-003**: The block MUST include a Just updated cell showing the most recently updated title that is not already shown elsewhere in the block.
- **FR-003a**: The newest chapter and how long ago it appeared, for the featured and Just updated cells, MUST be filled in after the block is drawn and MUST NOT delay it. At most one chapter-list request per cell, at most two in all. A cell whose request fails or is cancelled MUST remain complete without the chapter line, and MUST NOT show an error for it. (The source's listings carry no chapter information — found during planning, research R2.)
- **FR-004**: Every cell MUST say in words why it is in the block, so that size is not the only signal of meaning.
- **FR-005**: A shelf MUST omit every title already shown in the block and keep its own order for the rest. A shelf left with no entries MUST be omitted rather than drawn empty.
- **FR-006**: A title MUST NOT appear more than once in the block, except the case in which the featured title is also the one being read, where both cells are shown (see Edge Cases).
- **FR-007**: Covers in the block MUST keep the proportions of a cover at every size. A cell wider than a cover MUST place the cover beside its text rather than cropping or stretching it.
- **FR-008**: Activating a cell MUST open its title exactly as a shelf tile does, including carrying the cover into the detail view.
- **FR-009**: The block MUST be reachable and traversable by touch, pointer and keyboard; directional focus MUST visit its cells in reading order and MUST leave the block toward the shelves without being trapped.
- **FR-010**: The block MUST adapt its arrangement to the window width — a single column on the narrowest windows, more columns on wider ones — and MUST NOT scale phone cells up to fill a wide window.
- **FR-011**: When a cell cannot be filled — a listing failed, is empty, or there is no reading position — the remaining cells MUST fill the block without leaving an empty space, and a failure MUST be stated in place.
- **FR-012**: The Bento arrangement MUST NOT be used for the chapter list or the library. Those are uniform lists in which no entry outranks another.

**Continue reading**

- **FR-013**: When a reading position exists, the block MUST include a Continue reading cell for the most recently read title, naming the title, the chapter, and the progress through it in words and as an indicator that does not rely on colour alone.
- **FR-014**: Activating Continue reading MUST open the reader on the stored page, by the same path as feature 003's resume.
- **FR-015**: When the most recently read chapter was finished, the cell MUST offer the next chapter if it is known, and otherwise MUST NOT be shown.
- **FR-016**: Continue reading MUST be shown from stored data alone, without waiting for the network.

**The Aurora treatment**

- **FR-017**: Aurora MUST be a treatment of the ambient direction, independently addressable, with a neutral value, as feature 002's FR-003b requires of every treatment. At its neutral value the screen MUST be complete and legible.
- **FR-018**: Aurora MUST derive its colours from the featured cover on Browse — or, while a cover there is focused or hovered, from that cover, as ambient tinting already does (feature 002, FR-005) — and from the title's cover on its detail view, by the same derivation and verification as ambient tinting (feature 002, FR-003c), and MUST fall back to neutral when a compliant result cannot be derived.
- **FR-019**: Text and icons MUST NOT be drawn directly on the Aurora fields. They MUST sit on surfaces whose contrast is verified against the least favourable point of the fields behind them.
- **FR-020**: Aurora MUST NOT appear in the reader.
- **FR-021**: Aurora MUST NOT move while idle. A change of featured cover MAY be shown by a transition, whose role is continuity; with reduced motion on, the change MUST be immediate.
- **FR-022**: The user MUST be able to turn Aurora off from settings, and the choice MUST be remembered.

**The Aurora UI direction** (User Story 4, 2026-12-12)

- **FR-024**: The visual direction MUST be Aurora UI: a fixed brand palette in light and dark; a fixed pastel backdrop behind every screen but the reader; content on cards from that palette with a large corner radius and a soft shadow tinted with the brand colour; one brand gradient reserved for the Continue reading cell, a title's primary action and the active navigation item; and semantic tag colours for new, just updated and ranked. It MUST be expressed as token values and treatments only, so feature 002's FR-003a and FR-003b — a direction is data, and neutral is coherent — still hold.
- **FR-025**: The backdrop's colours MUST come from brand tokens, not from a cover. This supersedes FR-018. The cover-derived surface tint (feature 002, FR-003c, FR-005) MUST be at its neutral value under this direction and MUST remain an addressable treatment.
- **FR-026**: Every text and icon pairing the direction introduces MUST meet WCAG AA, verified automatically: white on every stop of the brand gradient, each tag's ink on its own tag background, and every token pairing over the backdrop's least favourable point (FR-019).
- **FR-027**: A tag's colour MUST NOT be the only carrier of its meaning: every tag carries words.
- **FR-028**: Display text MUST use a heavy rounded face (Plus Jakarta Sans, SIL Open Font Licence) bundled with the app — never fetched — and body text stays Inter.
- **FR-029**: The reader MUST NOT take on the direction: no backdrop, no gradient, no brand colour behind pages (FR-020).

**Design system**

- **FR-023**: Every spacing, corner radius, cover size and proportion, colour and duration in the block and in Aurora MUST come from design tokens. Any value the drafted canvas used that has no token MUST become a token or be replaced by an existing one; none may be written into a screen.

### Key Entities

- **Highlights Block**: the region at the top of Browse that holds the highlight cells, arranged by importance and by window width.
- **Highlight Cell**: one highlighted title in the block, with a reason (Trending · new chapter, #1 Popular this week, Just updated, Continue reading), a size class, and the title it opens.
- **Featured Rule**: the criterion that picks the featured title from the loaded listings (FR-002, FR-002a), with its fallback.
- **Aurora Field**: the soft colour fields behind a screen, derived from one cover, with a neutral value and a verified contrast floor for the surfaces over it.
- **Reading Position** (feature 003, read only): the title, chapter and page where reading stopped, and when.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A returning reader reaches the page where they stopped in one tap from launching the app — verified by a scripted journey from a stored mid-chapter position.
- **SC-002**: With both listings available, no title appears twice above the fold on a phone, in 100% of renders over the recorded fixtures.
- **SC-003**: Every text-on-surface pairing on Browse and on the detail view meets WCAG AA with Aurora on, over the full cover corpus including near-white, near-black and highly saturated covers — zero failures, verified automatically.
- **SC-004**: Browse renders coherently with Aurora on and at neutral, verified by golden images of both, in light and dark, at default and largest font size.
- **SC-005**: Scrolling Browse with Aurora on holds the frame budget for p99 of frames on the target low-end Android device.
- **SC-006**: Every cell of the block is reachable and activatable with touch alone and with a keyboard alone, and directional focus leaves the block without being trapped — 100% of cells, verified by test.
- **SC-007**: Zero literal spacing, radius, size, colour or duration values in the new UI code, enforced by the existing check that fails the build.
- **SC-009**: Zero contrast failures across every pairing FR-026 names, in light and dark — verified by a unit test over the tokens.
- **SC-010**: Every screen but the reader is re-rendered in golden images under the new direction, light and dark, at default and largest font size.
- **SC-008**: For every combination of missing parts — no reading position, a failed listing, an empty listing — the block shows no empty space, verified by a widget test per combination.

## Assumptions

- **Follow-up, not in scope (research R2)**: the listings carry no chapter
  information, so the chapter line on a highlight cell costs up to two
  `chapters` requests after the block is drawn. An optional latest-chapter
  field in a listing entry would remove them. It is a change to the source
  contract of feature 001 and to every extension, so it belongs to a feature
  of its own.
- **Measured, not yet on a device**: frame timing with Aurora on was compared
  only on a host (quickstart.md, Recorded). A low-end Android measurement is
  still the release gate.
- The cover corpus feature 002 is still waiting for can be built now: the default
  source is reachable from the device again since the engine fix of 2026-12-11. This
  feature's contrast criterion and feature 002's last open task share that corpus.
- Only the most recently read title is offered in the block. A list of several titles
  in progress belongs to the library, which does not exist yet.
- "Recently updated" ordering comes from the source and is taken as given; the
  Just updated cell does not try to rank updates by importance.
- The Bento block is designed for touch and desktop now. The living-room profile
  remains a later layer: the block must be expressible there purely as token values
  and the existing directional focus, which FR-009 and FR-010 protect.
- The drafted canvas is kept as a record of the comparison and is not a specification
  of values; where it and the tokens disagree, the tokens win.
- Turning Aurora off is a user setting as well as a direction parameter, because a
  look that some people find distracting should be theirs to switch off without the
  whole ambient direction going with it.
