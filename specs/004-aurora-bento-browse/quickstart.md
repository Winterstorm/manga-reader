# Quickstart: Aurora and the highlights block

## See it

```bash
flutter run -d <device>          # Browse opens with the highlights block
```

1. Fresh install: Featured and Just updated, no Continue reading, no gap.
2. Open any title, read a few pages, go back to Browse: Continue reading
   appears with the chapter and progress; one tap returns to that page.
3. Settings → Appearance → Aurora off: the same screen on the plain ground.
4. Turn on the OS reduced-motion setting and change the featured title (pull to
   refresh): the colour changes without a crossfade.
5. Widen a desktop window past the wide threshold: four columns, covers keep
   their proportions.

## Verify it

```bash
flutter test test/unit/highlights_selection_test.dart \
             test/unit/highlight_arrangement_test.dart \
             test/unit/aurora_gate_test.dart \
             test/unit/migration_test.dart \
             test/unit/backup_test.dart \
             test/widget/highlights_block_test.dart \
             test/widget/continue_reading_test.dart
flutter test test/unit/token_enforcement_test.dart test/unit/motion_inventory_test.dart
flutter test test/golden/screens_golden_test.dart       # aurora on and neutral
flutter test test/performance/browse_scroll_test.dart   # backdrop not repainted on scroll
```

Frame timing on a real low-end Android device is the release gate, as for
feature 002.

### Recorded (2026-12-12, host, not a device)

`browse_scroll_test` asserts the property the budget rests on: the Aurora
painter is not called once during a 30-frame scroll — the light sits in its
own repaint boundary and the content moves over it.

Host CPU per frame (build, layout, paint; 60-frame scripted drag, each case
run alone so neither pays the other's warm-up):

| Case | p99 |
|------|-----|
| Aurora on | 7.3–8.8 ms |
| Neutral | 7.7–7.9 ms |

No difference the host can see. Run together, the first case pays JIT
warm-up and reads four times slower — which is why these were taken apart.
A device measurement is still owed.

### Tuning noted

The gate passes every cover of the synthetic corpus at a peak opacity of
0.32 using the derived scheme's container colours. Accent colours failed at
any opacity above 0.06 on the dark theme: they are built to stand out from
the ground, which a backdrop behind text must not do. At 0.32 the light is
subtle; the light theme would tolerate about 0.54, so a per-brightness
token is the lever if it reads as too faint on a phone.
