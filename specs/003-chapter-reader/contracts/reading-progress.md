# Contract: Reading progress

**Consumers**: the reader, the chapter list, the title detail screen, the
backup export.
**Provider**: `lib/data/persistence/reading_progress_dao.dart`.

## There is one record, and it is per chapter

```
recordPage(ChapterId chapter, {required int page, int? pageCount})
markFinished(ChapterId chapter)
markUnfinished(ChapterId chapter)
markEverythingBefore(ChapterId chapter, List<ChapterId> order)

positionFor(ChapterId chapter) -> ReadingPosition?
resume(TitleId title) -> ReadingPosition?
finishedIn(TitleId title) -> Set<ChapterId>
```

`resume` is a **query**, not a stored pointer. It returns the position
with the greatest `updatedAt` among the title's chapters, and null for a
title never opened. Nothing writes a per-title record, so nothing can
make one disagree with the per-chapter rows.

Reading chapter 5 and then chapter 3 resumes at chapter 3. That is the
consequence of "most recently read", and it is the right one: it is where
the reader actually was.

## recordPage is a durability claim

It is called on **every page change** and the write is not batched. The
requirement is that an abrupt kill loses no more than one page, and an
abrupt kill runs no lifecycle callback — so a design that flushes "when
the app is backgrounded" satisfies the polite case and fails the one the
requirement names.

Callers do not await it on the path that shows the next page. The write
goes to the background isolate the database already runs on; what the UI
pays is a message send.

## markEverythingBefore takes an order, not a number

Chapter numbers repeat, skip, and are absent — feature 001 refused to
invent them and this must not reintroduce the invention. "Everything
before" means everything earlier in **the order the source returned**,
which is why the caller passes that order rather than the DAO deriving it.

Chapters marked this way get `finished` true, `page` 0 and `pageCount`
null: nothing is known about them except that the reader has decided they
are behind.

## Everything is reversible

`markUnfinished` exists because `markEverythingBefore` will sometimes be
wrong — someone jumping to the newest chapter of a long series has not
read the three hundred before it. It does not clear `page`: marking a
chapter unread is not forgetting where you were in it.

## Preferences

```
preferenceFor(TitleId title) -> ReadingPreference    // never null
setPreference(TitleId title, {ReadingMode? mode, ReadingDirection? direction})
```

`preferenceFor` never returns null: a title with no row reads right to
left in paged mode. The table holds departures from the default, so a
fresh install has no rows and behaves correctly, and an unrecognised
stored value reads as the default rather than refusing the title.
