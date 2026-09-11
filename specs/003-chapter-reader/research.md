# Research: The reader

**Feature**: `003-chapter-reader` | **Date**: 2026-09-11

Eleven decisions. The ones that matter are R1 (how a durability claim is
actually kept), R4 (the gesture conflict that every comic reader has),
R7 (how a missed budget becomes visible without telemetry) and R11 (the
thing this plan cannot do).

---

## R1 — Keeping "loses no more than one page"

**Decision**: write the reading position on **every page change**, through
drift's background isolate, without awaiting it on the UI path. No
debounce, no timer, no flush-on-pause.

**Rationale**: the requirement is a durability claim about an *abrupt*
termination — a kill, a crash, a battery reaching zero. None of those run
a lifecycle callback, so any design that batches writes and flushes them
"when the app is backgrounded" satisfies the pleasant case and fails the
one the requirement was written for. The only way to lose at most one page
is for page *n* to be durable before page *n+1* is shown.

The cost is a SQLite write per page turn. That is affordable precisely
because it is not on the UI isolate: `NativeDatabase.createInBackground`
is already how this app opens its database, so the write costs the UI
thread a message send. A page turn is also not a frequent event by
machine standards — a fast reader turns a page every second or two, not
every frame.

**Alternatives considered**:
- *Debounce 500 ms, flush on lifecycle change*: the usual pattern, and it
  loses the whole debounce window on a kill. Rejected because it fails the
  requirement in exactly the case the requirement names.
- *Write on chapter change only*: loses a whole chapter. Not a candidate.
- *Write to a file, reconcile into the database later*: two stores, one
  truth, and the reconciliation is a second thing that can be wrong.

---

## R2 — Two surfaces, one page list

**Decision**: `PageView.builder` for paged mode, `ListView.builder` for
continuous, both over the same list of page references, with the mode
choosing the widget.

**Rationale**: they are genuinely different scroll behaviours — one
snaps and has a discrete index, the other is free and has an offset —
and the SDK already has a correct, lazy, well-tested implementation of
each. Writing one surface that does both means reimplementing snapping,
and the reason to reimplement snapping is never good enough.

Both are lazy, which is what keeps a two-hundred-page chapter from
building two hundred widgets.

**Alternatives considered**:
- *One `CustomScrollView` with a snapping physics for paged mode*: fewer
  code paths and a worse page turn; the feel of a page turn is most of
  what this screen is judged on.
- *A third-party reader package*: none is maintained to the standard the
  rest of this project holds, and the surface is small enough that owning
  it is cheaper than tracking someone else's.

---

## R3 — Reading direction

**Decision**: `PageView.reverse` for right-to-left, and the same flag
drives the tap zones, the keyboard mapping and the direction of any
motion.

**Rationale**: one value, read in four places, so the gesture, the key,
the animation and the scroll can never disagree. The way this is normally
got wrong is that the scroll is reversed and the tap zones are not, and
the reader ends up turning the page backwards by tapping forwards.

**Not chosen**: `Directionality`. It would reverse the chrome's layout
too, and a Spanish-reading person reading a Japanese comic wants the
pages reversed and the interface not.

---

## R4 — Zoom and pan against the page turn

**Decision**: `InteractiveViewer` per page inside the `PageView`, with the
page view's scrolling disabled while a page is zoomed beyond its fit
scale, and re-enabled when it returns to fit.

**Rationale**: this is the conflict every comic reader has. At fit scale
a horizontal drag can only mean "turn the page"; zoomed in, the same drag
can only mean "pan". Deciding by zoom state rather than by gesture
arbitration makes the rule explainable to a person — *if you are zoomed
in, dragging moves the page* — and testable as a state rather than as a
race.

The edge it leaves: at exactly fit scale after a pinch out and back,
whether the reader can turn the page depends on floating-point equality.
The fix is a tolerance, and the tolerance is a number the tests pin down.

**Alternatives considered**:
- *Gesture arena arbitration between the two recognisers*: correct in
  principle and, in every implementation of it, the source of "sometimes
  it turns the page when I meant to pan".
- *Zoom only through a separate mode*: fewer conflicts and a mode nobody
  will discover.

---

## R5 — Preloading 3 forward and 1 back

**Decision**: an explicit preloader that calls `precacheImage` on the
page references around the current index, holding a `CancellationToken`
per chapter that is cancelled on chapter change and on leaving the reader.

**Rationale**: the requirement names a number, so the number has to be
somewhere a test can read it. Relying on the scroll view's own cache
extent would satisfy it by accident on some devices and not others, and
would give nothing to cancel — which FR-018 requires explicitly.

Preloading goes through the same `HostImage` provider as display, so it
uses the page-image lane, the rate limiter and the per-source headers
rather than opening a second path to the network.

**Alternatives considered**:
- *`cacheExtent` on the scroll view*: emergent, unmeasurable, uncancellable.
- *Preload the whole chapter*: two hundred pages against a 96 MB ceiling
  is a cache that thrashes from the first page.

---

## R6 — The 96 MB ceiling

**Decision**: set `PaintingBinding.instance.imageCache.maximumSizeBytes`
to 96 MB once, at start-up, from `lib/design/image/decoded_cache.dart`.

**Rationale**: the app currently sets nothing, so it runs on Flutter's
100 MB default — which is the situation FR-020a names: a default
inherited and called a ceiling. Declaring it makes it a decision, puts it
where a reader of the code will find it, and makes the eviction test
meaningful.

It is set at start-up rather than when the reader opens, because a
ceiling that only applies while one screen is open is not a ceiling.

**Measurement**: a test that decodes pages until the cache is over the
limit and asserts `imageCache.currentSizeBytes` stays under it, and that
the earliest page was evicted.

---

## R7 — Making a missed budget visible without telemetry

**Decision**: the reader records budget misses to the **existing
denied-capability log**, which already has a screen, is local, and is
excluded from the backup. No new store, no counters, no telemetry.

**Rationale**: Principle VII forbids telemetry by default and a server of
our own, and Principle IV says a measured regression blocks delivery. Those
two together mean the measurement has to happen locally and has to be
visible to *somebody* — otherwise "measured" means "measured in CI on a
device nobody has", and a budget nobody can observe on a real phone is a
budget that quietly stops holding.

The denied-capability log is already the place this app puts "something
happened that you might want to know about, and no source wrote this
text". A first-page fetch that took 4 seconds belongs there for the same
reason a blocked capability does.

Deliberately **not** recorded: per-frame timings. Recording every frame
that misses budget on a slow device would fill the log with thousands of
entries and drown the thing the log is for. Only the two coarse ones —
first page over 1500 ms, and a chapter where a page turn was visibly
delayed — and both rate-limited to once per chapter.

**Alternatives considered**:
- *Nothing at all*: the constitution's budgets then exist only in CI, on
  hardware the project does not have.
- *A new diagnostics store with counters and histograms*: more truthful
  and it is telemetry with the network turned off, which is the shape
  Principle VII is suspicious of.

---

## R8 — The chapter sequence

**Decision**: the reader holds the chapter list for the current title,
fetched once when the reader opens and reused for every boundary, with
the current chapter's index in it.

**Rationale**: FR-007 and FR-008 need to know what is next and previous.
Asking the source at every boundary would put a metadata request — paced
at one per second by the rate limiter — between finishing one chapter and
starting the next, which is the moment the reader is least willing to
wait.

It comes from the chapter list the detail screen already fetched, so in
the normal path it is a cache hit rather than a request.

**Consequence recorded**: the list is a snapshot. A chapter published
while the reader is open will not appear until the reader is reopened.
That is acceptable and the alternative — refetching at each boundary —
costs a wait at the worst moment to buy freshness nobody asked for.

---

## R9 — Schema v3 and the two tables

**Decision**: two tables, `ReadingPositions` (one row per chapter ever
opened) and `ReadingPreferences` (one row per title configured), added in
a v2 → v3 migration tested forward against data a v2 build wrote.

**Rationale**: Principle IX requires the migration to be tested against
real data from the previous version, and the project already has that
test shape from `migration_test`. Two tables rather than one because they
have different lifetimes and different keys: a position is per chapter
and written constantly, a preference is per title and written rarely.

Read state lives on the position row rather than in a third table:
"finished" is a property of how far the position got.

**Backup**: both join the export (Principle VII, gate 8). Positions are
the thing a person would be most upset to lose, and the backup format is
already versioned so adding to it is a version bump and a reader that
tolerates the older shape.

---

## R10 — The three tap zones

**Decision**: side bands of 30% of the width each, centre band of 40%,
measured from the token system's spacing scale rather than hard-coded,
and mirrored by reading direction.

**Rationale**: the clarification chose a central band and left its size
open. 40% is wide enough to hit without aiming and leaves each turn zone
wider than a thumb. The numbers come from tokens because everything
visual in this project does, and because the density profile should be
able to change them: a 40% band at desk distance with a mouse is not the
same decision as on a phone.

In continuous mode there is no turn gesture, so the whole surface
summons the chrome (FR-029b) and the zones do not exist.

---

## R11 — What this plan cannot do

**Decision**: build the harness for SC-002 and SC-003, run it wherever it
can run, and **withhold the verdict**.

**Rationale**: Principle IV states its budgets against a physical low-end
Android device. The project has an emulator and an iPhone 11, and both
flatter the app in different ways. Feature 002 established the shape of
this answer: the harness exists, the numbers are printed, the assertion
is skipped where the build cannot support a verdict, and the gap is
recorded rather than papered over with a number from the wrong machine.

Reporting an emulator figure as if it settled a constitutional budget is
how a budget stops being a budget.

**What follows from it**: the tasks for SC-002 and SC-003 are complete
when the harness runs and reports, not when a number is under a
threshold. The threshold is checked the day the device exists, and that
is a task that stays open.
