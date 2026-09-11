# Quickstart: The reader

**Feature**: `003-chapter-reader`

## Running it

```bash
flutter run                          # WeebCentral, the real source
flutter run -t lib/main_demo.dart    # the in-memory source, for layout work
```

The demo source serves chapters with synthetic pages, which is the right
thing for working on the surface and the wrong thing for anything about
loading, failing or preloading. Use the real source for those.

## The four things most likely to be got wrong

**Progress is written on every page turn.** Not debounced, not flushed on
lifecycle. If you find yourself adding a timer to "avoid hammering the
database", read research R1 first: an abrupt kill runs no callback, and
the requirement is about abrupt kills.

**`resume` is a query, not a record.** There is no per-title row. If you
add one, you have created a second copy of a truth that already exists
and the two will disagree — the same defect that stopped a source switch
from turning back on earlier in this project.

**One value drives reading direction.** The scroll, the tap zones, the
keyboard and any motion all read it. Reversing one and not the others is
the classic bug and it is invisible until someone reads a manga.

**The decoded cache ceiling is set at start-up, not when the reader
opens.** A ceiling that applies only while one screen is open is not a
ceiling.

## Checking the things that are easy to break

```bash
flutter test test/unit/reading_progress_test.dart   # including the kill case
flutter test test/unit/migration_test.dart          # v2 data survives v3
flutter test test/unit/decoded_cache_test.dart      # 96 MB, and eviction
flutter test test/widget/reader_test.dart           # both modes, both directions
flutter test test/widget/reader_a11y_test.dart      # keyboard alone, screen reader alone
flutter test test/unit/motion_inventory_test.dart   # no animation without a role
flutter test test/unit/token_enforcement_test.dart  # no literal in lib/ui
```

## Measuring, and what the measurement is worth

```bash
flutter drive \
  --driver=test_driver/integration_test.dart \
  --target=integration_test/reader_budget_test.dart \
  --profile -d <a real low-end Android device>
```

`flutter drive` and `--profile`, not `flutter test`: a debug build carries
assertions, an unoptimised tree and no AOT, and on this project's emulator
a cold start measured 4179 ms against a 1000 ms budget. That is the build,
not the app.

**The device this needs does not exist yet.** The harness runs on an
emulator and an iPhone 11 and both flatter the app. Under anything but a
profile build on the target device the numbers are printed and the
assertions skipped, deliberately: a budget that fails for the wrong reason
is a budget somebody eventually relaxes for the wrong reason, and an
emulator number reported as a verdict is worse than no number.

## Adding a state to the reader

Take the wording from feature 001's catalogue. If the situation is not in
it, add it *there* — `catalogue_coverage_test` iterates the whole
enumeration with an exhaustive switch, so a new situation will not compile
until it has a screen, which is the point.
