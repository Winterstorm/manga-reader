# Contract: The reader surface

**Consumers**: the chapter list, the title detail screen.
**Provider**: `lib/ui/reader/`.

## Entering

The reader is opened with a chapter and, optionally, a page. With no page
it resumes from the stored position for that chapter; with one it goes
there. It is never opened with a title alone — resuming a title is the
caller's query, and the caller opens the chapter it returns.

## The three zones, in paged mode only

| Zone | Width | Does |
|---|---|---|
| Leading side | 30% | Turns one page toward the start |
| Centre | 40% | Summons and dismisses the chrome |
| Trailing side | 30% | Turns one page toward the end |

"Leading" and "trailing" follow the title's reading direction, so on a
right-to-left title the right-hand band advances. One value drives the
scroll, the zones, the keys and any motion, because the classic way to
get this wrong is to reverse the scroll and forget the taps.

In continuous mode there are no turn zones and the whole surface summons
the chrome. A reader should not have to find a band that exists only to
avoid a conflict that mode does not have.

## Zoom decides who owns a drag

At fit scale, a horizontal drag turns the page. Zoomed beyond fit, it
pans and the page view does not scroll. The rule is a state, not a
gesture race, so it can be explained in one sentence to a person and
asserted in one line by a test.

## Boundaries stop

Both modes stop at the end of a chapter and offer the next one. Continuous
mode does not chain the next chapter into the same scroll. The reader has
exactly one chapter open at any moment, which is what keeps preloading,
cancellation and progress recording from straddling two.

The last chapter says so and offers a way back to the title, rather than
doing nothing.

## Preloading is explicit

Three pages forward and one back from the current index, through the same
image provider that displays them — so the page-image lane, the rate
limiter and the source's own request headers all apply. It holds a
cancellation token per chapter, cancelled on chapter change and on
leaving.

It is explicit rather than left to a scroll view's cache extent because
FR-017 names a number and FR-018 requires cancelling, and an emergent
cache offers neither.

## Failure is per page

A page that fails reports it in its own space, at the size the page would
have occupied, and is retryable alone. Pages already loaded stay
readable. A chapter is never discarded because one page of it failed —
which is the whole difference between a momentary problem and a lost
session.

All wording comes from feature 001's catalogue. Two situations the
catalogue does not yet have must be added to it: a chapter whose pages
come back empty, and the end of the last chapter. The exhaustive switch
in `catalogue_coverage_test` means they cannot be added without also
getting a screen.
