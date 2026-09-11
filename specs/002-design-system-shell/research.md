# Phase 0 Research: Design System and Application Shell

**Feature**: `002-design-system-shell` | **Date**: 2026-09-11

## R1. How tokens are expressed

**Decision**: `ThemeExtension` subclasses — one per token family (colour,
type, spacing, elevation, radius, motion, density) — resolved through
`Theme.of(context).extension<T>()`.

**Rationale**: the decisive property is not that it is official, it is `lerp`.
Ambient theming changes the palette as focus moves, and a palette that jumps
between values would be precisely the kind of motion that communicates
nothing. `ThemeExtension` interpolates by construction, so the tint follows
focus instead of snapping to it, and it does so through Flutter's own
animated theme machinery rather than through something we maintain.

**Alternatives considered**: a plain `InheritedWidget` carrying a token
record (simplest, but every transition would be hand-animated); constants in
a Dart file (no runtime theming at all, so ambient theming becomes
impossible); generating tokens from JSON at build time (useful when
designers hand over tokens, which is not the situation — there is no
external design tool in this project).

## R2. How "no magic values" is enforced

**Decision**: a source-scanning test in `test/unit/`, in the same shape as
feature 001's `architecture_test.dart`: it reads every file under `lib/`,
strips comments and strings, and fails on literal colours, durations, curves
and raw pixel numbers outside the token definitions.

**Rationale**: this repository already proved the mechanism, including the
lesson that such a check must ignore comments or it teaches people to write
vaguer comments. A lint plugin would be the textbook answer and costs a
`custom_lint` dependency, a separate analyzer process and a second place for
rules to live; a grep-shaped test runs in the same suite as everything else
and fails the same build.

**Alternatives considered**: `custom_lint` with project rules (better editor
feedback, materially more machinery); code review (this is exactly the rule
that decays under deadline, which is why FR-002 says it must be automated).

## R3. Extracting a tint from a cover

**Decision**: `ColorScheme.fromImageProvider`, which ships in the Flutter SDK
and runs the Material colour quantiser over a decoded image, followed by our
own contrast gate that either accepts the scheme or falls back to the neutral
palette.

**Rationale**: no dependency, and the hard part — quantising an image into a
usable seed — is already solved and maintained by the SDK. What the SDK does
not do is guarantee legibility, which is the part FR-003c makes
non-negotiable, so the gate is ours.

**Alternatives considered**: `palette_generator` (an extra package to do what
the SDK now does); hand-rolled quantisation (weeks of work to be worse);
trusting Material 3's tonal palettes to be legible by construction (they are
usually legible, and "usually" is not what Principle VI says).

## R4. Judging contrast

**Decision**: implement WCAG relative luminance and contrast ratio directly —
about twenty lines — and test it against the published worked examples.

**Rationale**: it is a closed formula from a stable specification. A
dependency for twenty lines of arithmetic buys nothing and adds a supply
chain. Writing it means the ambient gate, the golden tests and the token
verification all share one implementation rather than three approximations.

## R5. Making "every animation has a role" checkable

**Decision**: every animation is constructed through one factory that
requires a `MotionRole` — hierarchy, origin, continuity or progress — and
reads its duration and curve from tokens. A test enumerates every
construction site and fails on any animation created another way.

**Rationale**: SC-005 asks for an inventory of animations and their roles.
An inventory maintained by hand is a document that goes stale; an inventory
derived from the only way to make an animation is a fact. It also gives
reduced motion exactly one place to take effect (R6) instead of thirty.

**Alternatives considered**: a naming convention plus review (decays); a
documented list (goes stale the first busy week).

## R6. Reduced motion

**Decision**: the motion factory reads `MediaQuery.disableAnimationsOf` and
collapses every duration to zero, keeping the state change and dropping the
travel.

**Rationale**: one place, so the rule cannot be half-applied. Collapsing
duration rather than skipping the animation means the end state is always
reached — which is what stops a flow becoming unreachable when motion is off,
the failure FR-015 exists to prevent.

## R7. Cover images must not use `Image.network`

**Decision**: a project `ImageProvider` that fetches through feature 001's
`HostHttpClient` on the `pageImage` lane, decodes at presentation size via
`ResizeImage`, and honours the page reference's own request headers.

**Rationale**: this is the most consequential finding of this research. A
stock `Image.network` opens its own HTTP client, which means every cover on
screen would bypass the rate limiter the constitution requires and the
per-source lanes feature 001 built and tested. The app would be politely
rate-limited in its metadata calls while hammering the same host with images.
Routing images through the host client also gets the cache, the
`Retry-After` handling and the identifiable User-Agent for free, and it is
the only way FR-006's per-source headers reach the request at all.

**Alternatives considered**: `cached_network_image` (its own cache, its own
client, same bypass, plus a second cache to reason about); `Image.network`
with headers (still its own client and still outside the lanes).

## R8. Routing

**Decision**: `go_router` 17.5, the newest this SDK can take.

**Rationale**: published by flutter.dev, actively released, and
feature-complete rather than abandoned — a distinction worth making after
this project's recent experience with archived dependencies. Deep links
matter later for opening a title from a notification or a shared link.

**Correction, recorded rather than quietly fixed**: the first draft of this
research named 18.0.1, because health was checked on pub.dev and SDK
compatibility was not. Version 18 requires Dart 3.12 and this project is on
3.11.5, so pub resolves 17.5.0. The lesson is the narrow one: a package being
current says nothing about whether this toolchain can take it. Moving to
Flutter's next stable would unlock 18, and that is a decision on its own
rather than a side effect of starting a user-interface feature — feature 001's
200 tests are the thing it would put at risk.

**Risk accepted**: eighteen major versions with breaking changes. Routing is
touched by every screen, so a migration is not free. Mitigated by keeping
route definitions in one file and passing only identifiers through routes,
never objects.

## R9. State management

**Decision**: Riverpod 3.3 in the app layer only — again the newest this SDK
takes; 3.4 carries the same Dart 3.12 floor as go_router 18.

**Rationale**: feature 001's domain returns futures of `SourceResult`, and
screens need loading, data and failure states with cancellation when the user
leaves. Riverpod's `AsyncValue` maps onto that almost exactly, and its
provider lifecycle gives per-title and per-source scoping without a
hand-rolled cache. It is a Flutter Favorite, published seven days ago by a
verified publisher, with three million weekly downloads.

**Constraint, enforced not intended**: `lib/domain` and `lib/data` MUST NOT
import Riverpod or any Flutter widget library. Feature 001's architecture
test is extended to check it, because the value of a framework-free domain is
lost the first time a provider appears in it.

**Alternatives considered**: `ChangeNotifier` with `InheritedNotifier` (no
dependency, but we would hand-roll caching, cancellation and scoping that
already exist and are tested elsewhere); Bloc (more ceremony per screen for a
design-led feature).

## R10. Golden images

**Decision**: `matchesGoldenFile` with application fonts loaded explicitly in
the test harness, and goldens generated and verified on **one** platform —
Linux in CI — with local runs comparing against those files.

**Rationale**: golden images are platform-sensitive; text rasterises
differently across operating systems, and goldens generated on macOS fail on
Linux for reasons that have nothing to do with the design. Naming one
platform as the source of truth is the difference between a useful regression
gate and a test everyone learns to ignore.

**Consequence to state plainly**: CI does not exist yet, because the
repository has no remote. Until it does, goldens are generated and compared
locally and the cross-platform guarantee is unverified — so the golden task
is marked blocked in `tasks.md` rather than left looking executable, the same
way feature 001's engine spike is.

## R11. Frame budget measurement

**Decision**: `integration_test` with `watchPerformance`, driving scripted
scroll and navigation runs on a physical low-end Android device, reporting
frame build and raster times.

**Rationale**: it is the SDK's own mechanism and it reports the two numbers
Principle IV names. It cannot run on CI hardware meaningfully, so this is a
device gate in the same class as feature 001's T069, and it is honest to say
so rather than pretend a CI number means something.

## R12. Density and input profiles

**Decision**: a `DensityProfile` token set selected from window size and the
primary pointer, with focus handled by Flutter's `FocusTraversalPolicy` in
its directional form, driven by `Shortcuts` and `Actions` intents.

**Rationale**: intents are the seam that makes a gamepad an adapter later
rather than a redesign. Arrow keys today and a directional pad tomorrow both
produce `DirectionalFocusIntent`; nothing in a screen knows which one
arrived, which is exactly what FR-007a and SC-001 require.
