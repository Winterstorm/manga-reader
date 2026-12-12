# Research: Aurora Treatment and Bento Highlights on Browse

Each entry records a decision, why it was taken, and what was rejected.

## R1 — Choosing the highlights is a pure function

**Decision**: `selectHighlights(popular, latest, reading)` takes the two loaded
listings (in source order) and the most recent reading position with its
snapshot, and returns a `Highlights` value: the featured title and why, the
optional number-one cell, the optional Just updated cell, the optional
Continue reading cell, and the two shelves with every highlighted title
removed. It has no Flutter import and no I/O.

The rule, as the spec fixed it:

1. `reading` excluded from candidacy for featured (spec FR-002).
2. Featured = the first title of `popular` that also appears in `latest`.
3. If that is `popular[0]`, or nothing qualifies: featured = `popular[0]`,
   reason `numberOne`, no number-one cell. Otherwise featured reason
   `trendingNewChapter`, and `popular[0]` gets the number-one cell.
4. Just updated = the first title of `latest` not already in the block.
5. Shelves = each listing minus every title in the block, order kept; empty →
   omitted.
6. Continue reading is never deduplicated against featured (spec Edge Cases).

Titles are compared by `TitleId`, which includes the source, so the same work
from two sources is two titles — the same identity rule the rest of the app
uses.

**Rationale**: the rule is the part most likely to be argued about and changed;
as a pure function it is changed with a unit test beside it, and every
combination of missing listings (SC-008) is a table-driven test rather than a
widget test per case.

**Alternatives considered**: deciding inside the widget tree (untestable
without pumping widgets, and the rule would scatter across builders); a domain
service (the domain has no notion of a highlight, and adding one would make a
presentation choice look like a business rule).

## R2 — Chapter information for featured and Just updated is fetched after paint

**Finding**: the source's listings carry no chapter information. The recorded
"Latest Updates" page (`test/fixtures/recorded/weebcentral_latest.html`) lists
each title with its year, status and tags only. "Ch. 142 · 2 h ago" is not in
the data Browse loads.

**Decision**: after the block is drawn, request `chapters` for at most two
titles — the featured one when its reason is `trendingNewChapter`, and the Just
updated one — on the existing metadata lane, cancelled when Browse is left.
The newest chapter's label and `publishedAt` fill a line in the cell when they
arrive. A cell whose call fails or is cancelled keeps its reason label and has
no chapter line; no error is shown for it, because the cell is complete without
it. The spec's FR-002/FR-003 and its latency budget are amended to say so.

**Rationale**: two rate-limited calls, made after the first paint, cost the
first paint nothing and match what a person sees in the drafted canvas. The
host rate limiter already paces them; the shelves never wait.

**Alternatives considered**:
- *Drop the chapter line.* Honest and free, but the line is what makes "new
  chapter" mean something; the label alone asks to be trusted.
- *Extend the extension contract* so listings may carry an optional latest
  chapter (WeebCentral's home page shows releases with chapter and time). The
  right long-term fix, but a contract change is a Principle IX change with a
  contract test and a host API version, and it belongs to a feature about
  sources, not about Browse's look. Recorded as a follow-up.

## R3 — Continue reading needs a title snapshot (schema v4)

**Finding**: `ReadingPositions` stores source, title and chapter identifiers,
the page, the page count, `finished` and `updatedAt`. The title's name and
cover, and the chapter's label, are stored nowhere. Without them the cell
cannot be drawn without a network call, which the spec forbids (FR-016).

**Decision**: schema v4, additive only:

- `TitleSnapshots` (`sourceId`, `titleId`, `name`, `coverRef?`,
  `nextChapterId?`, `nextChapterLabel?`, `updatedAt`), primary key
  (`sourceId`, `titleId`).
- `ReadingPositions.chapterLabel` — nullable text.

The reader writes the snapshot when a chapter opens (it already has the
`Title` and the chapter sequence), and the chapter label with each position
write. When a chapter is finished, it records the next chapter of the sequence
if there is one, so FR-015 is answered from storage too. Writes stay off the UI
isolate, as feature 003's position writes do.

`ReadingProgressDao.mostRecent()` returns the most recently updated position
joined to its snapshot; a position with no snapshot (read before v4) yields no
cell until that title is opened again. Snapshots join `readingPositions` in the
backup.

**Rationale**: a snapshot is the smallest truth that makes the cell drawable
offline. It holds display data only, so it cannot disagree with positions about
*where* the reader is — that question stays a query over positions, as feature
003 insisted.

**Alternatives considered**: reading the title from the response cache
(extension calls are not cached, and the cache can be cleared — it is the wrong
place for something the user expects to persist); a library table (a library is
a later feature with its own rules; this is not it).

## R4 — Aurora is painted, not blurred

**Decision**: Aurora is a `CustomPainter` that draws three radial gradients —
each a derived colour fading to transparent — over the ground, inside a
`RepaintBoundary`, fixed behind the scrolling content. It does not animate while
idle. A change of cover crossfades from the old painting to the new one over
the motion system's standard duration; with reduced motion the swap is
immediate. A `Treatments.aurora` parameter scales the gradients' opacity: 1 in
the ambient direction, 0 at neutral, and the user's switch multiplies it.

**Rationale**: a radial gradient that fades to transparent *is* the soft edge;
it needs no blur. Without a blur filter, the layer rasterises once and the
scroll above it composites a cached picture. This is the cheapest way to get
the look, and it is deterministic, so golden images are stable.

**Alternatives considered**: blurred circles with `ImageFilter.blur` (the look of
the drafted canvas, but a blur over a large area is the most expensive thing a
frame can do on a low-end device, and raster caching of filtered layers is not
guaranteed); a fragment shader (more control than needed, and another surface
for platform differences).

## R5 — Aurora's colours and its contrast gate

**Decision**: the colours come from the same `ColorScheme.fromImageProvider`
derivation ambient tinting already runs on the decoded cover — its primary,
tertiary and secondary *containers* — so no second quantisation and no second
decode.

*Amended during implementation (2026-12-12)*: the plan named the accent roles
(primary, tertiary, secondary). Measured against the gate, they fail on the
dark theme at any peak above 0.06: an accent is built to stand out from the
ground, light on a dark theme, which is exactly what a backdrop behind light
text must not do. The container roles sit at the ground's end of the tonal
range and carry the same hue; with them the whole synthetic corpus passes at
a peak of 0.32.
`AmbientDecision` gains `auroraColours` (empty when refused).

The gate composites the least favourable point: since fields overlap, every
non-empty stack of the colours, in painting order, at full Aurora opacity over
the ground, then each translucent surface
at its declared translucency over that. Every text and icon pairing is checked
against the resulting colour with the same floors as today (4.5:1, or 3:1 for
large text). Any failure refuses Aurora — `auroraColours` empty, Aurora neutral
— independently of whether the ambient tint itself was accepted.

**Rationale**: text never sits on the gradient (spec FR-019), it sits on
surfaces; so the surface *over* the worst point is what has to be legible.
Refusing Aurora separately from the tint keeps the more valuable, cheaper
treatment when only the louder one fails.

**Alternatives considered**: sampling the rendered screen (needs rendering, not
testable as a function); checking text against the raw Aurora colour (stricter
than reality, and would refuse almost every cover for a situation the design
does not produce).

## R6 — Arrangement and its tokens

**Decision**: `arrangeHighlights(cells, columns)` returns a placement (column,
row, column span, row span) for each cell. Column count comes from available
width through new layout tokens: one column below the narrow threshold or at
the largest text scale; two on phones; four from the wide threshold up, with the
block's width capped at a maximum content width so cells do not stretch.

Phone (two columns): featured spans both; the tall cell (Continue reading if
present, else the number one, else Just updated) spans two rows on the left; the
remaining cells stack on the right. Four columns: featured spans two columns and
two rows; the rest fill the remaining cells in reading order. Any absent cell
removes its slot; the next cell takes it.

New tokens (density-dependent where the existing ones are): the narrow and wide
thresholds, the maximum content width, the gap between cells (`snug`), cell
padding (`base`) and the tall-cell cover width. Values from the drafted canvas
that already map to tokens use them; none is written into a widget.

**Rationale**: placement is the second thing most likely to change after the
rule; as a pure function it is tested per column count and per missing cell.

**Alternatives considered**: a staggered-grid package (a dependency for twenty
lines of arithmetic, and its own focus order); `Wrap` with fixed sizes (cannot
express a cell spanning two rows).

## R7 — The contrast corpus is synthetic and generated in the test

**Decision**: `aurora_gate_test` generates its covers in code: near-white,
near-black, single saturated hues across the wheel, two-hue splits, and a
low-contrast grey. The same corpus is offered to feature 002's open contrast
task.

**Rationale**: tests never touch the network, and committing third-party cover
images to the repository is a licensing question this feature does not need to
answer. Generated covers can also be chosen to be exactly the awkward cases,
which real covers only approximate.

**Alternatives considered**: recorded real covers (realistic but legally murky,
and they would still need the awkward cases added by hand).

## R8 — Aurora on detail, never in the reader

**Decision**: the detail screen gets the same backdrop from its title's cover,
through the existing `AmbientScope` decision. The reader does not mount the
backdrop, and a test asserts its absence.

**Rationale**: FR-005 of feature 002 already applies ambient derivation wherever
content is featured; detail is the other place a single cover is the subject.
The reader frames pages, which must sit on a neutral ground.

## R9 — Aurora UI as token values (User Story 4, 2026-12-12)

**Decision**: the direction is a new set of token values plus one new token
family, not new screens.

- `ColourTokens` light and dark take the brand palette: a lavender ground
  (`#F3EFFA`) and white cards on the light theme; a deep violet ground
  (`#14111C`) and graphite cards (`#201B2C`) on the dark one.
- A new `BrandTokens` extension holds what `ColourTokens` has no role for:
  the gradient's three stops and the colour on it, the three tag pairs (ink on
  soft background) for new, fresh and ranked, the three backdrop colours, and
  the tint of shadows.
- `Treatments.ambient` — the chosen direction — sets `ambientTint` to 0 and
  `translucency` to 0: cards are opaque, and no surface takes a cover's colour.
  `AmbientScope` honours `ambientTint` (it did not before: the parameter
  existed and nothing read it).
- `AmbientAurora` draws the brand's backdrop colours. The cover-derived Aurora
  path (`auroraColours` on `AmbientDecision`) is kept and unused while the
  tint is neutral — removing it would make the old direction a rewrite
  instead of a value. `gateAurora` checks the brand backdrop against the
  palette in `test/unit/brand_contrast_test.dart`.
- The backdrop's peak opacity rises from 0.32 to 0.7: pastel fields over a
  lavender ground move luminance far less than cover containers did, and the
  gate holds at 0.7 in both themes once `onSurfaceMuted` is moved (light
  `#544E6B`, dark `#C6BFD8`). Measured headroom at 0.7: 1.11× the floor
  (light) and 1.13× (dark), at the worst stack of fields.
- The wash under a tag or a progress track on the gradient darkens rather
  than lightens: a white wash took white text to 4.07:1 on the magenta end.
- Corner radius `round` 20 → 24, the card radius of the approved prototype.
- Display face Space Grotesk → Plus Jakarta Sans (variable, OFL), bundled.

**Contrast, measured before choosing**: on the light theme the prototype's
first coral (`#E8613F` on `#FFE7DF`, 2.86:1), mint (2.93:1) and faint grey
(2.99:1 on the ground) failed. Chosen instead: coral ink `#B23A1A` (5.05:1),
mint ink `#0E6E5A` (5.41:1), faint `#69637F` (5.02:1 on the ground). White on
the gradient stops measures 6.85, 5.76 and 5.68:1 (light) — the gradient ends
in magenta rather than coral because white on coral cannot reach 4.5:1.

**Alternatives considered**: keeping the cover tint alongside the brand
palette — rejected, a tint that changes with every cover is the opposite of an
identity, and on Browse the covers already carry the colour. A new treatment
name beside `ambient` — rejected for now: the identifier is used across the
code and tests, and what it names is "the chosen direction"; its doc comment
says so.
