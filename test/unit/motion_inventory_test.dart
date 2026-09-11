/// SC-005: every animation in the app declares the job it is doing.
///
/// The alternative was a document listing each animation and its
/// justification. That document is accurate for about a fortnight. An
/// inventory derived from the only construction path is accurate for as
/// long as this test runs, which is why the check is a scan and not a
/// list: `lib/ui/` may not build an animation directly, so the set of
/// animations is exactly the set of calls into `lib/design/motion/`.
///
/// Written with the lesson feature 001 taught: the scan strips comments
/// and string literals first, so this file's own prose — and the widget
/// documentation explaining the rule — cannot trip it. There is a test
/// below proving that.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/design/motion/motion.dart';

import '../support/source_scan.dart';

/// Animation machinery. Everything here is legitimate inside
/// `lib/design/motion/` and nowhere else in the UI.
final RegExp _rawAnimation = RegExp(
  r'\bAnimated[A-Z]\w*\('
  r'|\bAnimationController\('
  r'|\bTweenAnimationBuilder\b'
  r'|\bAnimatedBuilder\b'
  r'|\bCurvedAnimation\('
  r'|\b(?:Fade|Slide|Scale|Rotation|Size|Align|Positioned|Decorated)'
  r'Transition\('
  r'|\bHero\(',
);

void main() {
  test('no animation is constructed outside the motion factory', () {
    final List<String> offenders = scanCode(Directory('lib/ui'), _rawAnimation);
    expect(
      offenders,
      isEmpty,
      reason: 'Build it through lib/design/motion with a MotionRole. An '
          'animation with no declared job is ornament, and ornament is '
          'removed rather than shortened.',
    );
  });

  test('every role is reachable, so none is a dead letter', () {
    // A role nobody can name is a role nobody uses, and the inventory
    // would then describe fewer kinds of motion than the app has.
    expect(MotionRole.values, hasLength(4));
    expect(
      MotionRole.values.toSet(),
      <MotionRole>{
        MotionRole.hierarchy,
        MotionRole.origin,
        MotionRole.continuity,
        MotionRole.progress,
      },
    );
  });

  group('the check itself', () {
    test('catches an animation that is really there', () {
      final Directory probe = Directory.systemTemp.createTempSync('motion_hit');
      addTearDown(() => probe.deleteSync(recursive: true));
      File('${probe.path}/bad.dart').writeAsStringSync(
        'Widget b() => AnimatedOpacity(opacity: 1, child: x);\n'
        'Widget c() => Hero(tag: t, child: x);\n'
        'final ctl = AnimationController(vsync: this);\n',
      );
      expect(scanCode(probe, _rawAnimation), hasLength(3));
    });

    test('does not fire on prose about animations', () {
      final Directory probe =
          Directory.systemTemp.createTempSync('motion_prose');
      addTearDown(() => probe.deleteSync(recursive: true));
      File('${probe.path}/fine.dart').writeAsStringSync(
        '// Never write AnimatedOpacity( here; ask the factory instead.\n'
        '/* A Hero( belongs in lib/design/motion. */\n'
        "const why = 'AnimationController( is not allowed in lib/ui';\n"
        'Widget g() => Arrive(role: MotionRole.progress, child: x);\n',
      );
      expect(scanCode(probe, _rawAnimation), isEmpty);
    });
  });
}
