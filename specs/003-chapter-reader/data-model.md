# Data Model: The reader

**Feature**: `003-chapter-reader` | **Date**: 2026-09-11

Two new tables, schema **v2 → v3**. Both are local, both join the backup
export, and the migration is tested forward against data a v2 build wrote
(Principle IX).

---

## ReadingPositions

One row per chapter ever opened. There is **no per-title row**: where a
title resumes from is a query over these, not a second record that could
disagree with them (clarification 1, FR-011).

| Column | Type | Notes |
|---|---|---|
| `sourceId` | text | Part of the key. A chapter identifier means nothing without its source |
| `titleId` | text | Part of the key, and what the resume query groups by |
| `chapterId` | text | Part of the key |
| `page` | int | Zero-based index into the page list as the source returned it |
| `pageCount` | int nullable | How many pages the chapter had when last read. Null until known |
| `finished` | bool | True once the last page was reached. Read state lives here rather than in a third table: "finished" is a property of how far the position got |
| `updatedAt` | datetime | What "most recently read" means. The resume query orders by this |

**Primary key**: (`sourceId`, `titleId`, `chapterId`).

**Rules**

- `page` is an index into the sequence the source returned, never a
  chapter number and never a page label. The source's order is the order
  (spec Assumptions).
- A row is written on every page change (research R1). Writing is the
  durability guarantee, so it is not batched.
- `finished` is set when the last page is reached, and may be set by
  FR-014a on chapters that were never opened — in which case `page` is 0
  and `pageCount` is null, because nothing is known about them except
  that the reader has decided they are behind.
- `finished` is reversible (FR-014b). Setting it false does not clear
  `page`: someone marking a chapter unread has not forgotten where they
  were in it.

**Queries the reader needs**

- *Resume this title*: the row for this `titleId` with the greatest
  `updatedAt`. Returns null for a title never opened.
- *Position in this chapter*: the row by full key, or page 0.
- *Read state for a chapter list*: the `finished` flag for every chapter
  of a title, in one query rather than one per row.
- *Mark everything before this read*: FR-014a, over the chapter order the
  source gave, not over chapter numbers — which may repeat, skip or be
  absent entirely.

---

## ReadingPreferences

One row per title that has been configured. A title with no row reads
right to left in paged mode (FR-003a).

| Column | Type | Notes |
|---|---|---|
| `sourceId` | text | Part of the key |
| `titleId` | text | Part of the key |
| `mode` | text | `paged` or `continuous` |
| `direction` | text | `rightToLeft` or `leftToRight`. Meaningless in continuous mode and stored anyway, so switching back restores what was chosen |
| `updatedAt` | datetime | |

**Primary key**: (`sourceId`, `titleId`).

**Rules**

- Absent means the default, not an error. The table holds departures from
  the default, so a fresh install has no rows and behaves correctly.
- Per title, never per source: one source carries both manga and Western
  comics (spec Assumptions).
- Unrecognised values read as the default rather than rejecting the row.
  A preference written by a later version must not make an older one
  refuse to open a title.

---

## Domain types

None of these are persistence types; they are what the UI and the domain
pass around.

```
enum ReadingMode { paged, continuous }
enum ReadingDirection { rightToLeft, leftToRight }

ReadingPosition
  chapter: ChapterId
  page: int
  pageCount: int?
  finished: bool
  updatedAt: DateTime

ReadingPreference
  title: TitleId
  mode: ReadingMode
  direction: ReadingDirection
```

`ChapterId` and `TitleId` already exist and are source-scoped, which is
why the tables carry `sourceId` separately rather than encoding it into a
string: the same chapter identifier from two sources is two chapters.

---

## Transient state, deliberately not persisted

**Chapter sequence**: the chapter list for the open title and the current
index within it. A snapshot taken when the reader opens (research R8). Not
stored, because a stale list restored on a later launch would be worse
than fetching one.

**Page load state**: which pages are loaded, which failed. Belongs to the
session. A page that failed at 3 a.m. on a train should be retried, not
remembered as broken.

---

## Backup

Both tables join the export (Principle VII, gate 8). The backup format
version is bumped, and the reader of an older backup must tolerate the
absence of these sections rather than refusing the file — the same rule
the existing export already follows.

Positions are the single thing in this app a person would be most upset
to lose: they represent months of reading. They are also the thing most
obviously theirs, which is the argument for the export existing at all.

---

## Migration v2 → v3

```
if (from < 3) {
  await m.createTable(readingPositions);
  await m.createTable(readingPreferences);
}
```

Additive only: no existing table is touched, so a v2 database upgrades by
gaining two empty tables. The test writes real v2 data, migrates, and
asserts the old rows survive intact and the new tables are usable — the
shape `migration_test` already uses.
