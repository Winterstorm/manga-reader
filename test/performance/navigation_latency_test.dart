/// From tapping a cover to the detail view being readable: p95 under
/// 300 ms, with the data already in hand.
///
/// What this measures and what it does not, stated plainly because a
/// performance test that overclaims is worse than none. It measures the
/// cost of building and laying out the detail screen when the title and
/// its chapters are already resolved — the shell's own work. It does not
/// measure the network, the source, or a real device's raster thread.
///
/// So the budget here is deliberately the whole 300 ms while the work
/// being timed is a fraction of it: the headroom is what the rest of the
/// journey gets to spend. A regression that eats the headroom shows up as
/// a number that climbs toward the budget long before it crosses it,
/// which is why the measurement is printed on every run.
library;

import 'package:drift/native.dart';
import 'package:flutter/material.dart' hide Title;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/app/di.dart';
import 'package:manga_reader/data/http/rate_limiter.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/domain/model/chapter.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/source_result.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/ui/detail/detail_screen.dart';
import 'package:manga_reader/ui/detail/providers.dart';
import 'package:manga_reader/ui/browse/providers.dart';

import '../fixtures/fake_source.dart';

const Duration budget = Duration(milliseconds: 300);
const int samples = 30;

/// Discarded before measuring, and said so out loud because that is the
/// only honest way to discard anything.
///
/// The first sample of this benchmark ran at 1226 ms, the next four at
/// 264, 251, 177 and 188, settling near 105. That decay is the Dart VM
/// compiling the widget tree, not the screen being slow — and with only
/// thirty samples those few outliers *are* the p95, so the first version
/// of this test was reporting the compiler's warm-up as the reader's
/// wait.
const int warmUp = 8;

const SourceId source = SourceId('io.example');
final TitleId titleId = TitleId(source, 't1');

Title aTitle() => Title(
      id: titleId,
      name: 'Silent Harbor',
      // No cover address: this test is about layout cost, and a cover
      // would drag the image pipeline and its timers into the sample.
      description: 'A harbour that has not heard a ship in thirty years, '
          'and the keeper who still lights the lamp for one.',
      authors: const <String>['An Author'],
      tags: const <String>['Drama', 'Slice of life'],
      status: PublicationStatus.ongoing,
    );

/// A long list, because the realistic case is a series with hundreds of
/// chapters and the lazy build is what keeps that affordable.
List<Chapter> chapters(int count) => <Chapter>[
      for (int i = count; i >= 1; i--)
        Chapter(
          id: ChapterId(titleId, 'c$i'),
          number: i.toDouble(),
          name: 'Chapter name $i',
          publishedAt: DateTime.utc(2026, 1, 1),
          scanlator: 'A Group',
        ),
    ];

void main() {
  late AppComponents app;

  setUp(() {
    RateLimiter.resetAll();
    app = AppComponents.build(
      executor: NativeDatabase.memory(),
      builtIn: FakeSource(id: source),
    );
  });
  tearDown(() => app.dispose());

  testWidgets('opening a title stays inside the 300 ms budget',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final SourceResult<Title> detail = Ok<Title>(aTitle());
    final SourceResult<List<Chapter>> list =
        Ok<List<Chapter>>(chapters(400));

    final List<int> micros = <int>[];
    for (int i = 0; i < samples + warmUp; i++) {
      final Stopwatch watch = Stopwatch()..start();
      await tester.pumpWidget(
        ProviderScope(
          // A fresh scope each run, so no sample is measuring the
          // previous one's warm providers.
          key: ValueKey<int>(i),
          overrides: [
            appComponentsProvider.overrideWithValue(app),
            titleDetailProvider(titleId)
                .overrideWith((Ref ref) async => detail),
            chaptersProvider(titleId).overrideWith((Ref ref) async => list),
          ],
          child: MaterialApp(
            theme: AppTheme.build(brightness: Brightness.dark),
            home: DetailScreen(titleId: titleId),
          ),
        ),
      );
      // The providers resolve on the microtask queue; one more pump is
      // what turns "loading" into the readable screen being measured.
      await tester.pump();
      watch.stop();
      micros.add(watch.elapsedMicroseconds);
    }

    // ignore: avoid_print
    print('PROBE raw first5=${micros.take(5).map((int m) => (m / 1000).round()).toList()} '
        'last5=${micros.skip(micros.length - 5).map((int m) => (m / 1000).round()).toList()}');
    final List<int> measured = micros.sublist(warmUp)..sort();
    final int p95 = measured[(measured.length * 95 / 100).floor().clamp(
      0,
      measured.length - 1,
    )];
    final int median = measured[measured.length ~/ 2];

    // ignore: avoid_print
    print('browse to detail: p95 ${(p95 / 1000).toStringAsFixed(1)} ms, '
        'median ${(median / 1000).toStringAsFixed(1)} ms, '
        'budget ${budget.inMilliseconds} ms '
        '(400 chapters, ${measured.length} samples after $warmUp warm-up)');

    expect(
      p95,
      lessThan(budget.inMicroseconds),
      reason: 'The data was already in hand. Anything spent here is spent '
          'on drawing, and the reader has nothing to look at meanwhile.',
    );
  });
}
