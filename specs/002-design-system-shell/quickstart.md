# Quickstart: Design System and Application Shell

**Feature**: `002-design-system-shell`

## Running it

```bash
./tool/build_native.sh          # once — the engine, for anything touching sources
flutter run -d macos            # the desktop profile
flutter run -d <android device> # the touch profile
```

With no reachable source the app opens on its empty states, which is a
legitimate way to work on them and the reason they were specified first.

## Changing how it looks

Everything visual is a token. To change a colour, a size, a duration or a
curve, edit `lib/design/tokens/` — not a screen. A literal value in
`lib/ui/` fails the build:

```bash
flutter test test/unit/token_enforcement_test.dart
```

## Changing the visual direction

The direction is data, not structure. `lib/design/theme/treatments.dart`
carries seven switches — ambient tint, translucency, blur, texture, radius
scale, shadow model, motion amplitude — each with a neutral value.

```bash
flutter test test/golden --plain-name neutral   # every screen, all treatments off
```

That test is the answer to "can we change this later": it renders every
screen under the chosen direction and under the all-neutral one, and both
must be coherent. If the neutral rendering breaks, the direction has leaked
into a screen's structure and that is a defect, not a styling choice.

## One naming collision, settled once

Flutter has a `Title` widget — it sets the operating system's window title —
and this app has a domain `Title`, which is a comic. Any file in `lib/ui`
that touches the domain one imports Flutter as:

```dart
import 'package:flutter/material.dart' hide Title;
```

## Adding a screen

1. Write its widget test first, covering all four states — loading, content,
   empty, failed. Feature 001's message catalogue supplies the words; do not
   write new ones in a screen.
2. Read values from `context.tokens`. Never a literal.
3. Build animations through `motion.animate(role: ...)`. An animation made
   any other way fails the inventory test, which is how "every animation has
   a job" stays true.
4. Add a golden for both themes at default and largest font size.

## Cover images

Use the project's image provider, never `Image.network`:

```dart
CoverImage(reference: title.coverRef)
```

`Image.network` opens its own HTTP client, which would route every cover
around the rate limiter feature 001 built — the app would be a careful
citizen in its metadata calls while hammering the same host with images.
The project provider goes through the host client on the page-image lane,
decodes at display size, and carries the source's own request headers.

## Checking the things that are easy to get wrong

```bash
flutter test test/unit/contrast_test.dart      # AA over the cover corpus, both themes
flutter test test/unit/motion_inventory_test.dart  # every animation has a role
flutter test test/unit/architecture_test.dart  # layering, including the new fences
flutter test test/golden                       # goldens, one platform's truth
```

Goldens are generated and verified on Linux. Text rasterises differently
across operating systems, so a golden made on macOS will fail on Linux for
reasons that have nothing to do with the design. Until this repository has a
remote and therefore CI, that cross-platform guarantee is unverified — local
runs compare against whatever was generated locally.

## Measuring the frame budget

```bash
flutter test integration_test/frame_budget_test.dart -d <a real low-end device>
```

An emulator on Apple silicon will report numbers that flatter the app. The
budget in the constitution is about a cheap phone, and only a cheap phone
can answer it.
