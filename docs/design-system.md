# The design system, and how to add a screen

Everything a screen draws with comes from tokens. There are no literal
colours, durations, curves or measurements in `lib/ui/` — not as a
convention, but because `token_enforcement_test` fails the build when
one appears.

This document is the short version. The long versions are
`specs/002-design-system-shell/contracts/design-tokens.md` and
`contracts/motion.md`, which are the contracts; this is how to use them.

## Reaching the tokens

```dart
final Tokens t = context.tokens;
Text('Chapter 3', style: t.type.body.copyWith(color: t.colour.onSurface));
```

`context.tokens` resolves the whole set in one go, already interpolated
if a theme transition is in flight. Two rules follow from that:

- **Never hold tokens across a build.** The palette can change between
  frames — that is what ambient theming *is*.
- **Never reach for one extension by type.** `Theme.of(context)
  .extension<ColourTokens>()` works and skips the interpolation the
  aggregate does for you.

Seven families: `colour`, `type`, `spacing`, `radius`, `elevation`,
`motion`, `density`.

## Colour

Ask for a **role**, never a value: `t.colour.onSurfaceMuted`, not a
grey. A role is what survives the palette being derived from a cover at
runtime; a value is not.

Every foreground/background pair a screen can produce is listed in
`ColourTokens.verifiablePairings`, and `token_contrast_test` walks that
list against the WCAG floors. **Adding a role means adding its
pairings** — a role added without them is a role nobody checks, and the
one time that mattered it hid a 2.10:1 outline for as long as it took to
write the check.

## Density

`t.density` is the viewing distance: `touch` at arm's length, `pointer`
at a desk, `distant` defined and not built. It is resolved from the
*input device*, not the operating system (`lib/ui/shell/density.dart`):
a tablet with a trackpad is a pointer, a convertible folded flat is not.

Density decides target sizes. **Width decides layout.** Keeping them
apart is why a desktop window dragged narrow reflows its shelves and
keeps its pointer-sized controls.

## Anything a person can act on

Use `Pressable`. It is the only control in the system, and it carries
four guarantees that were each forgotten at least once when they were
four separate widgets:

- never smaller than the density profile's minimum target;
- focus and hover produce the same visible response;
- that response differs in **shape**, not only colour;
- it is a button to a screen reader, with a name and a tap action.

`touch_targets_test` fails the build on a bare `InkWell` or
`GestureDetector` in `lib/ui/`.

## Motion

One construction path, in `lib/design/motion/`, and every animation
declares a role: `hierarchy`, `origin`, `continuity`, `progress`. An
animation that fits none of them is removed, not shortened — shortening
ornament produces brief ornament. `motion_inventory_test` fails on an
animation built any other way.

```dart
Arrive(role: MotionRole.progress, child: tile)   // content landing
Respond(active: highlighted, child: cover)       // hover and focus
SharedElement(tag: heroTag, child: cover)        // cover into detail
MotionTheme(data: tinted, child: screen)         // the palette travelling
```

Two different things still the app and they are not the same. **Reduced
motion** is the reader's instruction: duration collapses to zero, travel
to nothing, the state change still happens. **The neutral treatment** is
the design's own configuration: amplitude goes to zero, removing travel
and leaving crossfades. Both are read in one place, because a rule
applied in thirty widgets is a rule applied in twenty-nine.

The trap worth knowing: an arrival that starts at zero opacity, with its
duration collapsed, still starts at zero opacity. The app has not become
still, it has become empty. `reduced_motion_test` asserts everything is
*visible*, not that nothing moves.

## Empty, loading and failed

None of these screens writes its own wording. Every message comes from
feature 001's catalogue:

```dart
FailureRegion(failure: failure, sourceName: name, height: rowHeight)
EmptyRegion(situation: EmptySituation.noResultsForQuery)
ContentPlaceholder(width: w, height: h)   // the shape of what is coming
```

A failure replaces **the region that failed**, at the height its content
would have taken, and keeps its heading. A loading state is the shape
and size of what is coming, never a spinner — a spinner says something
is happening somewhere and then everything jumps into place around it.

`catalogue_coverage_test` enumerates every situation the contract can
produce with an exhaustive switch, so a ninth failure will not compile
until it has a screen.

## Adding a screen

1. Put it in `lib/ui/<area>/`, with its providers beside it.
2. Take everything visual from `context.tokens`.
3. Build controls with `Pressable`; build tiles with `CoverTile`.
4. Render every state — loading, empty, failed — from the catalogue.
5. Fetch images through `CoverImage`, never `Image.network`: covers go
   through the host client's page-image lane or they bypass the rate
   limiting the constitution requires.
6. Wrap it in `AmbientScope` if it features content worth taking light
   from.
7. Add its route in `lib/ui/shell/routes.dart` and its screen in
   `lib/app/app.dart` — the only file that knows both which screens
   exist and which routing package is in use.
8. Add it to `test/golden/screens_golden_test.dart`, which will
   photograph it in both themes, two text sizes and both visual
   configurations.

## One import convention

```dart
import 'package:flutter/material.dart' hide Title;
```

Flutter's `Title` sets the OS window title and is not what this app
means by a title. Hiding it is the convention across `lib/ui/`.
