import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../fixtures/recorded_responses.dart';

void main() {
  forbidRealNetwork();

  test('the reference listing loads and has the shape budgets assume', () {
    final Map<String, dynamic> doc =
        RecordedResponses.json('listing_reference.json');
    expect((doc['data'] as List<dynamic>).length, 20);
    expect(RecordedResponses.referenceListing.length,
        greaterThan(48 * 1024),
        reason: 'the 50 ms budget is defined against a ~50 KB payload');
  });

  test('asking for a recording that was never made fails loudly', () {
    expect(
      () => RecordedResponses.raw('not-recorded.json'),
      throwsA(isA<StateError>()),
    );
  });

  test('reaching the real network is refused, not merely discouraged', () {
    // The guard is the point of this file, so it is itself under test. It
    // throws synchronously, before a future exists, which is why this is a
    // closure rather than an awaited future.
    expect(
      () => HttpClient().getUrl(Uri.parse('https://api.comick.dev/v1.0/search')),
      throwsA(
        isA<NetworkAccessInTestError>().having(
          (NetworkAccessInTestError e) => e.uri.host,
          'host',
          'api.comick.dev',
        ),
      ),
    );
  });
}
