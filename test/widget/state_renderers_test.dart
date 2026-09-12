/// Every situation feature 001 wrote is reachable, says something, and
/// offers a way forward (FR-022, FR-025, SC-008).
library;

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/domain/messages/source_messages.dart';
import 'package:manga_reader/domain/model/source_failure.dart';
import 'package:manga_reader/ui/states/state_renderers.dart';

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

Widget host(Widget child, {Brightness brightness = Brightness.dark}) =>
    MaterialApp(
      theme: AppTheme.build(brightness: brightness),
      home: Scaffold(body: child),
    );

void main() {
  group('failures', () {
    for (final SourceFailure failure in allFailures) {
      testWidgets('${failure.runtimeType} renders with a way forward',
          (WidgetTester tester) async {
        final UserMessage message = SourceMessages.forFailure(failure);
        await tester.pumpWidget(host(
          StateMessageView(message: message, sourceName: 'Example', onAction: (_) {}),
        ));

        expect(find.textContaining('Example').evaluate().isNotEmpty ||
            find.text(message.headline).evaluate().isNotEmpty, isTrue);
        // At least one action is offered, and offered as something to do.
        expect(find.byType(InkWell), findsAtLeastNWidgets(1));
      });
    }
  });

  group('empty situations', () {
    for (final EmptySituation situation in EmptySituation.values) {
      testWidgets('$situation renders with a way forward',
          (WidgetTester tester) async {
        await tester.pumpWidget(host(
          StateMessageView(
            message: SourceMessages.forEmpty(situation),
            sourceName: 'Example',
            onAction: (_) {},
          ),
        ));
        expect(find.byType(InkWell), findsAtLeastNWidgets(1));
      });
    }
  });

  testWidgets('no rendered message leaks a status code or exception name',
      (WidgetTester tester) async {
    // Two of the failures above deliberately carry ugly diagnostic strings.
    // The point is that none of it reaches the screen (FR-025, SC-004).
    final RegExp jargon = RegExp(
      r'\b(HTTP|[45]\d\d|Exception|Error|SocketException|FormatException|'
      r'stack trace|null)\b',
      caseSensitive: false,
    );
    for (final SourceFailure failure in allFailures) {
      await tester.pumpWidget(host(
        StateMessageView(
          message: SourceMessages.forFailure(failure),
          sourceName: 'Example',
        ),
      ));
      for (final Text text in tester.widgetList<Text>(find.byType(Text))) {
        expect(jargon.hasMatch(text.data ?? ''), isFalse,
            reason: 'jargon reached the screen: ${text.data}');
      }
    }
  });

  testWidgets('the source name is substituted, never concatenated',
      (WidgetTester tester) async {
    await tester.pumpWidget(host(
      StateMessageView(
        message: SourceMessages.forFailure(const SourceUnreachable()),
        sourceName: 'Comick',
      ),
    ));
    expect(find.textContaining('Comick'), findsOneWidget);
    expect(find.textContaining('{source}'), findsNothing);
  });

  testWidgets('an action the app is already performing is not a button',
      (WidgetTester tester) async {
    // Throttling offers "waiting", which the app does by itself. Offering a
    // button would invite the reader to do work already taken on.
    await tester.pumpWidget(host(
      StateMessageView(
        message: SourceMessages.forFailure(
            const Throttled(retryAfter: Duration(seconds: 30))),
        sourceName: 'Example',
        onAction: (_) {},
      ),
    ));
    final Iterable<InkWell> wells = tester.widgetList<InkWell>(find.byType(InkWell));
    expect(wells.where((InkWell w) => w.onTap == null), isNotEmpty);
  });

  testWidgets('a placeholder holds the exact size of what is coming',
      (WidgetTester tester) async {
    // FR-013: nothing moves when content arrives, because the space was
    // already the right shape.
    await tester.pumpWidget(host(
      const ContentPlaceholder(width: 116, height: 170),
    ));
    final Size size = tester.getSize(find.byType(ContentPlaceholder));
    expect(size.width, 116);
    expect(size.height, 170);
  });

  testWidgets('stale content states its age without hiding itself',
      (WidgetTester tester) async {
    await tester.pumpWidget(host(
      Column(children: <Widget>[
        StalenessNote(
            retrievedAt: clock.now().subtract(const Duration(hours: 3))),
        const Text('the content itself'),
      ]),
    ));
    expect(find.textContaining('3 hours ago'), findsOneWidget);
    expect(find.text('the content itself'), findsOneWidget);
  });

  testWidgets('every action intent has a word', (WidgetTester tester) async {
    for (final RecoveryAction action in RecoveryAction.values) {
      await tester.pumpWidget(host(
        StateMessageView(
          message: UserMessage(
            headline: 'Headline',
            body: 'Body',
            actions: <RecoveryAction>[action],
          ),
          onAction: (_) {},
        ),
      ));
      expect(find.byType(InkWell), findsOneWidget,
          reason: '$action rendered nothing');
    }
  });
}
