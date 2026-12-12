# Contract: the Aurora treatment

## Parameter

`Treatments.aurora` — `double` in [0, 1]. Ambient: 1. Neutral: 0.
`Treatments.isNeutral` requires `aurora == 0`. The effective value is
`treatments.aurora × (userSwitch ? 1 : 0)`.

## Derivation

`deriveAmbient` returns, in addition to today's fields,
`auroraColours: List<Color>` — the derived scheme's primary, tertiary and
secondary container colours, in that order — when the Aurora gate passes; otherwise empty. No
second decode and no second quantisation.

## Gate

For each non-empty stack of Aurora colours, in painting order (fields overlap):

1. `point = composite(each c at auroraPeakOpacity, over: ground)`
2. for each translucent surface `s` with translucency `t`:
   `effective = composite(s at (1 − t), over: point)`
3. for each verifiable pairing whose background is `s`: ratio of foreground
   against `effective` must be ≥ 4.5 (≥ 3.0 for large text).

Any failure: `auroraColours` empty; the failures are recorded in
`AmbientDecision.failures` with an `aurora:` prefix. The ambient tint's own
acceptance is unaffected.

`auroraPeakOpacity` is a token.

## Painting

- Three radial gradients, each from its colour at `auroraPeakOpacity ×
  effective` to transparent, at positions and radii given by tokens relative to
  the backdrop's size.
- Inside a `RepaintBoundary`, behind the scrolling content, not scrolling with
  it.
- Never animates while idle. On a new decision it crossfades over the motion
  system's standard duration (role: continuity, registered in the motion
  inventory); with reduced motion the change is immediate.
- Effective value 0 or empty colours: the backdrop paints nothing — the ground
  shows as it does today.
- Mounted on Browse (from the featured title's cover) and on title detail (from
  that title's cover). Never mounted by the reader (`reader_screen_test`
  asserts its absence).

## Setting

Appearance settings gain a switch, "Aurora", with the description "Soft colour
from the featured cover behind the screen". Default on. Stored as `aurora` in
`AppSettings`.
