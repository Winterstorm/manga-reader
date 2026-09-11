# Contract: Design tokens

**Consumers**: every widget in `lib/ui/`.
**Provider**: `lib/design/`.

## The rule

A screen reads values from tokens and never writes one. There is no literal
colour, duration, curve or raw pixel measurement in `lib/ui/` — a
source-scanning test fails the build on one (FR-002, SC-002).

The exceptions, and they are the only ones: `0`, `1` and values inside
`lib/design/tokens/` itself, which is where literals are supposed to live.

## Reaching them

```
final colours = context.tokens.colour;
final space   = context.tokens.spacing;
```

`context.tokens` resolves the whole set from the ambient `Theme`, already
interpolated if a transition is in flight. A widget never reaches for a
theme extension by type, and never holds a token across a build — the
palette can change between frames, which is the entire point of ambient
theming.

## What a token guarantees

1. **It interpolates.** Any two token sets can be crossfaded, which is what
   makes an ambient change travel instead of snap.
2. **It is contrast-checked.** Every `on*` role is verified against the
   surfaces it is used on, in both themes and under every derived palette.
   A pairing that fails is a build failure, not a visual judgement (FR-004).
3. **It respects density.** Spacing, target size and type scale come from
   the active profile, so a screen written once is correct at two distances
   and ready for a third.
4. **It can be turned off.** Every treatment that carries the visual
   direction has a neutral value, and the all-neutral configuration renders
   a coherent screen (FR-003b, SC-003a).

## What a token is not

It is not a component. Tokens carry values; the widgets that use them are
ordinary Flutter widgets with no framework of our own around them. A design
system that grows a component abstraction layer before it has screens is
building for a scale this project does not have.
