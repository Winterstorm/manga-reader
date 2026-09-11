/// The active source's declared filters, and nothing else (FR-006c).
///
/// This widget has no idea what filters exist in the world. It is handed a
/// list of [FilterDefinition] by whichever source is active and renders
/// exactly that, which is what makes the requirement structurally true
/// rather than a promise: there is no hardcoded filter here to leak into a
/// source that does not support it.
library;

import 'package:flutter/material.dart';
import 'package:manga_reader/design/theme/app_theme.dart';
import 'package:manga_reader/domain/model/search_filter.dart';

class FilterBar extends StatelessWidget {
  const FilterBar({
    required this.definitions,
    required this.values,
    required this.onChanged,
    super.key,
  });

  final List<FilterDefinition> definitions;
  final List<FilterValue> values;

  /// A null value clears the filter.
  final void Function(String key, Object? value) onChanged;

  Object? _valueOf(String key) {
    for (final FilterValue v in values) {
      if (v.key == key) {
        return v.value;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    if (definitions.isEmpty) {
      // A source that declares no filters gets no filter row, rather than
      // an empty one explaining its own absence.
      return const SizedBox.shrink();
    }

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: t.spacing.gutter),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          for (final FilterDefinition definition in definitions) ...<Widget>[
            _Filter(
              definition: definition,
              value: _valueOf(definition.key),
              onChanged: (Object? v) => onChanged(definition.key, v),
            ),
            SizedBox(height: t.spacing.snug),
          ],
        ],
      ),
    );
  }
}

class _Filter extends StatelessWidget {
  const _Filter({
    required this.definition,
    required this.value,
    required this.onChanged,
  });

  final FilterDefinition definition;
  final Object? value;
  final void Function(Object?) onChanged;

  /// A toggle is its own label — the chip says "Translated only" and
  /// either is on or is not. Heading it with the same words twice is what
  /// the first version did, and it read like a bug because it was one.
  bool get _labelled => definition.kind != FilterKind.toggle;

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (_labelled) ...<Widget>[
          Text(
            definition.label,
            style: t.type.label.copyWith(color: t.colour.onSurfaceMuted),
          ),
          SizedBox(height: t.spacing.tight),
        ],
        switch (definition.kind) {
          FilterKind.toggle => Align(
              alignment: Alignment.centerLeft,
              child: FilterChoice(
                label: definition.label,
                selected: value == true,
                onPressed: () => onChanged(value == true ? null : true),
              ),
            ),
          FilterKind.select => _options(
              t,
              selected: (String option) => value == option,
              onPressed: (String option) =>
                  onChanged(value == option ? null : option),
            ),
          FilterKind.multiSelect => _options(
              t,
              selected: (String option) => _chosen.contains(option),
              onPressed: (String option) {
                final Set<String> next = Set<String>.of(_chosen);
                if (!next.remove(option)) {
                  next.add(option);
                }
                onChanged(next.isEmpty ? null : next.toList(growable: false));
              },
            ),
          FilterKind.text => _TextFilter(
              initial: value is String ? value! as String : '',
              onChanged: (String text) =>
                  onChanged(text.isEmpty ? null : text),
            ),
        },
      ],
    );
  }

  Set<String> get _chosen => switch (value) {
        final List<Object?> list => list.whereType<String>().toSet(),
        final String single => <String>{single},
        _ => const <String>{},
      };

  Widget _options(
    Tokens t, {
    required bool Function(String) selected,
    required void Function(String) onPressed,
  }) =>
      Wrap(
        spacing: t.spacing.snug,
        runSpacing: t.spacing.tight,
        children: <Widget>[
          for (final String option in definition.options)
            FilterChoice(
              label: option,
              selected: selected(option),
              onPressed: () => onPressed(option),
            ),
        ],
      );
}

/// One choice. Shares its shape with the recovery-action chip so a filter
/// and an action read as the same kind of control.
class FilterChoice extends StatelessWidget {
  const FilterChoice({
    required this.label,
    required this.selected,
    required this.onPressed,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    return Semantics(
      selected: selected,
      button: true,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: t.density.minimumTarget),
        child: Material(
          color: selected ? t.colour.accent : t.colour.surfaceRaised,
          borderRadius: BorderRadius.circular(t.radius.pill),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(t.radius.pill),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: t.spacing.base,
                vertical: t.spacing.snug,
              ),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  style: t.type.label.copyWith(
                    color: selected ? t.colour.onAccent : t.colour.onSurface,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TextFilter extends StatefulWidget {
  const _TextFilter({required this.initial, required this.onChanged});

  final String initial;
  final void Function(String) onChanged;

  @override
  State<_TextFilter> createState() => _TextFilterState();
}

class _TextFilterState extends State<_TextFilter> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Tokens t = context.tokens;
    return TextField(
      controller: _controller,
      onChanged: widget.onChanged,
      style: t.type.body.copyWith(color: t.colour.onSurface),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: t.colour.surface,
        contentPadding: EdgeInsets.symmetric(
          horizontal: t.spacing.base,
          vertical: t.spacing.snug,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(t.radius.soft),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
