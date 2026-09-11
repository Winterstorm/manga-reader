/// Identifiers are typed so that a title id can never be passed where a
/// chapter id belongs. They are source-scoped: the same string from two
/// sources means two different things.
library;

import 'package:meta/meta.dart';

@immutable
class SourceId {
  const SourceId(this.value);

  final String value;

  @override
  bool operator ==(Object other) => other is SourceId && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => value;
}

@immutable
class TitleId {
  const TitleId(this.source, this.value);

  final SourceId source;
  final String value;

  @override
  bool operator ==(Object other) =>
      other is TitleId && other.source == source && other.value == value;

  @override
  int get hashCode => Object.hash(source, value);

  @override
  String toString() => '$source/$value';
}

@immutable
class ChapterId {
  const ChapterId(this.title, this.value);

  final TitleId title;
  final String value;

  @override
  bool operator ==(Object other) =>
      other is ChapterId && other.title == title && other.value == value;

  @override
  int get hashCode => Object.hash(title, value);

  @override
  String toString() => '$title#$value';
}
