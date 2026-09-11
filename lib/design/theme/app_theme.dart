/// Assembling the token families into a theme, and reaching them from a
/// widget.
///
/// The palette values here are the only literal colours in the project
/// outside a test. Everywhere else asks for a role.
library;

import 'package:flutter/material.dart';

import '../tokens/colour_tokens.dart';
import '../tokens/density_tokens.dart';
import '../tokens/layout_tokens.dart';
import '../tokens/motion_tokens.dart';
import '../tokens/type_tokens.dart';
import 'treatments.dart';

/// Everything a widget can ask for, resolved in one place.
@immutable
class Tokens {
  const Tokens({
    required this.colour,
    required this.type,
    required this.spacing,
    required this.radius,
    required this.elevation,
    required this.motion,
    required this.density,
  });

  final ColourTokens colour;
  final TypeTokens type;
  final SpacingTokens spacing;
  final RadiusTokens radius;
  final ElevationTokens elevation;
  final MotionTokens motion;
  final DensityTokens density;
}

extension TokenAccess on BuildContext {
  /// Resolves the whole token set, already interpolated if a theme
  /// transition is in flight. A widget never reaches for one extension by
  /// type, and never holds tokens across a build: the palette can change
  /// between frames, which is the entire point of ambient theming.
  Tokens get tokens {
    final ThemeData theme = Theme.of(this);
    return Tokens(
      colour: theme.extension<ColourTokens>()!,
      type: theme.extension<TypeTokens>()!,
      spacing: theme.extension<SpacingTokens>()!,
      radius: theme.extension<RadiusTokens>()!,
      elevation: theme.extension<ElevationTokens>()!,
      motion: theme.extension<MotionTokens>()!,
      density: theme.extension<DensityTokens>()!,
    );
  }
}

abstract final class AppTheme {
  // Dark first: manga is read as images on a surface, and a bright frame
  // around a dark page is a worse frame for it.
  static const ColourTokens _darkColours = ColourTokens(
    ground: Color(0xFF17161C),
    surface: Color(0xFF201F28),
    surfaceRaised: Color(0xFF2A2833),
    surfaceSunken: Color(0xFF121117),
    onGround: Color(0xFFF4F3F7),
    onSurface: Color(0xFFF4F3F7),
    onSurfaceMuted: Color(0xFFA9A6B5),
    accent: Color(0xFFB9A4FF),
    onAccent: Color(0xFF1B1526),
    focus: Color(0xFF8FE3D8),
    outline: Color(0xFF35323F),
    // Raised from 0xFF55505F, which measured 2.10:1 against the surface
    // and failed the floor the moment the check existed. The palette
    // changed, not the floor.
    outlineStrong: Color(0xFF7A7490),
    danger: Color(0xFFFFA69B),
    onDanger: Color(0xFF2B1512),
  );

  static const ColourTokens _lightColours = ColourTokens(
    ground: Color(0xFFF7F6FA),
    surface: Color(0xFFFFFFFF),
    surfaceRaised: Color(0xFFFFFFFF),
    surfaceSunken: Color(0xFFEDEBF2),
    onGround: Color(0xFF1A1820),
    onSurface: Color(0xFF1A1820),
    onSurfaceMuted: Color(0xFF56525F),
    accent: Color(0xFF4B2FA8),
    onAccent: Color(0xFFFFFFFF),
    focus: Color(0xFF0F5F58),
    outline: Color(0xFFD7D3E0),
    outlineStrong: Color(0xFF8C8697),
    danger: Color(0xFF8C1D12),
    onDanger: Color(0xFFFFFFFF),
  );

  static const TypeTokens _type = TypeTokens(
    display: TextStyle(fontSize: 40, height: 1.06, fontWeight: FontWeight.w700, letterSpacing: -0.8),
    titleLarge: TextStyle(fontSize: 22, height: 1.2, fontWeight: FontWeight.w600, letterSpacing: -0.2),
    titleSmall: TextStyle(fontSize: 15, height: 1.3, fontWeight: FontWeight.w600),
    body: TextStyle(fontSize: 15, height: 1.55),
    bodyMuted: TextStyle(fontSize: 14, height: 1.5),
    label: TextStyle(fontSize: 12, height: 1.3, fontWeight: FontWeight.w600, letterSpacing: 0.4),
    mono: TextStyle(fontSize: 12, height: 1.4, fontFamily: 'monospace'),
  );

  static const SpacingTokens _spacingTouch = SpacingTokens(
    hair: 2, tight: 4, snug: 8, base: 16, roomy: 24, loose: 40, gutter: 16,
  );
  static const SpacingTokens _spacingPointer = SpacingTokens(
    hair: 2, tight: 4, snug: 10, base: 18, roomy: 28, loose: 48, gutter: 40,
  );

  static const RadiusTokens _radius =
      RadiusTokens(sharp: 4, soft: 12, round: 20, pill: 999);

  static const DensityTokens _densityTouch = DensityTokens(
    profile: DensityProfile.touch,
    minimumTarget: 44,
    typeScale: 1,
    tileWidth: 116,
    tileAspect: 0.68,
    focusRingWidth: 2,
    focusRingGap: 3,
  );
  static const DensityTokens _densityPointer = DensityTokens(
    profile: DensityProfile.pointer,
    minimumTarget: 32,
    typeScale: 1,
    tileWidth: 132,
    tileAspect: 0.68,
    focusRingWidth: 2,
    focusRingGap: 3,
  );

  static const MotionTokens _motion = MotionTokens(
    instant: Duration.zero,
    quick: Duration(milliseconds: 120),
    settle: Duration(milliseconds: 220),
    travel: Duration(milliseconds: 360),
    stagger: Duration(milliseconds: 12),
    standard: Curves.easeOutCubic,
    decelerate: Curves.decelerate,
    emphasised: Curves.easeOutQuart,
    amplitude: 1,
  );

  /// The palette before any ambient derivation: what a refused tint falls
  /// back to, and what a derivation is a tint *of*.
  static ColourTokens neutralColours(Brightness brightness) =>
      brightness == Brightness.dark ? _darkColours : _lightColours;

  static ThemeData build({
    required Brightness brightness,
    Treatments treatments = Treatments.ambient,
    DensityProfile density = DensityProfile.touch,
    ColourTokens? ambientOverride,
  }) {
    final bool dark = brightness == Brightness.dark;
    final ColourTokens colours =
        ambientOverride ?? (dark ? _darkColours : _lightColours);
    final DensityTokens densityTokens = density == DensityProfile.pointer
        ? _densityPointer
        : _densityTouch;

    final ElevationTokens elevation = ElevationTokens(
      model: treatments.shadowModel,
      restingBlur: 6,
      raisedBlur: 18,
      liftedBlur: 34,
      shadow: dark ? const Color(0x99000000) : const Color(0x22000000),
    );

    return ThemeData(
      brightness: brightness,
      scaffoldBackgroundColor: colours.ground,
      extensions: <ThemeExtension<dynamic>>[
        colours,
        _type,
        density == DensityProfile.pointer ? _spacingPointer : _spacingTouch,
        _radius.scaled(treatments.radiusScale),
        elevation,
        _motion.copyWith(amplitude: treatments.motionAmplitude),
        densityTokens,
      ],
    );
  }
}
