import 'package:meta/meta.dart';

/// What a source says it can filter by, so the app offers only those (FR-003).
enum FilterKind { toggle, select, multiSelect, text }

@immutable
class FilterDefinition {
  const FilterDefinition({
    required this.key,
    required this.kind,
    required this.label,
    this.options = const <String>[],
  });

  final String key;
  final FilterKind kind;
  final String label;
  final List<String> options;
}

/// A filter the user actually set. Values stay untyped at this boundary
/// because the set of kinds is the source's to declare.
@immutable
class FilterValue {
  const FilterValue({required this.key, required this.value});

  final String key;
  final Object value;
}
