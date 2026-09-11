# Quickstart: Design System and Application Shell

**Feature**: `002-design-system-shell`

## Running it

```bash
./tool/build_native.sh          # once — the engine, for anything touching sources
flutter run -t lib/main_demo.dart -d macos            # the desktop profile
flutter run -t lib/main_demo.dart -d <android device> # the touch profile
```

**Use `lib/main_demo.dart` to look at the app.** The production entry
point builds the real graph with the embedded source, which currently
cannot answer, so `flutter run` alone opens on the offline message — a
legitimate way to work on that message and a poor way to review a
design. The demo entry substitutes only the two seams the composition
root already declares, the source and the transport, and draws its
covers on the device: no fixture, no asset, no host. Everything above
the source is production code.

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
3. Build animations through `lib/design/motion/`, which is where the
   role-carrying widgets live — `Arrive`, `Respond`, `SharedElement`,
   `MotionTheme`, `Breathe`. (The contract writes this as
   `motion.animate(role: ...)`; the implementation is a widget per role
   instead, because each needed different inputs. The rule is the same:
   an animation built any other way fails the inventory test.)
4. Build anything a person acts on with `Pressable`, which applies the
   minimum target, the focus indicator and the semantics in one place.
   A bare `InkWell` or `GestureDetector` in `lib/ui/` fails
   `touch_targets_test`.
5. Add the screen to `test/golden/screens_golden_test.dart`, which
   photographs it in both themes, at two text sizes, under both visual
   configurations — eight images, from one entry.

## Cover images

Use the project's image provider, never `Image.network`:

```dart
CoverImage(
  client: components.httpClient,
  source: title.id.source,
  url: title.coverRef,
  title: title.name,
  width: t.density.tileWidth,
  height: t.density.tileHeight,
)
```

The client is passed rather than reached for, so nothing below this can
quietly make its own.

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

Two further limits, recorded in `test/golden/README.md`: the committed
images were generated on macOS, and their text is rendered in Ahem —
solid blocks — because `assets/fonts` is empty until the design system
chooses its faces. They catch layout and palette regressions today and
say nothing at all about typography.

## Measuring the frame budget

```bash
flutter drive \
  --driver=test_driver/integration_test.dart \
  --target=integration_test/frame_budget_test.dart \
  --profile -d <a real low-end device>
```

`flutter drive` and `--profile`, not `flutter test`, and both matter. A
debug build carries assertions, an unoptimised widget tree and no AOT:
on this project's Android emulator the cold start measured 4179 ms in
debug against a 1000 ms budget, which says nothing about the app. Under
plain `flutter test` the harness therefore prints its numbers and does
not assert them, because a budget that fails for the wrong reason is a
budget somebody eventually relaxes for the wrong reason.

And an emulator on Apple silicon will report numbers that flatter the
app in other ways. The budget in the constitution is about a cheap
phone, and only a cheap phone can answer it.
