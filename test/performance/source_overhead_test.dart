/// The source layer's share of the first-page budget (SC-005).
///
/// The constitution allows p95 < 1500 ms from tap to first page and allots
/// this layer no more than 10% of it. What is measured here is decoding and
/// mapping a response into domain types.
///
/// What is deliberately excluded, and why:
///   - the network, because the budget says "excluding network time" and
///     because a measurement that varies with someone's wifi is not a
///     regression detector;
///   - the rate limiter's pacing, because waiting a second between metadata
///     requests is policy the app chose, not work it performs. An earlier
///     version of this file measured through the limiter and spent fifty
///     seconds proving that one-per-second means one per second.
///
/// What is therefore not covered: real devices, real networks, and the
/// extension engine. T069 is where the honest end-to-end numbers come from.
library;

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/data/source/builtin/mangadex/mangadex_mapper.dart';
import 'package:manga_reader/domain/model/identifiers.dart';
import 'package:manga_reader/domain/model/title.dart';

import '../fixtures/recorded_responses.dart';

const int iterations = 200;
const double budgetMs = 150; // 10% of the constitution's 1500 ms.

void main() {
  test('decoding and mapping the reference listing stays inside the budget',
      () {
    const MangaDexMapper mapper = MangaDexMapper(SourceId('org.mangadex'));
    final String payload = RecordedResponses.referenceListing;

    // One warm-up: the first run pays for JIT and for lazily-built regexes,
    // and reporting that as the steady-state cost would be dishonest in the
    // pessimistic direction.
    mapper.titles(jsonDecode(payload));

    final List<int> samples = <int>[];
    for (int i = 0; i < iterations; i++) {
      final Stopwatch sw = Stopwatch()..start();
      final Object? decoded = jsonDecode(payload);
      final List<Title> titles = mapper.titles(decoded);
      sw.stop();
      expect(titles, isNotEmpty);
      samples.add(sw.elapsedMicroseconds);
    }

    samples.sort();
    final double p95 = samples[(samples.length * 0.95).floor()] / 1000.0;
    final double median = samples[samples.length ~/ 2] / 1000.0;
    // ignore: avoid_print
    print('source layer: p95 ${p95.toStringAsFixed(2)} ms, '
        'median ${median.toStringAsFixed(2)} ms, budget $budgetMs ms '
        '(${(payload.length / 1024).round()} KB reference payload)');
    expect(p95, lessThan(budgetMs));
  });
}
