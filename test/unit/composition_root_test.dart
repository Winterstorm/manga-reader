import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/app/di.dart';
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
}
