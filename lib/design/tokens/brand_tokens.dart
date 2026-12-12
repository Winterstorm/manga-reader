/// The Aurora UI direction's own colours: what the colour roles have no
/// role for (feature 004, User Story 4, research R9).
///
/// A role in [ColourTokens] says what a colour is for on every screen. These
/// are the direction's signature — the one gradient used sparingly, the
/// worded tags, the backdrop behind everything — and they live apart so that
/// a later direction can drop them without touching a single role.
library;

import 'package:flutter/material.dart';

/// One tag's colours: ink on its own soft background. A tag always carries
/// words; the colour only says which kind (FR-027).
@immutable
class TagColours {
  const TagColours({required this.ink, required this.background});

  final Color ink;
  final Color background;

  TagColours lerp(TagColours other, double t) => TagColours(
        ink: Color.lerp(ink, other.ink, t)!,
        background: Color.lerp(background, other.background, t)!,
      );
}

@immutable
class BrandTokens extends ThemeExtension<BrandTokens> {
  const BrandTokens({
    required this.gradient,
    required this.wordmark,
    required this.onGradient,
    required this.onGradientSoft,
    required this.fresh,
    required this.updated,
    required this.ranked,
    required this.backdrop,
    required this.shadowTint,
  });

  /// The brand gradient's stops, start to end. Reserved for the few things
  /// that matter most: Continue reading, a title's primary action, the
  /// active place in the navigation (FR-024).
  final List<Color> gradient;

  /// The product's name drawn as a gradient on the ground: the brand's
  /// hues at a lightness that reads there as large text (3:1), which the
  /// fill [gradient] does not on the dark theme.
  final List<Color> wordmark;

  /// Text and icons on the gradient. Verified against every stop, because a
  /// label can land anywhere along it (FR-026).
  final Color onGradient;

  /// A translucent darkening wash: a tag's background and a progress bar's
  /// track on the gradient. A lightening wash was tried first and took
  /// white text below 4.5:1 on the gradient's magenta end; darkening can
  /// only help the white on it, checked over the wash on every stop.
  final Color onGradientSoft;

  /// A new chapter, or a title trending because of one.
  final TagColours fresh;

  /// Just updated.
  final TagColours updated;

  /// A ranking.
  final TagColours ranked;

  /// The backdrop's fields, in painting order. Fixed brand colours, not
  /// derived from a cover (FR-025).
  final List<Color> backdrop;

  /// What a raised card's shadow is tinted with.
  final Color shadowTint;

  /// The direction's gradient as a paintable shader, top-left to
  /// bottom-right as the prototype drew it.
  LinearGradient get linearGradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: gradient,
      );

  /// The wordmark's gradient, left to right along the name.
  LinearGradient get wordmarkGradient =>
      LinearGradient(colors: wordmark);

  /// Every pairing this extension can put on screen. The contrast test
  /// iterates exactly this, for the same reason [ColourTokens] keeps its
  /// own list: a colour added without its pairing would go unchecked.
  List<({String name, Color foreground, Color background, bool large})>
      get verifiablePairings => <({
            String name,
            Color foreground,
            Color background,
            bool large
          })>[
        for (int i = 0; i < gradient.length; i++) ...<({
          String name,
          Color foreground,
          Color background,
          bool large
        })>[
          (
            name: 'onGradient/gradient[$i]',
            foreground: onGradient,
            background: gradient[i],
            large: false,
          ),
          (
            name: 'onGradient/onGradientSoft over gradient[$i]',
            foreground: onGradient,
            background: Color.alphaBlend(onGradientSoft, gradient[i]),
            large: false,
          ),
        ],
        (name: 'fresh', foreground: fresh.ink, background: fresh.background, large: false),
        (name: 'updated', foreground: updated.ink, background: updated.background, large: false),
        (name: 'ranked', foreground: ranked.ink, background: ranked.background, large: false),
      ];

  @override
  BrandTokens copyWith({
    List<Color>? gradient,
    List<Color>? wordmark,
    Color? onGradient,
    Color? onGradientSoft,
    TagColours? fresh,
    TagColours? updated,
    TagColours? ranked,
    List<Color>? backdrop,
    Color? shadowTint,
  }) =>
      BrandTokens(
        gradient: gradient ?? this.gradient,
        wordmark: wordmark ?? this.wordmark,
        onGradient: onGradient ?? this.onGradient,
        onGradientSoft: onGradientSoft ?? this.onGradientSoft,
        fresh: fresh ?? this.fresh,
        updated: updated ?? this.updated,
        ranked: ranked ?? this.ranked,
        backdrop: backdrop ?? this.backdrop,
        shadowTint: shadowTint ?? this.shadowTint,
      );

  @override
  BrandTokens lerp(ThemeExtension<BrandTokens>? other, double t) {
    if (other is! BrandTokens) {
      return this;
    }
    List<Color> mixAll(List<Color> a, List<Color> b) => a.length == b.length
        ? <Color>[for (int i = 0; i < a.length; i++) Color.lerp(a[i], b[i], t)!]
        : (t < 0.5 ? a : b);
    return BrandTokens(
      gradient: mixAll(gradient, other.gradient),
      wordmark: mixAll(wordmark, other.wordmark),
      onGradient: Color.lerp(onGradient, other.onGradient, t)!,
      onGradientSoft: Color.lerp(onGradientSoft, other.onGradientSoft, t)!,
      fresh: fresh.lerp(other.fresh, t),
      updated: updated.lerp(other.updated, t),
      ranked: ranked.lerp(other.ranked, t),
      backdrop: mixAll(backdrop, other.backdrop),
      shadowTint: Color.lerp(shadowTint, other.shadowTint, t)!,
    );
  }
}
