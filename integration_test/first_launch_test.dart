/// Principle III on a real device (T021).
///
/// Everything else in this feature runs on the host VM against fixtures.
/// This is the only test that puts the boot path on actual hardware, and it
/// asserts the one claim the principle makes: the app is useful the moment
/// it opens, with nothing configured and nothing fetched.
///
/// It deliberately does not assert catalogue content. A test that needed a
/// live source to prove "usable on first launch" would be proving the
/// opposite of what Principle III says.
library;

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:manga_reader/app/di.dart';
import 'package:manga_reader/data/source/registry/source_registry.dart';
import 'package:manga_reader/domain/model/paged_result.dart';
import 'package:manga_reader/domain/model/source_failure.dart';
import 'package:manga_reader/domain/model/source_result.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'dart:io';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a cold start reaches a usable state with nothing configured',
      (WidgetTester tester) async {
    final Stopwatch sw = Stopwatch()..start();

    // A real on-disk database in the app's own directory, because an
    // in-memory one would skip exactly the part that can fail on a device:
    // sqlite3 actually loading.
    final Directory dir = await getApplicationSupportDirectory();
    final File file = File(p.join(dir.path, 'first_launch_test.sqlite'));
    if (file.existsSync()) {
      file.deleteSync();
    }

    final AppComponents app =
        AppComponents.build(executor: NativeDatabase(file));
    addTearDown(() async {
      await app.dispose();
      if (file.existsSync()) {
        file.deleteSync();
      }
    });

    // The schema is created on first use, on device, with the real engine.
    await app.database.customSelect('SELECT 1').get();
    sw.stop();

    expect(app.registry.defaultSource, isNotNull);
    expect(app.registry.usable(showAdult: false), isNotEmpty,
        reason: 'first launch offered the user nothing at all');

    // The constitution's cold-start budget is 2000 ms to an interactive
    // library. This measures only the data layer's share of it, on a device,
    // which is the part this feature owns.
    expect(sw.elapsedMilliseconds, lessThan(2000),
        reason: 'the source layer alone ate the whole cold-start budget');

    // ignore: avoid_print
    print('cold start, data layer only: ${sw.elapsedMilliseconds} ms');
  });

  testWidgets('a source call on a device returns a typed result, not a crash',
      (WidgetTester tester) async {
    // Whatever the network does here — reachable, blocked, or a captive
    // portal — the contract says the caller gets a value or a typed failure.
    // An uncaught exception escaping to the UI is the failure mode this
    // guards against, and it only shows up off the host VM.
    final AppComponents app =
        AppComponents.build(executor: NativeDatabase.memory());
    addTearDown(app.dispose);

    // There is no embedded source: MangaDex was removed for not
    // answering and its replacement is not written. The contract claim
    // below therefore needs one supplied, and the demo source is the
    // only one this build has. That is weaker than it was — it no
    // longer exercises a real network stack on the device — and saying
    // so is better than deleting the test and losing the shape of it.
    final RegisteredSource? source = app.registry.defaultSource;
    if (source == null) {
      markTestSkipped('No embedded source to call: settled decision 5 is '
          'unmet until one is written.');
      return;
    }
    final SourceResult<PagedResult<Title>> result =
        await source.repository.popular();

    expect(result, anyOf(isA<Ok<PagedResult<Title>>>(),
        isA<Failed<PagedResult<Title>>>()));

    // Which failure it is matters beyond this test. NoConnectivity means
    // the name did not resolve; SourceUnreachable with a timeout means it
    // resolved and nothing answered. Those point at different causes, and
    // the difference is currently deciding whether the constitution's named
    // default source has to change.
    final String detail = switch (result) {
      Ok<PagedResult<Title>>(:final PagedResult<Title> value) =>
        'ok, ${value.items.length} items',
      Failed<PagedResult<Title>>(:final SourceFailure failure) =>
        switch (failure) {
          SourceUnreachable(:final String? cause) => 'unreachable ($cause)',
          _ => failure.runtimeType.toString(),
        },
    };
    // ignore: avoid_print
    print('device source call produced: $detail');
  });
}
