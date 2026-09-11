/// Principle III, made checkable.
///
/// The rule "no dead ends, no jargon" is the kind that decays quietly: one
/// error message ships with a status code in it because it was quicker, and
/// six months later half of them have one. These tests are what stops that.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/domain/messages/source_messages.dart';
import 'package:manga_reader/domain/model/source_failure.dart';

/// Every case of the sealed hierarchy. The compiler cannot enumerate a sealed
/// type for us at runtime, so this list is maintained by hand — and the
/// exhaustive switch in the catalogue is what fails the build if a case is
/// added and forgotten there.
const List<SourceFailure> allFailures = <SourceFailure>[
  NoConnectivity(),
  SourceUnreachable(cause: 'HTTP 503 SocketException'),
  Throttled(retryAfter: Duration(seconds: 30)),
  HumanVerificationRequired(),
  SignInRequired(),
  SignInExpired(),
  UnusableResponse(detail: 'FormatException at offset 12'),
  Cancelled(),
];

void main() {
  test('every failure offers at least one concrete action', () {
    for (final SourceFailure failure in allFailures) {
      final UserMessage message = SourceMessages.forFailure(failure);
      expect(message.actions, isNotEmpty,
          reason: '${failure.runtimeType} is a dead end');
    }
  });

  test('every empty situation offers at least one concrete action', () {
    for (final EmptySituation situation in EmptySituation.values) {
      expect(SourceMessages.forEmpty(situation).actions, isNotEmpty,
          reason: '$situation is a dead end');
    }
  });

  test('no message leaks a status code, an exception name or a stack trace',
      () {
    // SC-004. Note that two of the failures above deliberately carry ugly
    // diagnostic strings; the point is that none of it reaches the user.
    final RegExp jargon = RegExp(
      r'\b(HTTP|[45]\d\d|null|Exception|Error|stack trace|socket|timeout|'
      r'JSON|parse|schema|token|API)\b',
      caseSensitive: false,
    );
    final List<UserMessage> messages = <UserMessage>[
      ...allFailures.map(SourceMessages.forFailure),
      ...EmptySituation.values.map(SourceMessages.forEmpty),
    ];
    for (final UserMessage m in messages) {
      final String text = '${m.headline} ${m.body}';
      expect(jargon.hasMatch(text), isFalse,
          reason: 'jargon reached the user in: "$text"');
    }
  });

  test('headlines are short enough to read at a glance', () {
    for (final SourceFailure failure in allFailures) {
      expect(SourceMessages.forFailure(failure).headline.length,
          lessThanOrEqualTo(60));
    }
  });

  test('a failure the user caused is not dressed up as an alarm', () {
    final UserMessage cancelled = SourceMessages.forFailure(const Cancelled());
    expect(cancelled.headline.toLowerCase(), isNot(contains('fail')));
    expect(cancelled.headline.toLowerCase(), isNot(contains('error')));
  });
}
