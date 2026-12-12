# Contract: the highlights block

## Selection — `selectHighlights`

```
selectHighlights(
  popular: List<Title>?,      // source order; null = not available
  latest: List<Title>?,       // source order; null = not available
  reading: ContinueReadingCell?,
) -> Highlights
```

Guarantees, each covered by `highlights_selection_test`:

| # | Given | Then |
|---|-------|------|
| S1 | popular[k] is the first popular title also in latest, k > 0 | featured = popular[k] (`trendingNewChapter`); numberOne = popular[0] |
| S2 | popular[0] is in latest | featured = popular[0] (`numberOne`); no numberOne cell |
| S3 | no popular title is in latest | featured = popular[0] (`numberOne`); no numberOne cell |
| S4 | the qualifying title is the one being read | it is skipped; the next qualifying title is used |
| S5 | latest[0] is already featured | justUpdated = first latest title not in the block |
| S6 | popular is null or empty | no featured, no numberOne; justUpdated from latest |
| S7 | latest is null or empty | featured by S3; no justUpdated |
| S8 | both null or empty | only continueReading, if any |
| S9 | any | no title appears twice among featured, numberOne, justUpdated |
| S10 | any | each shelf = its listing minus featured, numberOne and justUpdated, order kept |
| S11 | reading is the featured title | both cells are present |

Identity is `TitleId` (source included).

## Arrangement — `arrangeHighlights`

```
arrangeHighlights(cells: List<HighlightKind>, columns: int) -> Arrangement
```

Cells are passed in priority order: featured, the tall cell, the rest. The tall
cell is continueReading if present, else numberOne, else justUpdated.

| Columns | Layout |
|---------|--------|
| 1 | one cell per row, in priority order, each one row high |
| 2 | featured spans 2 columns; tall cell spans 2 rows in column 1; others stack in column 2; with only one other cell it spans 2 rows too |
| 4 | featured spans 2 columns × 2 rows; others fill the remaining slots in reading order |

Guarantees (`highlight_arrangement_test`): no two placements overlap; no empty
slot is left inside the block's bounding rows; the reading order of placements
is the priority order (this is the focus order).

Column count: 1 below `narrowThreshold` or at the largest text scale; 4 at or
above `wideThreshold`; 2 otherwise. The block's width is capped at
`contentMaxWidth`.

## Cell

- Shows its reason in words; size is never the only signal.
- Shows the cover at `tileAspect`, beside the text when the cell is wider than
  the cover; never cropped or stretched.
- `trendingNewChapter` and `justUpdated` show a chapter line when known
  (research R2); absent is a valid, complete state.
- Activation opens the title as a shelf tile does, with the same shared-element
  transition. Continue reading opens the reader instead.
- Semantic label: reason + title name (+ chapter and progress for Continue
  reading).

## States (`highlights_block_test`)

One test per row; none may leave an empty slot.

| Popular | Latest | Reading | Expected cells |
|---------|--------|---------|----------------|
| ok | ok | yes | featured, tall = continue, numberOne?, justUpdated |
| ok | ok | no | featured, tall = numberOne or justUpdated, the other |
| ok | failed | any | featured (`numberOne`), continue?; failure stated in place of latest's shelf |
| failed | ok | any | justUpdated, continue?; failure stated in place of the featured cell |
| failed | failed | yes | continue only; both failures stated |
| failed | failed | no | the existing failure region, as today |
| empty | empty | no | the existing empty state, as today |
