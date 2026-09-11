/// The pieces every settings surface is made of.
///
/// Kept together so the six screens look like one screen rather than
/// six, and so a row, a switch and a heading are decided once.
library;

import 'package:flutter/material.dart';
import 'package:manga_reader/design/focus/pressable.dart';
import 'package:manga_reader/design/theme/app_theme.dart';

/// A settings screen: one title, one back, one scrolling body.
class SettingsPage extends StatelessWidget {
  const SettingsPage({required this.title, required this.children, super.key});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    return Scaffold(
      backgroundColor: t.colour.ground,
      appBar: AppBar(
        backgroundColor: t.colour.ground,
        foregroundColor: t.colour.onGround,
        title: Text(title, style: t.type.titleLarge),
      ),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.symmetric(vertical: t.spacing.base),
          children: children,
        ),
      ),
    );
  }
}

/// A row that goes somewhere, or does something.
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    return Pressable(
      onPressed: onTap,
      semanticLabel: subtitle == null ? title : '$title. $subtitle',
      radius: t.radius.sharp,
      builder: (BuildContext context, bool highlighted) => DecoratedBox(
        decoration: BoxDecoration(
          color: highlighted ? t.colour.surface : null,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: t.spacing.gutter,
            vertical: t.spacing.snug,
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      title,
                      style: t.type.body.copyWith(color: t.colour.onSurface),
                    ),
                    if (subtitle != null) ...<Widget>[
                      SizedBox(height: t.spacing.tight),
                      Text(
                        subtitle!,
                        style: t.type.label
                            .copyWith(color: t.colour.onSurfaceMuted),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...<Widget>[
                SizedBox(width: t.spacing.base),
                // Excluded: the row already carries the name, and the
                // control's own state is announced by the row's label.
                ExcludeSemantics(child: trailing!),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A row that is a switch. The whole row is the control, because a
/// switch alone is a small target beside a large label that does
/// nothing when tapped.
class SettingsSwitch extends StatelessWidget {
  const SettingsSwitch({
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    super.key,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    return Semantics(
      toggled: value,
      child: SettingsRow(
        title: title,
        subtitle: subtitle,
        onTap: onChanged == null ? null : () => onChanged!(!value),
        trailing: Switch(
          value: value,
          onChanged: onChanged,
          activeThumbColor: t.colour.accent,
        ),
      ),
    );
  }
}

class SettingsHeading extends StatelessWidget {
  const SettingsHeading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        t.spacing.gutter,
        t.spacing.base,
        t.spacing.gutter,
        t.spacing.snug,
      ),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: t.type.label.copyWith(color: t.colour.onSurfaceMuted),
        ),
      ),
    );
  }
}

/// A sentence that explains rather than a row that acts.
class SettingsNote extends StatelessWidget {
  const SettingsNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: t.spacing.gutter,
        vertical: t.spacing.snug,
      ),
      child: Text(
        text,
        style: t.type.label.copyWith(color: t.colour.onSurfaceMuted),
      ),
    );
  }
}
