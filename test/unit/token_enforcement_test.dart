/// FR-002 and SC-002: no literal colour, duration, curve or raw pixel value
/// in `lib/ui/`.
///
/// This is written with feature 001's lesson built in. Its architecture
/// check once caught its own documentation — the word "QuickJS" in a comment
/// explaining that QuickJS must not be named there — and the fix was to
/// strip comments before matching, because a check that fires on prose
/// teaches people to write vaguer prose. The same applies here, and there is
/// a test below that proves it.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Literal colours, durations and curves. Raw numbers are handled
/// separately, because most numbers in a widget tree are legitimate.
final RegExp _literalColour = RegExp(r'\bColor\(0x|\bColors\.[a-zA-Z]');
final RegExp _literalDuration =
    RegExp(r'\bDuration\(\s*(milliseconds|seconds)\s*:');
final RegExp _literalCurve = RegExp(r'\bCurves\.[a-zA-Z]');

/// Padding, sizes and radii written as numbers rather than asked for by
/// name. `0` and `1` are exempt: they mean "none" and "hairline" and
/// carry no design decision.
final RegExp _rawMeasurement = RegExp(
  r'\b(?:EdgeInsets\.(?:all|symmetric|only|fromLTRB)|SizedBox|Radius\.circular'
  r'|BorderRadius\.circular|width|height|fontSize|letterSpacing|blurRadius)\b'
  r'[^;\n]*?\b(?!0\b|1\b)(\d{2,}|\d\.\d+)\b',
);

String _stripCommentsAndStrings(String source) {
  final String withoutBlock =
      source.replaceAll(RegExp(r'/\*.*?\*/', dotAll: true), '');
  final StringBuffer out = StringBuffer();
  for (final String line in withoutBlock.split('\n')) {
    final int comment = line.indexOf('//');
    final String code = comment == -1 ? line : line.substring(0, comment);
    // Strings can legitimately contain anything; they are copy, not design.
    out.writeln(code
        .replaceAll(RegExp(r"'[^']*'"), "''")
        .replaceAll(RegExp(r'"[^"]*"'), '""'));
  }
  return out.toString();
}

List<String> _scan(Directory dir, RegExp pattern) {
  if (!dir.existsSync()) {
    return const <String>[];
  }
  final List<String> hits = <String>[];
  for (final FileSystemEntity entity in dir.listSync(recursive: true)) {
    if (entity is! File ||
        !entity.path.endsWith('.dart') ||
        entity.path.endsWith('.g.dart')) {
      continue;
    }
    final String code = _stripCommentsAndStrings(entity.readAsStringSync());
    for (final RegExpMatch match in pattern.allMatches(code)) {
      hits.add('${entity.path}: ${match.group(0)!.trim()}');
    }
  }
  return hits;
}

void main() {
  final Directory ui = Directory('lib/ui');

  test('no literal colours in lib/ui', () {
    expect(_scan(ui, _literalColour), isEmpty,
        reason: 'Ask for a colour role from context.tokens.colour. A literal '
            'here is a value the visual direction cannot change.');
  });

  test('no literal durations in lib/ui', () {
    expect(_scan(ui, _literalDuration), isEmpty,
        reason: 'Durations come from context.tokens.motion, which is also '
            'where reduced motion takes effect.');
  });

  test('no literal curves in lib/ui', () {
    expect(_scan(ui, _literalCurve), isEmpty,
        reason: 'Curves come from context.tokens.motion.');
  });

  test('no raw measurements in lib/ui', () {
    expect(_scan(ui, _rawMeasurement), isEmpty,
        reason: 'Spacing, sizes and radii are named by intent so that '
            'changing density changes what the name maps to.');
  });

  group('the check itself', () {
    test('catches a literal that is really there', () {
      final Directory probe =
          Directory.systemTemp.createTempSync('token_probe');
      addTearDown(() => probe.deleteSync(recursive: true));
      File('${probe.path}/bad.dart').writeAsStringSync(
        'import "x";\nfinal c = Color(0xFF112233);\n'
        'const d = Duration(milliseconds: 200);\n',
      );
      expect(_scan(probe, _literalColour), isNotEmpty);
      expect(_scan(probe, _literalDuration), isNotEmpty);
    });

    test('does not fire on prose, which is the mistake 001 taught us', () {
      // A comment explaining the rule must not break the rule. The first
      // version of feature 001's architecture check failed exactly this way,
      // and a check that punishes documentation gets documentation removed.
      final Directory probe =
          Directory.systemTemp.createTempSync('token_prose');
      addTearDown(() => probe.deleteSync(recursive: true));
      File('${probe.path}/fine.dart').writeAsStringSync(
        '// Never write Color(0xFF000000) here; ask for a role instead.\n'
        '/* Durations like Duration(milliseconds: 300) belong in tokens. */\n'
        "const label = 'Curves.easeOut is a token, not a literal';\n"
        'final x = context.tokens.colour.accent;\n',
      );
      expect(_scan(probe, _literalColour), isEmpty);
      expect(_scan(probe, _literalDuration), isEmpty);
      expect(_scan(probe, _literalCurve), isEmpty);
    });

    test('leaves the design system itself alone', () {
      // lib/design is where literals are supposed to live. A check that
      // flagged them there would have nowhere to put a colour at all.
      expect(_scan(Directory('lib/design'), _literalColour), isNotEmpty,
          reason: 'the palette is defined in lib/design, as intended');
    });
  });
}
