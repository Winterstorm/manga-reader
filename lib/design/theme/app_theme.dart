/// Assembling the token families into a theme, and reaching them from a
/// widget.
///
/// The palette values here are the only literal colours in the project
/// outside a test. Everywhere else asks for a role.
library;

import 'package:flutter/material.dart';

import '../tokens/brand_tokens.dart';
import '../tokens/colour_tokens.dart';
import '../tokens/composition_tokens.dart';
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
    required this.composition,
    required this.brand,
  });

  final ColourTokens colour;
  final TypeTokens type;
  final SpacingTokens spacing;
  final RadiusTokens radius;
  final ElevationTokens elevation;
  final MotionTokens motion;
  final DensityTokens density;
  final CompositionTokens composition;
  final BrandTokens brand;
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
      composition: theme.extension<CompositionTokens>()!,
      brand: theme.extension<BrandTokens>()!,
    );
  }
}

abstract final class AppTheme {
  // Dark first: manga is read as images on a surface, and a bright frame
  // around a dark page is a worse frame for it.
  // Aurora UI (feature 004, User Story 4, research R9): deep violet ground,
  // graphite cards — the same look in deep tones, not an inversion.
  // `onSurfaceMuted` is lighter than the prototype's so that it still reads
  // over the backdrop's least favourable point at the peak opacity.
  static const ColourTokens _darkColours = ColourTokens(
    ground: Color(0xFF14111C),
    // Lifted from 0xFF201B2C, which sat 1.11:1 from the ground and read as
    // one flat sheet on a phone; 0xFF262035 separates without glowing.
    surface: Color(0xFF262035),
    surfaceRaised: Color(0xFF30293F),
    surfaceSunken: Color(0xFF100D17),
    onGround: Color(0xFFF3F0FA),
    onSurface: Color(0xFFF3F0FA),
    onSurfaceMuted: Color(0xFFC6BFD8),
    accent: Color(0xFFB9A4FF),
    onAccent: Color(0xFF1B1526),
    focus: Color(0xFF8FE3D8),
    outline: Color(0xFF3B3350),
    // Raised from 0xFF55505F, which measured 2.10:1 against the surface
    // and failed the floor the moment the check existed. The palette
    // changed, not the floor.
    outlineStrong: Color(0xFF7A7490),
    danger: Color(0xFFFFA69B),
    onDanger: Color(0xFF2B1512),
  );

  // Aurora UI: a lavender ground and white cards.
  static const ColourTokens _lightColours = ColourTokens(
    ground: Color(0xFFF3EFFA),
    surface: Color(0xFFFFFFFF),
    surfaceRaised: Color(0xFFFFFFFF),
    surfaceSunken: Color(0xFFF1EDF8),
    onGround: Color(0xFF1D1730),
    onSurface: Color(0xFF1D1730),
    onSurfaceMuted: Color(0xFF544E6B),
    accent: Color(0xFF5B3FD0),
    onAccent: Color(0xFFFFFFFF),
    focus: Color(0xFF0F5F58),
    outline: Color(0xFFE4DEF0),
    outlineStrong: Color(0xFF8C8697),
    danger: Color(0xFF8C1D12),
    onDanger: Color(0xFFFFFFFF),
  );

  /// The direction's own colours (research R9). Every pairing is measured
  /// in `test/unit/brand_contrast_test.dart`; the light theme's tag inks
  /// are darker than the prototype's first draft, which failed 4.5:1.
  static const BrandTokens _darkBrand = BrandTokens(
    gradient: <Color>[Color(0xFF4C35B8), Color(0xFF7432A8), Color(0xFF962F6E)],
    // The fill gradient is too deep to be read as text on the dark ground
    // (2.2:1), so the wordmark takes the same hues, lightened.
    wordmark: <Color>[Color(0xFFB9A4FF), Color(0xFFE59AD8), Color(0xFFFF9FC4)],
    onGradient: Color(0xFFFFFFFF),
    onGradientSoft: Color(0x33140A2E),
    fresh: TagColours(ink: Color(0xFFFF8E6E), background: Color(0xFF3F2B35)),
    updated: TagColours(ink: Color(0xFF5FD3B5), background: Color(0xFF28333E)),
    ranked: TagColours(ink: Color(0xFFCDBDFF), background: Color(0xFF352E4A)),
    backdrop: <Color>[Color(0xFF4A33A8), Color(0xFF7A2F55), Color(0xFF1E5A4E)],
    shadowTint: Color(0x73000000),
  );

  static const BrandTokens _lightBrand = BrandTokens(
    gradient: <Color>[Color(0xFF5B3FD0), Color(0xFF8B3FC8), Color(0xFFB0377F)],
    wordmark: <Color>[Color(0xFF5B3FD0), Color(0xFF8B3FC8), Color(0xFFB0377F)],
    onGradient: Color(0xFFFFFFFF),
    onGradientSoft: Color(0x33140A2E),
    fresh: TagColours(ink: Color(0xFFB23A1A), background: Color(0xFFFFE7DF)),
    updated: TagColours(ink: Color(0xFF0E6E5A), background: Color(0xFFDDF5EE)),
    ranked: TagColours(ink: Color(0xFF4A2FC0), background: Color(0xFFECE6FF)),
    backdrop: <Color>[Color(0xFFC7B5FF), Color(0xFFFFC9B5), Color(0xFFB8EBDD)],
    shadowTint: Color(0x2E6C4CDC),
  );

  static BrandTokens brandFor(Brightness brightness) =>
      brightness == Brightness.dark ? _darkBrand : _lightBrand;

  /// Two faces, both variable, both SIL Open Font Licence.
  ///
  /// **Inter** carries everything a reader spends time in: chapter
  /// rows, descriptions, labels, settings. It was drawn for screens at
  /// small sizes, its numerals and its `I`/`l`/`1` stay distinct, and
  /// it has the Latin, Cyrillic and Greek coverage a catalogue of
  /// scanlations needs.
  ///
  /// **Plus Jakarta Sans** carries the display text and the section
  /// headings, and nothing else — heavy and rounded, the Aurora UI
  /// direction's face (FR-028). A display face used everywhere stops meaning "this
  /// one"; used twice on a screen it is decoration.
  ///
  /// **What is deliberately not bundled: CJK.** A manga catalogue is
  /// full of Japanese, Korean and Chinese titles, and neither face
  /// covers them. Bundling Noto Sans JP, KR and SC would add roughly
  /// twenty megabytes to every install for glyphs both Android and iOS
  /// already ship. So the fallback is the platform's own CJK face,
  /// named explicitly in [_fallback] rather than left to whatever the
  /// engine happens to pick — a fallback nobody chose is a fallback
  /// nobody has looked at.
  ///
  /// Weights come from `fontVariations` because these are variable
  /// fonts: `fontWeight` alone does not move a variable axis. Both are
  /// set, because `fontWeight` is what the CJK fallback matches on.
  static const List<String> _fallback = <String>[
    // Android, and the name iOS also resolves for Japanese.
    'Noto Sans CJK JP',
    'Noto Sans JP',
    'Hiragino Sans',
    'Yu Gothic',
    'Microsoft YaHei',
  ];

  static const String _body = 'Inter';
  static const String _display = 'PlusJakartaSans';

  static TextStyle _style({
    required String family,
    required double size,
    required double height,
    required int weight,
    double? letterSpacing,
  }) =>
      TextStyle(
        fontFamily: family,
        fontFamilyFallback: _fallback,
        fontSize: size,
        height: height,
        fontWeight: FontWeight.values[(weight ~/ 100) - 1],
        fontVariations: <FontVariation>[FontVariation('wght', weight.toDouble())],
        letterSpacing: letterSpacing,
      );

  static final TypeTokens _type = TypeTokens(
    display: _style(
      family: _display,
      size: 40,
      height: 1.06,
      weight: 800,
      letterSpacing: -0.8,
    ),
    titleLarge: _style(
      family: _display,
      size: 22,
      height: 1.2,
      weight: 800,
      letterSpacing: -0.2,
    ),
    titleSmall: _style(family: _body, size: 15, height: 1.3, weight: 600),
    body: _style(family: _body, size: 15, height: 1.55, weight: 400),
    bodyMuted: _style(family: _body, size: 14, height: 1.5, weight: 400),
    label: _style(
      family: _body,
      size: 12,
      height: 1.3,
      weight: 600,
      letterSpacing: 0.4,
    ),
    // Diagnostics only, and therefore not worth a third bundled face:
    // the platform's own monospace is right for a log nobody reads in
    // the course of reading.
    mono: const TextStyle(
      fontSize: 12,
      height: 1.4,
      fontFamily: 'monospace',
      fontFamilyFallback: <String>['Menlo', 'Consolas', 'monospace'],
    ),
  );

  static const SpacingTokens _spacingTouch = SpacingTokens(
    hair: 2, tight: 4, snug: 8, base: 16, roomy: 24, loose: 40, gutter: 16,
  );
  static const SpacingTokens _spacingPointer = SpacingTokens(
    hair: 2, tight: 4, snug: 10, base: 18, roomy: 28, loose: 48, gutter: 40,
  );

  static const RadiusTokens _radius =
      RadiusTokens(sharp: 4, soft: 12, round: 24, pill: 999);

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

  /// The composition tokens before any treatment is applied, for code that
  /// must reason about the backdrop without a context — the Aurora gate.
  static CompositionTokens get composition => _composition;

  static const CompositionTokens _composition = CompositionTokens(
    narrowThreshold: 320,
    wideThreshold: 840,
    contentMaxWidth: 1200,
    tallCoverWidth: 112,
    featuredCoverWidth: 116,
    cellCoverWidth: 52,
    auroraStrength: 1,
    auroraPeakOpacity: 0.7,
    surfaceTranslucency: 0,
    auroraFields: <AuroraField>[
      AuroraField(centreX: 0.1, centreY: 0.05, radius: 0.95),
      AuroraField(centreX: 0.95, centreY: 0.4, radius: 0.85),
      AuroraField(centreX: 0.45, centreY: 1.2, radius: 0.9),
    ],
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
      shadow: brandFor(brightness).shadowTint,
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
        brandFor(brightness),
        _composition.copyWith(
          auroraStrength: treatments.aurora,
          surfaceTranslucency: treatments.translucency,
        ),
      ],
    );
  }
}
