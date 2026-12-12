/// The room takes its light from whatever is in focus — and travels
/// there rather than snapping (FR-005, T046).
///
/// Rebuilding the theme under a subtree is what makes ambient theming
/// reach every widget without a single one of them knowing it happened:
/// they ask for a colour role, and the role's value changed. The travel
/// costs nothing to write because every token family is a
/// `ThemeExtension` and already knows how to interpolate — which is the
/// reason the tokens were built that way rather than as a plain
/// inherited widget.
///
/// A refused palette is not a failure path here. It resolves to the
/// neutral colours, so a cover that cannot produce a legible tint simply
/// travels the room back to plain.
library;

import 'package:flutter/material.dart' hide Title;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:manga_reader/design/ambient/ambient_palette.dart';
import 'package:manga_reader/design/motion/motion.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/design/tokens/colour_tokens.dart';
import 'package:manga_reader/design/tokens/density_tokens.dart';
import 'package:manga_reader/ui/ambient/providers.dart';
import 'package:manga_reader/ui/browse/providers.dart';

class AmbientScope extends ConsumerStatefulWidget {
  const AmbientScope({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<AmbientScope> createState() => _AmbientScopeState();
}

class _AmbientScopeState extends ConsumerState<AmbientScope> {
  /// Memoised, because building a `ThemeData` is not cheap and this
  /// widget rebuilds on every pointer movement across a shelf.
  ///
  /// Measured rather than assumed: wiring this in without the cache took
  /// browse-to-detail from a 36 ms median to 139 ms, and put the p95 at
  /// 295 ms against a 300 ms budget. The palette object is stable per
  /// decision, so identity is the right comparison and the cheapest one.
  ThemeData? _cached;
  Object? _cachedFor;

  ThemeData _themeFor(
    Brightness brightness,
    DensityProfile density,
    ColourTokens? palette,
  ) {
    final Object key = Object.hash(brightness, density, identityHashCode(palette));
    if (_cached != null && _cachedFor == key) {
      return _cached!;
    }
    _cachedFor = key;
    return _cached = AppTheme.build(
      brightness: brightness,
      treatments: ref.read(appComponentsProvider).treatments,
      density: density,
      ambientOverride: palette,
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData outer = Theme.of(context);
    final Brightness brightness = outer.brightness;
    final DensityTokens density = outer.extension<DensityTokens>()!;

    // The tint at its neutral value — the chosen direction since feature
    // 004's User Story 4 — takes nothing from covers: no derivation is
    // started, so no cover is fetched for it (research R9).
    if (ref.watch(appComponentsProvider).treatments.ambientTint == 0) {
      return MotionTheme(
        data: _themeFor(brightness, density.profile, null),
        child: widget.child,
      );
    }

    final AsyncValue<AmbientDecision> decision =
        ref.watch(ambientPaletteProvider(brightness));

    // While a derivation is in flight the room keeps the light it has.
    // Flashing to neutral and back would make every pointer movement a
    // two-step flicker.
    final ColourTokens? palette = decision.when(
      data: (AmbientDecision d) => d.accepted ? d.palette : null,
      loading: () => outer.extension<ColourTokens>(),
      error: (Object error, StackTrace stack) => null,
    );

    return MotionTheme(
      data: _themeFor(brightness, density.profile, palette),
      child: widget.child,
    );
  }
}
