import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:manga_reader/app/di.dart';
import 'package:manga_reader/design/theme/treatments.dart';
import 'package:manga_reader/data/source/builtin/mangadex/mangadex_source.dart';

void main() {
  test('the graph builds and is immediately usable, offline', () {
    // No await anywhere in this test on purpose: if building the app
    // required a round trip, Principle III would already be lost before any
    // screen had a chance to honour it.
    final AppComponents app =
        AppComponents.build(executor: NativeDatabase.memory());
    expect(app.registry.defaultSource.id, MangaDexSource.sourceId);
    expect(app.registry.usable(showAdult: false), isNotEmpty);
    app.dispose();
  });

  test('the visual direction is a value the composition root carries', () {
    // FR-003b in its plainest form: switching the whole direction is one
    // argument, not an edit to a screen.
    final AppComponents ambient =
        AppComponents.build(executor: NativeDatabase.memory());
    final AppComponents neutral = AppComponents.build(
      executor: NativeDatabase.memory(),
      treatments: Treatments.neutral,
    );
    addTearDown(ambient.dispose);
    addTearDown(neutral.dispose);

    expect(ambient.treatments.isNeutral, isFalse);
    expect(neutral.treatments.isNeutral, isTrue);
    expect(neutral.themeFor(Brightness.dark), isNotNull);
  });

  test('the one HTTP client is reachable, so nothing needs to make its own',
      () {
    final AppComponents app =
        AppComponents.build(executor: NativeDatabase.memory());
    addTearDown(app.dispose);
    expect(app.httpClient, isNotNull);
  });
}
