# Data Model: Aurora Treatment and Bento Highlights on Browse

## Persisted (schema v4)

### TitleSnapshot — new table `TitleSnapshots`

Display data for a title the reader has opened, so Continue reading can be
drawn without the network.

| Field | Type | Rules |
|-------|------|-------|
| sourceId | text | part of primary key |
| titleId | text | part of primary key |
| name | text | required; written from the `Title` the reader opened |
| coverRef | text? | as the source gave it |
| nextChapterId | text? | set when a chapter is finished and the sequence has a next one; cleared when that next chapter is opened |
| nextChapterLabel | text? | the label shown for it, as `chapter_label.dart` formats it |
| updatedAt | datetime | defaults to now |

- Written by the reader when a chapter opens (upsert), never by Browse.
- Holds display data only. *Where* the reader is remains a query over
  `ReadingPositions` (feature 003's rule: one truth).
- Included in the backup export and restored with positions.

### ReadingPosition — existing table `ReadingPositions`, one new column

| Field | Type | Rules |
|-------|------|-------|
| chapterLabel | text? | **new.** Written with each position. Null for rows written before v4 and for chapters marked read by finishing a later one |

### Migration v3 → v4

Additive: create `TitleSnapshots`; add `chapterLabel` to `ReadingPositions`.
No row is rewritten. A v3 database upgrades with every position intact and
no snapshots; Continue reading appears once a title is opened again.

### App setting

| Key | Values | Default |
|-----|--------|---------|
| `aurora` | `true` / `false` | `true` |

Stored in the existing `AppSettings` table. Not part of the backup, like the
appearance choice beside it (v2's rule: restoring a backup does not change
app-wide choices).

## In memory

### Highlights — returned by `selectHighlights`

| Field | Type | Notes |
|-------|------|-------|
| featured | HighlightCell? | null only when `popular` is unavailable or empty |
| numberOne | HighlightCell? | present only when featured is not `popular[0]` |
| justUpdated | HighlightCell? | first of `latest` not already in the block |
| continueReading | ContinueReadingCell? | from `mostRecent()` |
| popularShelf | List<Title> | `popular` minus the block, order kept |
| latestShelf | List<Title> | `latest` minus the block, order kept |

### HighlightCell

| Field | Type | Notes |
|-------|------|-------|
| title | Title | |
| reason | HighlightReason | `trendingNewChapter`, `numberOne`, `justUpdated` |
| newest | ChapterLine? | filled after paint (research R2); absent is valid |

### ContinueReadingCell

| Field | Type | Notes |
|-------|------|-------|
| snapshot | TitleSnapshot | name and cover |
| target | ChapterId | the chapter to open |
| page | int | the page to open on (0 when offering the next chapter) |
| progress | double? | page / pageCount; null when offering the next chapter |
| label | String | the chapter label to show |
| isNext | bool | true when the last chapter was finished and this is the next one |

Not shown when the most recent position is finished and no next chapter is
recorded, or when it has no snapshot.

### Placement — returned by `arrangeHighlights`

`(cell, column, row, columnSpan, rowSpan)` per cell, plus the total rows. Reading
order of placements is the focus order.

### AmbientDecision — existing, one new field

| Field | Type | Notes |
|-------|------|-------|
| auroraColours | List<Color> | three colours when Aurora passed its gate; empty when refused or when there is no image |

### Treatments — existing, one new parameter

| Parameter | Ambient | Neutral | Notes |
|-----------|---------|---------|-------|
| aurora | 1 | 0 | opacity scale of the gradients; multiplied by the user's switch; `isNeutral` requires it to be 0 |
