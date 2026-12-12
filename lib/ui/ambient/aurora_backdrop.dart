/// The Aurora backdrop: soft fields of colour from the featured cover,
/// behind a screen's content (feature 004, research R4,
/// contracts/aurora-treatment.md, Painting).
///
/// Painted, not blurred. Three radial gradients cost a few fills a frame;
/// a backdrop blur costs a full-screen pass every frame something scrolls
/// over it, which a low-end phone cannot afford (Principle IV). It sits in
/// its own repaint boundary behind the scrolling content and never moves
/// with it, so scrolling repaints the content and not the light.
///
/// It never animates while idle. It changes only when the decision does,
/// by crossfading, and with reduced motion it simply changes.
library;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:manga_reader/design/ambient/ambient_palette.dart';
import 'package:manga_reader/design/motion/motion.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/design/tokens/composition_tokens.dart';
import 'package:manga_reader/ui/ambient/providers.dart';
import 'package:manga_reader/ui/settings/providers.dart';

/// Draws [colours] behind [child]. Paints nothing when there are none or
/// when the effective strength is zero: the ground shows as it always has.
class AuroraBackdrop extends StatelessWidget {
  const AuroraBackdrop({
    required this.colours,
    required this.child,
    this.enabled = true,
    super.key,
  });

  /// In painting order, as the gate checked them.
  final List<Color> colours;

  /// The user's switch. The treatment's own strength is the other factor.
  final bool enabled;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final CompositionTokens c = context.tokens.composition;
    final double strength = enabled ? c.auroraStrength : 0;
    final bool paints = strength > 0 && colours.isNotEmpty;
    return Stack(
      fit: StackFit.passthrough,
      children: <Widget>[
        Positioned.fill(
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: RepaintBoundary(
                child: Crossfade(
                  identity: paints
                      ? Object.hashAll(<Object>[...colours, strength])
                      : 'none',
                  child: paints
                      ? CustomPaint(
                          painter: AuroraPainter(
                            colours: colours,
                            fields: c.auroraFields,
                            opacity: c.auroraPeakOpacity * strength,
                          ),
                        )
                      : const SizedBox.expand(),
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// The backdrop for whatever the ambient decision currently follows: the
/// featured title on Browse, the title itself on its page.
class AmbientAurora extends ConsumerWidget {
  const AmbientAurora({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AmbientDecision? decision = ref
        .watch(ambientPaletteProvider(Theme.of(context).brightness))
        .value;
    return AuroraBackdrop(
      colours: decision?.auroraColours ?? const <Color>[],
      enabled: ref.watch(auroraEnabledProvider).value ?? true,
      child: child,
    );
  }
}

class AuroraPainter extends CustomPainter {
  const AuroraPainter({
    required this.colours,
    required this.fields,
    required this.opacity,
  });

  final List<Color> colours;
  final List<AuroraField> fields;

  /// The peak, already scaled by the strength. Never more than the token
  /// the gate was run at.
  final double opacity;

  /// How many times any Aurora has been painted. Debug builds only: it is
  /// how a test tells that scrolling did not repaint the light.
  static int debugPaintCount = 0;

  @override
  void paint(Canvas canvas, Size size) {
    assert(() {
      debugPaintCount++;
      return true;
    }());
    final Rect area = Offset.zero & size;
    final int count =
        colours.length < fields.length ? colours.length : fields.length;
    for (int i = 0; i < count; i++) {
      final AuroraField f = fields[i];
      // Fractions of the width throughout, so a field is round on any
      // aspect ratio and a tall screen gets more of the same light rather
      // than stretched light.
      final Offset centre =
          Offset(f.centreX * size.width, f.centreY * size.width);
      final Color colour = colours[i];
      canvas.drawRect(
        area,
        Paint()
          ..shader = ui.Gradient.radial(
            centre,
            f.radius * size.width,
            <Color>[
              colour.withValues(alpha: opacity),
              colour.withValues(alpha: 0),
            ],
          ),
      );
    }
  }

  @override
  bool shouldRepaint(AuroraPainter old) =>
      old.opacity != opacity ||
      !_same(old.colours, colours) ||
      !_same(old.fields, fields);

  static bool _same<T>(List<T> a, List<T> b) {
    if (a.length != b.length) {
      return false;
    }
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) {
        return false;
      }
    }
    return true;
  }
}
