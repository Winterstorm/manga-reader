/// Type styles.
///
/// Sizes are declared at the platform's default text scale and are scaled by
/// Flutter's own `MediaQuery` machinery, so honouring the reader's font size
/// setting (FR-009) is a property of the type system rather than something
/// each screen has to remember.
library;

import 'package:flutter/material.dart';

@immutable
class TypeTokens extends ThemeExtension<TypeTokens> {
  const TypeTokens({
    required this.display,
    required this.titleLarge,
    required this.titleSmall,
    required this.body,
    required this.bodyMuted,
    required this.label,
    required this.mono,
  });

  /// The hero's title and nothing else. A display face used twice on a
  /// screen is a display face that has stopped meaning "this one".
  final TextStyle display;
  final TextStyle titleLarge;
  final TextStyle titleSmall;
  final TextStyle body;
  final TextStyle bodyMuted;
  final TextStyle label;

  /// Diagnostics only — the capability log, and nothing a reader meets in
  /// the course of reading.
  final TextStyle mono;

  @override
  TypeTokens copyWith({
    TextStyle? display,
    TextStyle? titleLarge,
    TextStyle? titleSmall,
    TextStyle? body,
    TextStyle? bodyMuted,
    TextStyle? label,
    TextStyle? mono,
  }) =>
      TypeTokens(
        display: display ?? this.display,
        titleLarge: titleLarge ?? this.titleLarge,
        titleSmall: titleSmall ?? this.titleSmall,
        body: body ?? this.body,
        bodyMuted: bodyMuted ?? this.bodyMuted,
        label: label ?? this.label,
        mono: mono ?? this.mono,
      );

  @override
  TypeTokens lerp(ThemeExtension<TypeTokens>? other, double t) {
    if (other is! TypeTokens) {
      return this;
    }
    return TypeTokens(
      display: TextStyle.lerp(display, other.display, t)!,
      titleLarge: TextStyle.lerp(titleLarge, other.titleLarge, t)!,
      titleSmall: TextStyle.lerp(titleSmall, other.titleSmall, t)!,
      body: TextStyle.lerp(body, other.body, t)!,
      bodyMuted: TextStyle.lerp(bodyMuted, other.bodyMuted, t)!,
      label: TextStyle.lerp(label, other.label, t)!,
      mono: TextStyle.lerp(mono, other.mono, t)!,
    );
  }
}
