/// T048, the automated half of SC-001: no screen decides focus from where
/// a pointer happens to be.
///
/// This is the check that keeps the third density profile an addition
/// rather than a rewrite. A gamepad has no cursor. A screen that asks
/// "what is under the pointer?" to decide what is focused has no answer
/// for one, and the absence is invisible until someone plugs a controller
/// in and finds that nothing is selected.
///
/// Hover is not the thing being banned. Hover is something a pointer does
/// to a control that already knows how to be highlighted; the ban is on
/// *deriving focus from a position*. The difference is exactly the
/// difference between an input the app supports and an input the app
/// requires.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../support/source_scan.dart';

/// Reading a pointer's coordinates, or hit-testing to find out what is
/// under it, in order to decide state.
final RegExp _pointerPosition = RegExp(
  r'\bPointer(?:Hover|Move|Down)Event\b'
  r'|\blocalPosition\b'
  r'|\bglobalPosition\b'
  r'|\bhitTest\('
  r'|\bMouseRegion\s*\(\s*onHover\s*:'
  r'|\bRendererBinding\.instance\.mouseTracker\b',
);

void main() {
  test('no screen derives focus from a pointer position', () {
    final List<String> offenders = scanCode(
      Directory('lib/ui'),
      _pointerPosition,
      // The one legitimate reader of the mouse tracker: deciding which
      // density profile to use is a question about the *device*, not
      // about where the device is pointing, and it is answered once.
      skip: <String>{'lib/ui/shell/density.dart'},
    );
    expect(
      offenders,
      isEmpty,
      reason: 'Focus is state the app owns and moves. A gamepad has no '
          'cursor, so a screen that reads one has no answer for it.',
    );
  });

  group('the check itself', () {
    test('catches a screen that reads a pointer position', () {
      final Directory probe = Directory.systemTemp.createTempSync('ptr_hit');
      addTearDown(() => probe.deleteSync(recursive: true));
      File('${probe.path}/bad.dart').writeAsStringSync(
        'void f(PointerHoverEvent e) { focus = e.localPosition; }\n',
      );
      expect(scanCode(probe, _pointerPosition), isNotEmpty);
    });

    test('does not fire on prose, nor on plain hover callbacks', () {
      final Directory probe = Directory.systemTemp.createTempSync('ptr_ok');
      addTearDown(() => probe.deleteSync(recursive: true));
      File('${probe.path}/fine.dart').writeAsStringSync(
        '// Never decide focus from a PointerHoverEvent.localPosition.\n'
        'Widget b() => FocusableActionDetector(\n'
        '  onShowHoverHighlight: (bool v) => setState(() => hovered = v),\n'
        '  child: x,\n'
        ');\n',
      );
      expect(scanCode(probe, _pointerPosition), isEmpty);
    });
  });
}
