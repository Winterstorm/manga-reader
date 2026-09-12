# Feature Specification: The reader

**Feature Branch**: `003-chapter-reader`
**Created**: 2026-09-11
**Status**: Draft
**Input**: User description: "The reader: the screen where a chapter is actually read. Opening a chapter from the chapter list, seeing its pages, turning them, and coming back later to where reading stopped. Continuous vertical scrolling for webtoons and paged turning in both directions, right-to-left as the default with the option to change orientation, remembered per title. Chapter-to-chapter continuation without leaving the reader. Reading progress as first-class local data. Principle IV budgets as functional requirements. Every source failure surfaced from the message catalogue. Keyboard and directional-pad page turns, screen reader semantics. Out of scope: downloads for offline reading, the library, progress synchronisation, per-page image processing."

## Clarifications

### Session 2026-09-11

- Q: Reading position is described both as one per title and as a per-chapter read flag. Which is stored? → A: Per-chapter position only; "continue this title" is derived from the most recently read chapter, not stored separately.
- Q: In continuous mode, does the next chapter chain on seamlessly or does reading stop at the chapter boundary? → A: Both modes stop at the boundary and offer the next chapter explicitly.
- Q: The decoded image cache needs a configured ceiling to be verifiable. In what unit, and what value? → A: Megabytes, fixed and conservative: 96 MB.
- Q: FR-029 requires a deliberate gesture for the chrome, but in paged mode a tap already turns the page. Which gesture? → A: A tap in a central band; the side bands turn the page.
- Q: FR-014 marks a chapter read at its last page. What happens to earlier chapters that were skipped? → A: They are marked read too, implicitly, when a later chapter is finished.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Read a chapter (Priority: P1)

Someone taps a chapter in a title's chapter list and reads it. Pages appear,
they turn them in the direction the work is meant to be read, and they can
tell where they are in the chapter. Nothing else in this feature matters if
this does not work.

**Why this priority**: This is the product. Every other feature in the
project exists to get a person to this screen. The app currently finds a
chapter and cannot open one, so this story is the difference between a
catalogue browser and a reader.

**Independent Test**: Open a chapter from the chapter list and read it from
the first page to the last, in both page directions, without touching any
other part of the app.

**Acceptance Scenarios**:

1. **Given** a chapter list, **When** a chapter is opened, **Then** its
   first page is on screen and the reader shows which page of how many.
2. **Given** a page on screen, **When** the reader turns forward, **Then**
   the next page in reading order appears.
3. **Given** a right-to-left title, **When** the reader turns forward,
   **Then** the page that appears is the one a manga reader expects — the
   gesture and the direction agree.
4. **Given** the last page of a chapter, **When** the reader turns forward,
   **Then** they are told they have reached the end rather than nothing
   happening.
5. **Given** a page larger than the screen, **When** it is zoomed and
   panned, **Then** the page turn gesture does not fight the pan.

---

### User Story 2 - Come back to where reading stopped (Priority: P2)

Someone stops reading — closes the app, is interrupted, runs out of battery
— and later opens the same title. They continue from the page they were on,
not from the beginning.

**Why this priority**: Reading a manga takes weeks. A reader that forgets
where you were makes every session start with a search through pages you
have already read, which is the single most irritating failure a reader can
have. It is second only to being able to read at all.

**Independent Test**: Read to page 7 of a chapter, kill the process
abruptly, reopen the title, and confirm the reader resumes at page 7 or 6 —
never at page 1.

**Acceptance Scenarios**:

1. **Given** a chapter read to page 7, **When** the reader returns to that
   chapter, **Then** it opens at page 7.
2. **Given** a chapter being read, **When** the process is killed without
   warning, **Then** at most one page of progress is lost.
3. **Given** a chapter read to its last page, **When** the chapter list is
   shown, **Then** that chapter is marked as read.
6. **Given** chapters 1 to 39 unread and chapter 40 finished, **When** the
   chapter list is shown, **Then** 1 to 39 are marked read as well.
7. **Given** a chapter marked read, **When** the reader marks it unread,
   **Then** it is unread and stays that way.
4. **Given** a title with progress, **When** it is opened, **Then** the
   reader offers to continue from the chapter and page where reading
   stopped — the most recently read chapter, not the furthest one.
5. **Given** chapter 5 read and then chapter 3 read, **When** the title is
   resumed, **Then** it continues in chapter 3.

---

### User Story 3 - Keep reading into the next chapter (Priority: P3)

Someone reaches the end of a chapter and keeps reading. The next chapter
begins without a trip back to the chapter list.

**Why this priority**: Reading several chapters in a sitting is the normal
case, not the exception. Returning to a list between every chapter turns a
reading session into a navigation session.

**Independent Test**: Read to the end of a chapter and continue into the
next, then back into the previous, without leaving the reader — in both
reading modes, since both stop at the boundary.

**Acceptance Scenarios**:

1. **Given** the last page of a chapter that has a successor, **When** the
   reader continues, **Then** the next chapter opens at its first page.
2. **Given** the first page of a chapter that has a predecessor, **When**
   the reader goes back, **Then** the previous chapter opens at its last
   page.
3. **Given** the last chapter of a title, **When** the reader reaches its
   end, **Then** they are told there is nothing after it and offered a way
   back to the title.
4. **Given** a chapter change, **When** it happens, **Then** work started
   for the previous chapter stops rather than competing with the new one.

---

### User Story 4 - Read the way this work is meant to be read (Priority: P4)

Manga reads right to left, Western comics read left to right, and webtoons
scroll continuously. Someone sets how a title reads and the app remembers
it for that title.

**Why this priority**: The default is right to left because this is a manga
reader, but a reader who cannot change it is stuck reading half their
catalogue backwards. Remembering per title matters because the setting is a
property of the work, not of the person.

**Independent Test**: Change a title's reading mode and direction while
reading, confirm the current page is kept, leave and return, and confirm the
choice persisted for that title and did not leak to another.

**Acceptance Scenarios**:

1. **Given** a title never configured, **When** it is opened, **Then** it
   reads right to left in paged mode.
2. **Given** a title being read, **When** the mode or direction is changed,
   **Then** the reader stays on the same page rather than jumping.
3. **Given** a title configured left to right, **When** a different title is
   opened, **Then** that title is unaffected.
4. **Given** continuous mode, **When** a chapter is read, **Then** pages
   follow one another without a turn gesture and the position indicator
   still says where the reader is.
5. **Given** continuous mode at the end of a chapter, **When** scrolling
   continues, **Then** reading stops at the boundary and the next chapter
   is offered, rather than the next chapter appearing in the same scroll.

---

### User Story 5 - A page that will not load is not a dead end (Priority: P5)

Something fails mid-chapter: one page will not load, the connection drops,
the source stops answering. The reader says what happened, keeps what it
already has, and offers a way on.

**Why this priority**: Failures mid-chapter are ordinary — a phone on a
train loses signal several times an hour. A reader that discards a loaded
chapter because page nine failed has turned a momentary problem into a lost
session.

**Independent Test**: Force each failure the source contract can produce
while a chapter is open, and confirm the pages already loaded stay readable
and the message names the situation.

**Acceptance Scenarios**:

1. **Given** a chapter with pages loaded, **When** one page fails, **Then**
   that page shows what happened and the rest stay readable.
2. **Given** a failed page, **When** the reader retries it, **Then** only
   that page is fetched again.
3. **Given** a chapter whose pages come back empty, **When** it is opened,
   **Then** the reader says the chapter has no pages rather than showing a
   blank screen.
4. **Given** the connection lost mid-chapter, **When** the reader turns to
   an unloaded page, **Then** it says the device is offline and the pages
   already loaded remain readable.

---

### User Story 6 - Read without a thumb (Priority: P6)

Someone reads with a keyboard, a directional pad, or a screen reader. Every
page turn, every control and every state is reachable and named.

**Why this priority**: The desktop and living-room profiles built in
feature 002 are worth nothing in the one screen where the user spends
ninety-five per cent of their time. It is last only because the touch path
must exist first.

**Independent Test**: Read a chapter start to finish with a keyboard alone,
then with a screen reader running, without touching the screen.

**Acceptance Scenarios**:

1. **Given** the reader open, **When** the forward key is pressed, **Then**
   the page turns in the title's reading direction.
2. **Given** the reader open with a directional pad, **When** a direction is
   pressed, **Then** the same intent is produced as the equivalent key.
3. **Given** a screen reader, **When** a page is shown, **Then** it is
   announced with its position in the chapter.
4. **Given** the chrome hidden, **When** it is summoned by keyboard,
   **Then** every control in it is reachable in a stable order.

---

### Edge Cases

- What happens when a chapter has exactly one page? Forward from it is the
  end of the chapter, and back from it is the previous chapter.
- What happens when a reader deliberately jumps to the newest chapter of a
  long-running title — is marking the previous three hundred as read the
  right answer, and how easily can it be undone?
- What happens when a tap lands on the boundary between the central band
  and a page-turn band — and does that boundary move when the reader zooms?
- What happens when a page's dimensions are unknown until it loads? The
  space is reserved so that a page arriving does not move the one being
  read.
- What happens when pages have wildly different aspect ratios in one
  chapter — a double-page spread among single pages?
- What happens when the reader is opened on a chapter whose source has since
  been disabled or removed?
- What happens when the same title is open and its reading mode is changed
  from a settings screen elsewhere?
- What happens when a chapter is very long — several hundred pages — in
  continuous mode? The chapter boundary is the only stop, so a single long
  chapter is the worst case for the decoded-image ceiling.
- What happens when the device rotates mid-page, or the window is resized on
  a desktop?
- What happens when the reader is left open for hours and the process is
  suspended and resumed?
- What happens when the reader reaches the end of the last chapter of a
  title that is still ongoing, versus one that is completed?
- What happens when two pages fail and one succeeds between them?

Two of these are deliberately answered without their own work, and the
reasoning is recorded so it is a decision rather than an omission:

- **A double-page spread among single pages** is a wide page. It needs no
  special handling in either mode; what it costs is decoded bytes, and that
  cost is bounded by the 96 MB ceiling — so it belongs in the ceiling's test
  corpus rather than in a feature of its own.
- **A chapter whose source has since been removed** reaches the nullable
  source path feature 002 already built, which renders the catalogue's
  "no sources" state rather than throwing. It is asserted where the other
  failures are, not designed again.

## Empty States, Errors and Fallbacks *(mandatory — Principle III)*

All wording comes from feature 001's message catalogue. The reader invents
none of its own. Two situations below are **not yet in that catalogue** and
must be added to it rather than written here, which is recorded as FR-030.

| Situation | What the user sees | Action offered |
|-----------|--------------------|----------------|
| No data yet (first use) | Not applicable: the reader is only reachable from a chapter that exists | — |
| No results for their search or filter | Not applicable: the reader does not search | — |
| No network connection | "You're offline" — the catalogue's existing wording. Pages already loaded stay readable and the failed page says which it is | Try again; open downloads |
| The source returns an error or does not respond | "{source} isn't responding" — existing wording, on the page that failed, not over the chapter | Try again; use another source |
| The user has installed no extensions | Not applicable: unreachable from a chapter | — |
| **A chapter whose pages come back empty** | The chapter exists and has nothing in it — a real and common state for a just-published chapter | Back to the chapter list; try again |
| **The last chapter of a title** | Reading has reached the end of what this source has | Back to the title |
| A single page that will not load | The page's own space says it failed and why, at the size the page would have occupied | Retry this page |
| The source is asking us to slow down | Existing throttling wording, with the wait stated | Waiting automatically |
| The source now requires verification or sign-in | Existing wording; reading stops at the last page obtained rather than the chapter being discarded | Continue; use another source |

## Non-Functional Budgets *(mandatory — Principle IV)*

These are the constitution's numbers, not new ones. Principle IV makes them
functional requirements, and states that a measured regression against any
of them blocks delivery of the feature that caused it.

- **Latency**: from tapping a chapter to its first page being readable, p95
  under 1500 ms on a normal network. From a page turn over already-preloaded
  content to the next page being on screen: no perceptible delay, bounded by
  the frame budget below rather than by a separate latency number.
- **Frames**: page turns over preloaded content drop no frames. p99 frame
  build and raster inside the device's refresh budget — 16.6 ms at 60 Hz,
  8.3 ms at 120 Hz — and the reader honours high refresh rates where they
  exist.
- **Memory**: at least 3 pages preloaded forward and 1 backward, cancelled
  on chapter change. Pages decoded at presentation resolution, never at
  native resolution. The decoded image cache is capped at **96 MB** —
  declared by the app, not inherited from a framework default — which is
  roughly ten to twelve pages at presentation resolution and leaves room
  under the platform's own limit on a low-end phone. Pages far from the
  reading position are released.
- **Offline behaviour**: pages already loaded stay readable with no network.
  Reading position persists such that an abrupt process kill loses no more
  than one page. Downloading a chapter for offline reading is out of scope
  for this feature.
- **Measurement method**: latency and frame budgets measured with the
  project's existing performance harness on a physical low-end Android
  device, scripted rather than hand-driven so two runs are comparable. The
  cache ceiling verified by a test that fills it and asserts eviction. The
  progress guarantee verified by killing the process rather than by
  reasoning about it.

## Requirements *(mandatory)*

### Functional Requirements

**Reading a chapter**

- **FR-001**: The reader MUST display the pages of a chapter in the order
  the source returned them.
- **FR-002**: The reader MUST support paged turning and continuous vertical
  scrolling, and MUST allow switching between them for a title.
- **FR-003**: Paged mode MUST support both right-to-left and left-to-right
  reading, and the turn gesture, the keyboard, and the animation direction
  MUST all agree with the setting.
- **FR-003a**: A title never configured MUST read right to left in paged
  mode.
- **FR-003b**: Changing mode or direction while reading MUST keep the reader
  on the page they were on.
- **FR-004**: The reader MUST show the current position in the chapter and
  the chapter's length.
- **FR-005**: Paged mode MUST support zoom and pan on a page, and panning
  MUST NOT be mistaken for a page turn.
- **FR-006**: The reader MUST reserve each page's space before it loads, so
  that a page arriving does not move the page being read.

**Continuing**

- **FR-007**: Reaching the end of a chapter MUST offer the next chapter
  without returning to the chapter list. **Both modes stop at the boundary
  and require a deliberate act to continue**: continuous mode does not
  chain the next chapter into the same scroll.
- **FR-008**: Reaching the start of a chapter MUST offer the previous
  chapter, opening at its last page.
- **FR-009**: The last chapter MUST say so and offer a way back to the
  title, rather than silently doing nothing.
- **FR-010**: A chapter change MUST cancel work started for the chapter
  being left.

**Remembering**

- **FR-011**: The reader MUST persist a reading position — chapter, page
  and time — for every chapter opened, as local data. It MUST NOT keep a
  separate per-title pointer: where a title is resumed from MUST be derived
  from those positions, so the two can never disagree.
- **FR-012**: An abrupt process termination MUST lose no more than one page
  of progress.
- **FR-013**: Reopening a chapter MUST resume at the page stored for that
  chapter, including a chapter returned to out of reading order.
- **FR-013a**: Resuming a title MUST open the chapter whose position was
  recorded most recently, at that position. Reading chapter 5 and then
  chapter 3 therefore resumes at chapter 3, which is where the reader
  actually was.
- **FR-014**: A chapter read to its end MUST be recorded as read, and the
  chapter list MUST show that.
- **FR-014a**: Finishing a chapter MUST also mark every earlier unread
  chapter of that title as read. Without it, reading from chapter 40
  onward leaves thirty-nine chapters marked unread for good, and "unread"
  stops meaning anything.
- **FR-014b**: Read state MUST be reversible: any chapter MUST be
  markable unread again, because FR-014a will sometimes be wrong — someone
  who deliberately jumps to the newest chapter has not read the rest.
- **FR-015**: Reading mode and direction MUST be stored per title and MUST
  NOT affect any other title.
- **FR-016**: Stored progress MUST survive an app update, and MUST be
  included in the exportable local data the constitution requires.

**Performance**

- **FR-017**: The reader MUST preload at least 3 pages forward and 1
  backward from the current page.
- **FR-018**: Preloading MUST be cancelled when the reader leaves a chapter
  — the named case of FR-010, kept separate because it is the one most
  easily forgotten.
- **FR-019**: Pages MUST be decoded at the resolution they are displayed at,
  never at their native resolution.
- **FR-020**: The decoded image cache MUST NOT exceed **96 MB**, and pages
  far from the reading position MUST be released to stay under it. The
  ceiling is in megabytes rather than in pages because megabytes are what a
  phone runs out of: a double-page spread decodes to several times what an
  ordinary page does, so a page count bounds nothing.
- **FR-020a**: The ceiling MUST be a declared value the app configures, not
  a framework default that happens to apply. A default inherited and called
  a ceiling is the thing Principle IV exists to prevent.
- **FR-021**: Page images MUST be fetched through the host's rate-limited
  client on the page-image lane, carrying the per-source request headers the
  source declares.

**Failing**

- **FR-022**: A page that fails MUST report the failure in its own space,
  and MUST NOT discard pages already loaded.
- **FR-023**: A failed page MUST be retryable on its own, without refetching
  the chapter.
- **FR-024**: Every failure the source contract can produce MUST be
  distinguishable in what the reader says and offers.
- **FR-025**: Nothing shown to a reader MUST contain a status code, an
  exception name or a stack trace.
**Reaching it without a thumb**

- **FR-026**: Page turns MUST be operable by keyboard and by directional
  pad, producing the same intent from both.
- **FR-027**: Every control in the reader MUST be reachable by keyboard in a
  stable order and MUST carry a name a screen reader can announce.
- **FR-028**: A page MUST be announced with its position in the chapter.
- **FR-029**: The reader's chrome MUST be hidden while reading and summoned
  by **a tap in a central band of the screen**, with the bands to either
  side turning the page. The three zones MUST be sized so that neither
  purpose steals the other's taps, and the page-turn zones MUST follow the
  title's reading direction.
- **FR-029a**: The chrome MUST also be summonable without a pointer, by
  keyboard and by directional pad, since the central band does not exist for
  a reader who has no thumb.
- **FR-029b**: In continuous mode there is no page-turn tap, so the whole
  surface MUST summon the chrome — a reader should not have to find a band
  that is only there to avoid a conflict that mode does not have.
- **FR-031**: All motion in the reader MUST be built through the design
  system's motion factory with a declared role, and MUST respect the
  platform's reduced-motion setting.

**Changing feature 001**

This is the only requirement here that edits a completed feature, so it
stands on its own rather than sitting between two about accessibility
where it would be read past.

- **FR-030**: Feature 001's message catalogue MUST gain the two situations
  the reader needs and does not have — a chapter with no pages, and the end
  of the last chapter — rather than the reader writing wording of its own.

### Key Entities

- **Reading position**: which chapter, which page, and when it was
  recorded. Local, durable, exportable. **One per chapter, and nothing
  per title**: "continue this title" is a question answered by the most
  recently recorded position among its chapters, not a second record that
  can disagree with them. Reopening any chapter — including one read long
  ago and returned to out of order — resumes where that chapter was left.
- **Reading preference**: how a title is read — mode and direction. Local,
  per title, independent of every other title.
- **Chapter reading session**: the chapter currently open, the pages
  obtained for it, which are loaded, which failed, and where the reader is
  within it. Transient; it does not outlive the reader being closed, except
  through the reading position it writes.
- **Page**: a reference obtained from the source contract — an address and
  whatever headers fetching it requires — plus, once loaded, an image with
  known dimensions.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A reader can open a chapter and read it from first page to
  last without leaving the reader.
- **SC-002**: From tapping a chapter to its first page being readable, p95
  is under 1500 ms on a normal network, measured on a physical low-end
  Android device.
- **SC-003**: Turning a page over preloaded content drops no frames, with
  p99 frame build and raster inside the device's refresh budget.
- **SC-004**: Killing the process while reading loses at most one page of
  position, verified by killing it rather than by reasoning about it.
- **SC-005**: Reading five consecutive chapters in one session requires no
  return to the chapter list.
- **SC-006**: Every situation the source contract can produce is reachable
  in the reader and shows its catalogue message with at least one action.
- **SC-007**: A chapter can be read start to finish with a keyboard alone,
  and again with a screen reader alone.
- **SC-008**: Reading a chapter of two hundred pages, one of them a
  double-width spread, never exceeds 96 MB of decoded images — verified by
  a test that fills the cache and asserts eviction rather than by
  inspection.
- **SC-013**: Every page image is requested on the page-image lane with the
  source's declared headers, and decoded at the size it is displayed at.
  Verified structurally, because a second image path added later would
  satisfy every other criterion here while routing the reader around the
  rate limiting the constitution requires.
- **SC-009**: A title's reading mode and direction survive closing the app
  and do not affect any other title.
- **SC-011**: Reading several chapters of one title out of order and then
  resuming it continues from the chapter last read, and each chapter
  reopened individually continues from its own page.
- **SC-012**: Finishing one chapter of a title with many earlier unread
  chapters leaves none of them marked unread, and any of them can be set
  back to unread.
- **SC-010**: With every treatment of the design system set to neutral, and
  with reduced motion on, the reader remains fully usable.

## Assumptions

- **Pages come from the source contract as it stands.** Feature 001's
  `pages` call returns references in reading order with the headers needed
  to fetch them, and that is taken as sufficient. No change to the source
  contract is assumed.
- **Reading order is the source's order.** The reader does not reorder,
  deduplicate or infer page numbers. Whatever the source returned is what is
  shown, in that sequence.
- **Reading direction is a property of the title, not of the source.** A
  source may carry both manga and Western comics. Storing the setting per
  title rather than per source is the safer default, at the cost of setting
  it more than once for a reader with a consistent library.
- **Right to left is the default because this is a manga reader.** Deriving
  it from a source's declared language or country was considered and
  rejected: it is cleverer, and it fails silently on the titles that do not
  match their metadata.
- **Progress is local and unsynchronised.** No tracking service, no account,
  consistent with the constitution's "no backend of our own". It is included
  in the exportable local data so a reader is not locked in.
- **Offline reading means pages already fetched, not downloaded chapters.**
  Downloading is a separate feature; this one must simply not make it harder.
- **Exactly one chapter is open at a time, in both reading modes.** Chaining
  the next chapter into a continuous scroll was considered and rejected: it
  costs webtoon readers a gesture per chapter, and it buys a reader that has
  no single open chapter — which would spread preloading, cancellation and
  progress recording across two chapters at once, where the hardest defects
  live. The gesture is the price of a reader whose state is always
  unambiguous.
- **The design system and its motion, focus and density machinery exist**
  and are used as they are. The reader adds no new visual primitives.
- **Implicit read-up-to is worth its false positives.** Marking earlier
  chapters read when a later one is finished will occasionally be wrong,
  and the wrongness is visible, immediate and undoable. The alternative —
  marking only what was actually finished — is right every time and leaves
  a permanent debris of unread chapters nobody will ever open, which
  quietly empties the word "unread" of meaning. A reversible mistake beats
  an accumulating one.
- **The central band is a convention, not a discoverable affordance.** It is
  what Tachiyomi and most comic readers do, so a reader arriving from one
  will find it immediately and a reader arriving from nothing will not.
  Showing the chrome briefly when a chapter opens was considered as a way to
  teach it and rejected for now: it puts the interface over the artwork in
  the first seconds of every chapter, which is the opposite of what this
  screen is for. If first-time readers are seen to struggle, that is the
  cheap fix.
- **96 MB is a chosen number, not a measured one.** It was picked to sit
  well under the platform's own limit on a low-end phone while holding
  enough pages for the 3-forward-1-back preload with margin. Like the
  constitution's other initial budgets it is a reasoned target, and the
  first real low-end device may move it — with a recorded amendment, not
  with a quiet edit.
- **The measurement device does not exist yet.** Principle IV's budgets are
  stated against a physical low-end Android device, and the project has none.
  The harness is built and the verdict waits, which is the same position
  feature 002 recorded rather than hid.
