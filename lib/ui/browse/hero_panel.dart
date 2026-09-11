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
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/domain/model/title.dart';
import 'package:manga_reader/ui/image/cover_image.dart';

class HeroPanel extends StatelessWidget {
  const HeroPanel({
    required this.client,
    required this.title,
    this.onOpen,
    this.imageOverride,
    super.key,
  });

  final HostHttpClient client;
  final Title title;
  final VoidCallback? onOpen;

  /// Test seam, as on CoverImage.
  final ImageProvider<Object>? imageOverride;

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    final bool wide = MediaQuery.sizeOf(context).width >= _wideBreakpoint;
    final double coverWidth = t.density.tileWidth * (wide ? 1.6 : 1.2);

    final Widget cover = CoverImage(
      client: client,
      source: title.id.source,
      url: title.coverRef,
      title: title.name,
      width: coverWidth,
      height: coverWidth / t.density.tileAspect,
      imageOverride: imageOverride,
    );

    final Widget detail = Column(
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
          Wrap(
            spacing: t.spacing.snug,
            runSpacing: t.spacing.tight,
            children: <Widget>[
              for (final String tag in title.tags.take(_maxTags))
                _Tag(label: tag),
            ],
          ),
        ],
        if (title.description != null) ...<Widget>[
          SizedBox(height: t.spacing.snug),
          Text(
            title.description!,
            style: t.type.body.copyWith(color: t.colour.onSurfaceMuted),
            maxLines: wide ? 4 : 3,
            overflow: TextOverflow.ellipsis,
          ),
        ],
        SizedBox(height: t.spacing.base),
        _OpenButton(onPressed: onOpen),
      ],
    );

    return Padding(
      padding: EdgeInsets.all(t.spacing.gutter),
      child: wide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                cover,
                SizedBox(width: t.spacing.roomy),
                Expanded(child: detail),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                cover,
                SizedBox(height: t.spacing.base),
                detail,
              ],
            ),
    );
  }

  static const double _wideBreakpoint = 700;
  static const int _maxTags = 4;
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
