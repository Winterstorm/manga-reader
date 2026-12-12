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
flutter test test/performance/browse_scroll_test.dart   # frame budget, aurora on
```

Frame timing on a real low-end Android device is the release gate, as for
feature 002.
