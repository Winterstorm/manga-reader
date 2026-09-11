/// The featured title at the top of the browse surface.
///
/// Named `HeroPanel` rather than `Hero` because Flutter's `Hero` is the
/// shared-element transition widget, and this will be wrapped in one in
/// User Story 2. Two things called Hero in one file is how a transition
/// ends up flying the wrong element.
///
/// It is also the ambient source when nothing is focused (FR-005): the
/// room takes its light from whatever the shelf is offering first.
library;

import 'package:flutter/material.dart' hide Title;
import 'package:manga_reader/data/http/host_http_client.dart';
import 'package:manga_reader/design/motion/motion.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/ui/image/cover_image.dart';

class HeroPanel extends StatelessWidget {
  const HeroPanel({
    required this.client,
    required this.title,
    this.heroTag,
    this.onOpen,
    this.imageOverride,
    super.key,
  });

  final HostHttpClient client;
  final Title title;

  /// Scoped by placement like every other cover: this same title is very
  /// likely also the first tile of the shelf below.
  final String? heroTag;

  final VoidCallback? onOpen;

  /// Test seam, as on CoverImage.
  final ImageProvider<Object>? imageOverride;

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    final double available = MediaQuery.sizeOf(context).width;
    return available >= _wideBreakpoint
        ? _wide(context, t)
        : _fullBleed(context, t, available);
  }

  /// Touch, at arm's length: the artwork is the panel.
  ///
  /// The first version put a small portrait cover on the left of a phone
  /// and stacked the text under it, which left more than half the width
  /// empty and read as a detail screen pasted onto browse. A storefront
  /// hero has to be the biggest thing on the screen or it is not a hero.
  ///
  /// The text sits on a scrim that reaches full ground opacity before the
  /// first baseline, so the type is on the same substrate as everywhere
  /// else and its contrast is the palette's, not the artwork's.
  Widget _fullBleed(BuildContext context, Tokens t, double width) {
    final double height = width / _bleedAspect;
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          SharedElement(
            tag: heroTag,
            child: CoverImage(
              client: client,
              source: title.id.source,
              url: title.coverRef,
              title: title.name,
              width: width,
              height: height,
              // Covers put the subject high; a centred crop decapitates it.
              alignment: Alignment.topCenter,
              rounded: false,
              imageOverride: imageOverride,
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  t.colour.ground.withValues(alpha: 0),
                  t.colour.ground.withValues(alpha: _scrimMid),
                  t.colour.ground,
                ],
                stops: const <double>[_scrimStart, _scrimKnee, 1],
              ),
            ),
          ),
          Positioned(
            left: t.spacing.gutter,
            right: t.spacing.gutter,
            bottom: t.spacing.base,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  title.name,
                  style: t.type.display.copyWith(color: t.colour.onGround),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (title.tags.isNotEmpty) ...<Widget>[
                  SizedBox(height: t.spacing.snug),
                  _tags(t),
                ],
                SizedBox(height: t.spacing.base),
                _OpenButton(onPressed: onOpen),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Pointer and gamepad, where there is width to spend: the cover keeps
  /// its own shape and the text gets a column of its own.
  Widget _wide(BuildContext context, Tokens t) {
    final double coverWidth = t.density.tileWidth * _wideCoverFactor;
    return Padding(
      padding: EdgeInsets.all(t.spacing.gutter),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SharedElement(
            tag: heroTag,
            child: CoverImage(
              client: client,
              source: title.id.source,
              url: title.coverRef,
              title: title.name,
              width: coverWidth,
              height: coverWidth / t.density.tileAspect,
              imageOverride: imageOverride,
            ),
          ),
          SizedBox(width: t.spacing.roomy),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  title.name,
                  style: t.type.display.copyWith(color: t.colour.onGround),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (title.tags.isNotEmpty) ...<Widget>[
                  SizedBox(height: t.spacing.snug),
                  _tags(t),
                ],
                if (title.description != null) ...<Widget>[
                  SizedBox(height: t.spacing.snug),
                  Text(
                    title.description!,
                    style: t.type.body.copyWith(color: t.colour.onSurfaceMuted),
                    maxLines: _descriptionLines,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                SizedBox(height: t.spacing.base),
                _OpenButton(onPressed: onOpen),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tags(Tokens t) => Wrap(
        spacing: t.spacing.snug,
        runSpacing: t.spacing.tight,
        children: <Widget>[
          for (final String tag in title.tags.take(_maxTags))
            _Tag(label: tag),
        ],
      );

  static const double _wideBreakpoint = 700;
  static const int _maxTags = 4;
  static const int _descriptionLines = 4;
  static const double _wideCoverFactor = 1.6;

  /// Wider than a cover and narrower than a banner: enough artwork to be
  /// the subject, short enough that a shelf is on screen beneath it. At
  /// 1.15 a 393dp phone spends 342dp on the hero and still shows a shelf.
  static const double _bleedAspect = 1.15;
  static const double _scrimStart = 0.3;
  static const double _scrimKnee = 0.62;
  static const double _scrimMid = 0.72;
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: t.spacing.snug,
        vertical: t.spacing.tight,
      ),
      decoration: BoxDecoration(
        color: t.colour.surfaceRaised,
        borderRadius: BorderRadius.circular(t.radius.pill),
      ),
      child: Text(
        label,
        style: t.type.label.copyWith(color: t.colour.onSurfaceMuted),
      ),
    );
  }
}

class _OpenButton extends StatelessWidget {
  const _OpenButton({this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: t.density.minimumTarget),
      child: Material(
        color: t.colour.accent,
        borderRadius: BorderRadius.circular(t.radius.pill),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(t.radius.pill),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: t.spacing.roomy,
              vertical: t.spacing.snug,
            ),
            child: Center(
              widthFactor: 1,
              child: Text(
                'Open',
                style: t.type.titleSmall.copyWith(color: t.colour.onAccent),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
