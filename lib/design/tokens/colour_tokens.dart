/// Colour roles.
///
/// A role says what a colour is *for*, never what it looks like. `accent`
/// means "acting on this is the point of the screen"; it does not mean
/// violet. That is the whole reason the visual direction can change without
/// a screen changing (FR-003a).
library;

import 'package:flutter/material.dart';

@immutable
class ColourTokens extends ThemeExtension<ColourTokens> {
  const ColourTokens({
    required this.ground,
    required this.surface,
    required this.surfaceRaised,
    required this.surfaceSunken,
    required this.onGround,
    required this.onSurface,
    required this.onSurfaceMuted,
    required this.accent,
    required this.onAccent,
    required this.focus,
    required this.outline,
    required this.outlineStrong,
    required this.danger,
    required this.onDanger,
  });

  final Color ground;
  final Color surface;
  final Color surfaceRaised;
  final Color surfaceSunken;

  final Color onGround;
  final Color onSurface;
  final Color onSurfaceMuted;

  final Color accent;
  final Color onAccent;

  /// The focus indicator's colour. It is never the only signal — FR-018
  /// requires focus to differ in shape too — but when it is visible it must
  /// still clear 3:1 against what surrounds it.
  final Color focus;

  final Color outline;
  final Color outlineStrong;
  final Color danger;
  final Color onDanger;

  /// Every pairing that can put a foreground on a background. The contrast
  /// verification iterates exactly this, so adding a role without adding its
  /// pairings leaves it unchecked — which is why the list lives with the
  /// tokens rather than in the test.
  List<({String name, Color foreground, Color background, bool large})>
      get verifiablePairings => <({
            String name,
            Color foreground,
            Color background,
            bool large
          })>[
        (name: 'onGround/ground', foreground: onGround, background: ground, large: false),
        (name: 'onSurface/surface', foreground: onSurface, background: surface, large: false),
        (name: 'onSurface/surfaceRaised', foreground: onSurface, background: surfaceRaised, large: false),
        (name: 'onSurface/surfaceSunken', foreground: onSurface, background: surfaceSunken, large: false),
        (name: 'onSurfaceMuted/surface', foreground: onSurfaceMuted, background: surface, large: false),
        (name: 'onSurfaceMuted/ground', foreground: onSurfaceMuted, background: ground, large: false),
        (name: 'onAccent/accent', foreground: onAccent, background: accent, large: false),
        (name: 'onDanger/danger', foreground: onDanger, background: danger, large: false),
        (name: 'accent/ground', foreground: accent, background: ground, large: true),
        (name: 'accent/surface', foreground: accent, background: surface, large: true),
        (name: 'focus/ground', foreground: focus, background: ground, large: true),
        (name: 'focus/surface', foreground: focus, background: surface, large: true),
        (name: 'outlineStrong/surface', foreground: outlineStrong, background: surface, large: true),
        (name: 'outlineStrong/surfaceRaised', foreground: outlineStrong, background: surfaceRaised, large: true),
        (name: 'onSurfaceMuted/surfaceRaised', foreground: onSurfaceMuted, background: surfaceRaised, large: false),
      ];

  @override
  ColourTokens copyWith({
    Color? ground,
    Color? surface,
    Color? surfaceRaised,
    Color? surfaceSunken,
    Color? onGround,
    Color? onSurface,
    Color? onSurfaceMuted,
    Color? accent,
    Color? onAccent,
    Color? focus,
    Color? outline,
    Color? outlineStrong,
    Color? danger,
    Color? onDanger,
  }) =>
      ColourTokens(
        ground: ground ?? this.ground,
        surface: surface ?? this.surface,
        surfaceRaised: surfaceRaised ?? this.surfaceRaised,
        surfaceSunken: surfaceSunken ?? this.surfaceSunken,
        onGround: onGround ?? this.onGround,
        onSurface: onSurface ?? this.onSurface,
        onSurfaceMuted: onSurfaceMuted ?? this.onSurfaceMuted,
        accent: accent ?? this.accent,
        onAccent: onAccent ?? this.onAccent,
        focus: focus ?? this.focus,
        outline: outline ?? this.outline,
        outlineStrong: outlineStrong ?? this.outlineStrong,
        danger: danger ?? this.danger,
        onDanger: onDanger ?? this.onDanger,
      );

  /// The reason these are ThemeExtensions at all: ambient theming moves the
  /// palette as focus moves, and a palette that jumped between values would
  /// be motion communicating nothing, which Principle V forbids
  /// (research R1).
  @override
  ColourTokens lerp(ThemeExtension<ColourTokens>? other, double t) {
    if (other is! ColourTokens) {
      return this;
    }
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return ColourTokens(
      ground: mix(ground, other.ground),
      surface: mix(surface, other.surface),
      surfaceRaised: mix(surfaceRaised, other.surfaceRaised),
      surfaceSunken: mix(surfaceSunken, other.surfaceSunken),
      onGround: mix(onGround, other.onGround),
      onSurface: mix(onSurface, other.onSurface),
      onSurfaceMuted: mix(onSurfaceMuted, other.onSurfaceMuted),
      accent: mix(accent, other.accent),
      onAccent: mix(onAccent, other.onAccent),
      focus: mix(focus, other.focus),
      outline: mix(outline, other.outline),
      outlineStrong: mix(outlineStrong, other.outlineStrong),
      danger: mix(danger, other.danger),
      onDanger: mix(onDanger, other.onDanger),
    );
  }
}
