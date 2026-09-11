# Contract: Motion

**Consumers**: every animated widget.
**Provider**: `lib/design/motion/`.

## Every animation declares its job

There is one way to make an animation, and it requires a role:

```
motion.animate(
  role: MotionRole.origin,      // hierarchy | origin | continuity | progress
  child: ...,
)
```

An animation built any other way fails the inventory test (SC-005). That
test exists because the alternative — a hand-maintained list of animations
and their justifications — is a document that goes stale in a fortnight,
while an inventory derived from the only construction path is a fact about
the code.

## The four roles, and what each is for

| Role | It says | Example |
|---|---|---|
| `hierarchy` | This matters more, or less, than that | A hero settling before its shelves |
| `origin` | This came from there | A cover carrying into the detail view |
| `continuity` | This is the same thing, changed | A tile growing under focus; the palette following focus |
| `progress` | Something is happening, and it has not finished | A placeholder breathing while content loads |

An animation that fits none of these is removed, not shortened (FR-010).
Shortening ornament produces brief ornament.

## Reduced motion

The factory reads `MediaQuery.disableAnimationsOf` and collapses duration to
zero. The state change still happens; only the travel is dropped. This is
one place on purpose — a rule applied in thirty widgets is a rule applied in
twenty-nine (FR-015).

Neutral treatment does the same thing by a different route: `motionAmplitude`
at zero removes travel distance while leaving crossfades, which is how the
neutral configuration stays coherent rather than becoming still and broken.

## Budgets

No micro-interaction over 300 ms, no transition over 500 ms, and every
animation holds the device's frame budget for its whole duration. Slower
than that stops reading as responsiveness and starts reading as waiting.

## Interruptibility

Navigating away or reversing takes effect immediately (FR-016). An animation
that must finish before the app responds is a delay wearing an animation's
clothes.
