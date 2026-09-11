# Data Model: Design System and Application Shell

**Feature**: `002-design-system-shell` | **Date**: 2026-09-11

This feature persists almost nothing. What it has instead is a model of
*appearance* — values that decide how everything else looks, and which must
be addressable one at a time for the direction to be reversible (FR-003b).

## Token families

Each family is one `ThemeExtension`, interpolable so ambient changes travel
rather than jump (research R1).

### ColourTokens

| Role | Purpose |
|---|---|
| `ground` | The furthest-back surface |
| `surface`, `surfaceRaised`, `surfaceSunken` | Panel depths |
| `onGround`, `onSurface`, `onSurfaceMuted` | Text and icon roles |
| `accent`, `onAccent` | The one colour that means "act on this" |
| `focus` | The focus indicator, which MUST also differ in shape, never in colour alone (FR-018) |
| `outline`, `outlineStrong` | Separation without a fill |
| `danger`, `onDanger` | Failure states only |

Every `on*` role is paired with the surface it sits on, and the pairing is
what the contrast check iterates (FR-004).

### TypeTokens

`display`, `titleLarge`, `titleSmall`, `body`, `bodyMuted`, `label`, `mono`.
Each carries family, size, weight, line height and letter spacing. Sizes are
expressed relative to the platform's text scale rather than absolutely, so
FR-009 is a property of the token rather than a thing each screen remembers.

### SpacingTokens, RadiusTokens, ElevationTokens

A single scale each, named by intent rather than by number (`tight`,
`snug`, `base`, `roomy`, `loose`) so that changing density changes the
mapping rather than every call site.

### MotionTokens

`instant`, `quick`, `settle`, `travel` durations and `standard`,
`decelerate`, `emphasised` curves, plus an `amplitude` multiplier that
reduced motion and the neutral treatment both drive to zero.

### DensityTokens

Target size, type scale multiplier, shelf tile size, gutter and focus ring
width. One instance per `DensityProfile`.

## Treatments

The direction, expressed as data (FR-003b). Each is independently
addressable and each has a neutral value; all-neutral must still render a
coherent screen, which is what SC-003a checks.

| Treatment | Range | Neutral | What it carries |
|---|---|---|---|
| `ambientTint` | 0..1 | 0 | How strongly surfaces take the focused content's colour |
| `translucency` | 0..1 | 0 | Panel transparency over the ground |
| `blur` | 0..N px | 0 | Backdrop blur behind translucent panels |
| `texture` | 0..1 | 0 | Grain overlay on the ground |
| `radiusScale` | multiplier | 1 | Scales every radius token together |
| `shadowModel` | enum | `flat` | `flat`, `soft`, `physical` |
| `motionAmplitude` | 0..1 | 0 | Scales travel distance; reduced motion forces 0 |

Direction A from the drafts is approximately every treatment neutral with a
serif display face; direction C is `texture` up and `shadowModel: physical`.
Keeping that true is the point of the neutral column.

## Profiles

### DensityProfile

`touch`, `pointer`, and `distant` — the last defined but not built
(FR-007a). Resolved from window size and the primary input, never from the
operating system alone, because a tablet with a keyboard is a pointer
profile and a phone in a desktop window is not.

## Appearance state

Transient, never persisted.

- **AmbientSource** — the content currently deciding the tint: what is
  focused, or the hero when nothing is. Null means neutral.
- **DerivedPalette** — the result of tint extraction: the colour tokens it
  would produce, plus whether it passed the contrast gate. A palette that
  failed is never applied; it is recorded so the corpus test can report which
  covers fail and why (FR-003c).
- **MotionPreference** — resolved from `MediaQuery.disableAnimationsOf`,
  read in one place (research R6).

## Screen state

Each surface holds one of four states, and every one of them has a rendering
(FR-022). This is a view concern only; the data behind it comes from feature
001 unchanged.

```
loading   → a placeholder in the shape and size of what is coming
content   → with an optional staleness note when served past freshness
empty     → a situation from feature 001's catalogue, with its actions
failed    → a SourceFailure from feature 001, with its message and actions
```

The transition from `loading` to `content` MUST NOT move anything, which is
why the placeholder carries the final size rather than a spinner does not
(FR-013).

## Persisted state

None of this feature's own. The five controls write through feature 001's
existing stores — `ContentVisibility`, `SourceRegistry`, `SourcePreferenceStore`
and `CacheAdmin` — and inherit their backup behaviour, which is why Gate 8
needed nothing new.

## What deliberately has no model here

Saved titles, reading position and downloads. Browse is the home surface
until a library exists, and inventing a model for one now would be designing
against a feature that has not been specified.
