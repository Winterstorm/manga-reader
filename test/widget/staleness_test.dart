/// FR-024: what you already have is shown, with its age stated.
///
/// The failure mode this forbids is the one offline apps fall into by
/// default: a refresh fails, so the screen is replaced by a warning, and
/// content the reader had a moment ago — content still sitting in the
/// cache — is now unreachable behind an apology. Being offline should
/// cost freshness, not access.
///
/// So the age goes *beside* the content, never in front of it.
///
/// Ages are computed from `clock.now()` here, the same clock the widget
/// reads. They used to come from `DateTime.now()` while the widget read
/// the wall clock too, which agreed by luck; the moment the widget was
/// made testable the two clocks diverged and every case in this file
/// failed. A test that derives its expectation from a different clock
/// than the code is a test that agrees until it does not.
library;

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/ui/states/state_renderers.dart';

Widget host(Widget child) => MaterialApp(
      theme: AppTheme.build(brightness: Brightness.dark),
      home: Scaffold(body: child),
    );

void main() {
  testWidgets('the age is stated, not hidden', (WidgetTester tester) async {
    await tester.pumpWidget(host(Column(
      children: <Widget>[
        StalenessNote(
          retrievedAt: clock.now().subtract(const Duration(hours: 3)),
        ),
        const Text('The content itself'),
      ],
    )));
    await tester.pump();

    expect(find.textContaining('3 hours ago'), findsOneWidget);
    expect(find.textContaining('may be out of date'), findsOneWidget);
  });

  testWidgets('the note never replaces the content it describes',
      (WidgetTester tester) async {
    // The substance of FR-024, asserted as co-presence: both are on
    // screen at once. A version that swapped one for the other would
    // pass any test that only looked for the note.
    await tester.pumpWidget(host(Column(
      children: <Widget>[
        StalenessNote(
          retrievedAt: clock.now().subtract(const Duration(days: 2)),
        ),
        const Text('The content itself'),
      ],
    )));
    await tester.pump();

    expect(find.text('The content itself'), findsOneWidget);
    expect(find.textContaining('2 days ago'), findsOneWidget);
  });

  testWidgets('the note sits above the content, not over it',
      (WidgetTester tester) async {
    await tester.pumpWidget(host(Column(
      children: <Widget>[
        StalenessNote(retrievedAt: clock.now()),
        const Text('The content itself'),
      ],
    )));
    await tester.pump();

    final Rect note = tester.getRect(find.byType(StalenessNote));
    final Rect content = tester.getRect(find.text('The content itself'));
    expect(note.overlaps(content), isFalse,
        reason: 'A note drawn over the content is a warning, not a note.');
  });

  group('how the age reads', () {
    for (final MapEntry<Duration, String> age in <Duration, String>{
      Duration.zero: 'just now',
      Duration(seconds: 30): 'just now',
      Duration(minutes: 5): '5 minutes ago',
      Duration(hours: 2): '2 hours ago',
      Duration(days: 4): '4 days ago',
    }.entries) {
      testWidgets('${age.key} reads as "${age.value}"',
          (WidgetTester tester) async {
        // Stated in units a person uses. "Retrieved at 14:03:22Z" is a
        // timestamp; "5 minutes ago" is an answer to the question the
        // reader actually has, which is whether to bother refreshing.
        await tester.pumpWidget(host(
          StalenessNote(retrievedAt: clock.now().subtract(age.key)),
        ));
        await tester.pump();
        expect(find.textContaining(age.value), findsOneWidget);
      });
    }
  });
}
