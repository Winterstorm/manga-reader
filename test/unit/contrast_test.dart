/// WCAG contrast, tested against the specification's own worked values
/// before it is written (research R4).
///
/// This is twenty lines of arithmetic from a stable specification, and it
/// is the single implementation the ambient gate, the token verification
/// and the golden tests all share. Three approximations of it would be
/// three chances to disagree about whether a screen is legible.
library;

import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/design/contrast.dart';

const Color black = Color(0xFF000000);
const Color white = Color(0xFFFFFFFF);

void main() {
  group('relative luminance', () {
    test('black is 0 and white is 1', () {
      expect(relativeLuminance(black), closeTo(0.0, 0.0001));
      expect(relativeLuminance(white), closeTo(1.0, 0.0001));
    });

    test('green contributes most and blue least, as the formula weights', () {
      final double r = relativeLuminance(const Color(0xFFFF0000));
      final double g = relativeLuminance(const Color(0xFF00FF00));
      final double b = relativeLuminance(const Color(0xFF0000FF));
      expect(g, greaterThan(r));
      expect(r, greaterThan(b));
    });
  });

  group('contrast ratio', () {
    test('black on white is 21 to 1, the maximum', () {
      expect(contrastRatio(black, white), closeTo(21.0, 0.01));
    });

    test('a colour against itself is 1 to 1, the minimum', () {
      expect(contrastRatio(white, white), closeTo(1.0, 0.0001));
      expect(contrastRatio(const Color(0xFF3A7BD5), const Color(0xFF3A7BD5)),
          closeTo(1.0, 0.0001));
    });

    test('order does not matter', () {
      const Color a = Color(0xFF2E8B57);
      const Color b = Color(0xFFF5DEB3);
      expect(contrastRatio(a, b), closeTo(contrastRatio(b, a), 0.0001));
    });

    test('the published AA boundary pair falls on the right sides', () {
      // #767676 on white is the canonical "just passes" grey at 4.54, and
      // #777777 the canonical "just fails" at 4.48. If an implementation is
      // subtly wrong, this is the pair that catches it — both round to the
      // same number at one decimal place.
      expect(contrastRatio(const Color(0xFF767676), white),
          greaterThanOrEqualTo(4.5));
      expect(contrastRatio(const Color(0xFF777777), white), lessThan(4.5));
    });

    test('alpha is not silently treated as opaque', () {
      // A half-transparent foreground has a real contrast against its
      // background and it is not the opaque one. Refusing to guess is safer
      // than composing against an assumed surface.
      expect(
        () => contrastRatio(const Color(0x80000000), white),
        throwsArgumentError,
      );
    });
  });

  group('the AA thresholds the project actually uses', () {
    test('normal text needs 4.5, large text and indicators need 3', () {
      expect(meetsAA(black, white), isTrue);
      expect(meetsAA(const Color(0xFF949494), white), isFalse);
      expect(meetsAALarge(const Color(0xFF949494), white), isTrue);
    });
  });
}
