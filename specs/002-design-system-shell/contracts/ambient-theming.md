# Contract: Ambient theming

**Consumers**: the theme, indirectly every screen.
**Provider**: `lib/design/ambient/`.

## What it does

The interface takes its light from whatever is in focus: the hero when
nothing is focused, the focused tile when something is. As focus moves, the
palette travels with it rather than jumping (research R1).

## Derivation

1. Take the image already decoded for display — never a second fetch, and
   never at full resolution.
2. Produce a candidate scheme from it.
3. **Gate it.** Every `on*` and surface pairing the candidate would produce
   is checked for WCAG AA. If any pairing fails, the candidate is discarded
   whole and the neutral palette is used.
4. Interpolate from the current palette to the accepted one.

## The gate is not advisory

FR-003c states it and this contract repeats it because it is the rule most
likely to be softened under pressure to make a screen look better: **the
direction yields to the principle, never the other way round.** A cover that
cannot produce a legible tint gets a neutral interface. It does not get a
slightly-too-low contrast ratio and a note in a backlog.

Failed candidates are recorded rather than discarded silently, so the corpus
test can report which covers fail and why — that is how a systematic problem
with the derivation is distinguished from three awkward covers.

## The corpus

The contrast test runs over a fixed set of covers chosen to include the
cases that break naive derivation: near-white, near-black, a single
saturated hue, and one with high-contrast detail but a muddy average
(SC-003).

## Turning it off

`ambientTint` at zero yields the neutral palette everywhere, and the screen
must still be coherent — the same layout, the same legibility, no orphaned
surfaces that only made sense tinted (FR-003b, SC-003a). This is checked by
rendering every screen under both configurations, because "we can change the
direction later" is worth exactly as much as the test that proves it.
