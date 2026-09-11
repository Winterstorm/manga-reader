/// SC-008: every situation feature 001 can produce is reachable in the
/// running app, says something useful, and offers a way forward.
///
/// Feature 001 wrote this catalogue months before any screen existed,
/// and until now every message in it lived only in a unit test. A
/// message that is never rendered is a message nobody has read, and the
/// usual fate of such a message is to be quietly replaced by whatever
/// wording a screen author invented while laying out a box.
///
/// The enumeration is an exhaustive `switch` over the sealed failure
/// type on purpose. Adding a ninth failure to feature 001 will not
/// compile until it is listed here, which is the only way this test
/// stays a coverage test rather than a list of the eight cases somebody
/// happened to think of.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/domain/messages/source_messages.dart';
import 'package:manga_reader/domain/model/source_failure.dart';
import 'package:manga_reader/ui/states/action_labels.dart';
import 'package:manga_reader/ui/states/failure_region.dart';
import 'package:manga_reader/ui/states/hidden_sources.dart';
import 'package:manga_reader/ui/states/unavailable_source.dart';

/// One of every failure the contract can produce.
///
/// Written as a switch over an instance so the compiler checks the list:
/// a new subtype makes this function fail to compile, and the build
/// stops until the new situation has a screen.
String nameOf(SourceFailure failure) => switch (failure) {
      NoConnectivity() => 'NoConnectivity',
      SourceUnreachable() => 'SourceUnreachable',
      Throttled() => 'Throttled',
      HumanVerificationRequired() => 'HumanVerificationRequired',
      SignInRequired() => 'SignInRequired',
      SignInExpired() => 'SignInExpired',
      UnusableResponse() => 'UnusableResponse',
      Cancelled() => 'Cancelled',
    };

const List<SourceFailure> everyFailure = <SourceFailure>[
  NoConnectivity(),
  SourceUnreachable(),
  Throttled(retryAfter: Duration(seconds: 30)),
  HumanVerificationRequired(),
  SignInRequired(),
  SignInExpired(),
  UnusableResponse(detail: 'unparseable'),
  Cancelled(),
];

Widget host(Widget child) => MaterialApp(
      theme: AppTheme.build(brightness: Brightness.dark),
      home: Scaffold(body: SingleChildScrollView(child: child)),
    );

void main() {
  test('the list covers every failure the contract declares', () {
    // Belt to the compiler's braces: the switch above proves each name
    // is handled, this proves none was left out of the list.
    final Set<String> listed =
        everyFailure.map(nameOf).toSet();
    expect(listed, hasLength(everyFailure.length),
        reason: 'A failure appears twice in the list.');
    expect(listed, hasLength(8),
        reason: 'A failure was added to the contract without a screen.');
  });

  for (final SourceFailure failure in everyFailure) {
    testWidgets('${nameOf(failure)} reaches a person',
        (WidgetTester tester) async {
      final List<RecoveryAction> taken = <RecoveryAction>[];
      await tester.pumpWidget(host(FailureRegion(
        failure: failure,
        sourceName: 'Example Source',
        onAction: taken.add,
      )));
      await tester.pump();

      final UserMessage message = SourceMessages.forFailure(failure);

      // The headline, with the placeholder filled in — not the literal
      // "{source}", which is what a screen that forgot to substitute
      // would show.
      expect(
        find.text(message.headline.replaceAll('{source}', 'Example Source')),
        findsOneWidget,
      );
      expect(find.textContaining('{source}'), findsNothing);

      // At least one way forward, and it has to be a real one: an
      // explanation with no exit is a dead end that apologises.
      expect(message.actions, isNotEmpty);
      final Iterable<RecoveryAction> pressable =
          message.actions.where(isPressable);
      for (final RecoveryAction action in pressable) {
        expect(find.text(labelFor(action)), findsOneWidget,
            reason: '${nameOf(failure)} offers $action and does not show it');
      }

      if (pressable.isNotEmpty) {
        await tester.tap(find.text(labelFor(pressable.first)));
        await tester.pump();
        expect(taken, contains(pressable.first),
            reason: 'The action is drawn but does nothing.');
      }
    });
  }

  for (final EmptySituation situation in EmptySituation.values) {
    testWidgets('$situation reaches a person', (WidgetTester tester) async {
      await tester.pumpWidget(host(EmptyRegion(
        situation: situation,
        sourceName: 'Example Source',
        onAction: (RecoveryAction action) {},
      )));
      await tester.pump();

      final UserMessage message = SourceMessages.forEmpty(situation);
      expect(
        find.text(message.headline.replaceAll('{source}', 'Example Source')),
        findsOneWidget,
      );
      expect(find.textContaining('{source}'), findsNothing);
      for (final RecoveryAction action in message.actions.where(isPressable)) {
        expect(find.text(labelFor(action)), findsOneWidget);
      }
    });
  }

  testWidgets('the hidden-sources state names the setting responsible',
      (WidgetTester tester) async {
    // The empty state most easily mistaken for a broken app: its cause
    // is a setting the reader turned on, possibly months ago, on a
    // screen they are not looking at.
    bool opened = false;
    await tester.pumpWidget(host(
      HiddenSourcesView(onOpenContentSetting: () => opened = true),
    ));
    await tester.pump();

    expect(find.textContaining('content setting'), findsOneWidget);
    await tester.tap(find.text(labelFor(RecoveryAction.openContentSetting)));
    await tester.pump();
    expect(opened, isTrue,
        reason: 'Naming a setting the reader cannot reach is worse than '
            'saying nothing: it proves they are one screen away and does '
            'not say which.');
  });

  testWidgets('an unavailable restored source is named, not just counted',
      (WidgetTester tester) async {
    await tester.pumpWidget(host(
      const UnavailableSourceView(sourceName: 'Retired Source'),
    ));
    await tester.pump();

    expect(find.textContaining('Retired Source'), findsOneWidget);
  });

  testWidgets('no message shown to a reader carries machinery',
      (WidgetTester tester) async {
    // FR-025, checked at the point of rendering rather than in the
    // catalogue: a screen could still append a code to a headline.
    for (final SourceFailure failure in everyFailure) {
      await tester.pumpWidget(host(FailureRegion(
        failure: failure,
        sourceName: 'Example Source',
      )));
      await tester.pump();

      final Iterable<String> rendered = tester
          .widgetList<Text>(find.byType(Text))
          .map((Text t) => t.data ?? '')
          .where((String s) => s.isNotEmpty);
      for (final String line in rendered) {
        expect(line, isNot(matches(RegExp(r'\b(HTTP\s*)?[45]\d\d\b'))),
            reason: 'a status code reached a reader: "$line"');
        expect(line, isNot(contains('Exception')));
        expect(line, isNot(contains('#0 ')));
      }
    }
  });
}
