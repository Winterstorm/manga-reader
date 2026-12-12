# Contract: Continue reading

## Writes (reader)

| When | Write |
|------|-------|
| a chapter opens | upsert `TitleSnapshots` (name, coverRef) for its title; if `nextChapterId` equals this chapter, clear it |
| a position is written | include `chapterLabel` |
| a chapter is finished and the sequence has a next chapter | set `nextChapterId`, `nextChapterLabel` on the title's snapshot |

All writes go through `ReadingProgressDao`, off the UI isolate, as position
writes already do. A failed snapshot write never interrupts reading.

## Query (Browse)

`ReadingProgressDao.mostRecent() -> (ReadingPosition, TitleSnapshot)?`

- The most recently updated position across all titles, joined to its title's
  snapshot.
- Null when there are no positions, or when the most recent one has no snapshot.

## Mapping to the cell

| Most recent position | Snapshot next chapter | Cell |
|----------------------|-----------------------|------|
| not finished | any | that chapter, that page, progress = page / pageCount |
| finished | recorded | the next chapter, page 0, no progress, labelled as next |
| finished | none | no cell |

Activation opens the reader through the same route feature 003's resume uses.

## Migration (`migration_test`)

From a populated v3 database: every `ReadingPositions` row survives with
`chapterLabel` null; `TitleSnapshots` exists and is empty; `mostRecent()`
returns null until a title is opened again.

## Backup (`backup_test`)

`kSourceBackupVersion` → 3. The export gains `titleSnapshots` and each position
gains `chapterLabel`. A version-2 backup still restores (both absent).
