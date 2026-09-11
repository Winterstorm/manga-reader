import 'package:meta/meta.dart';

import 'identifiers.dart';

/// An ordered unit of a title.
///
/// Almost every field here is nullable on purpose. Sources lie: chapter
/// numbers repeat, skip, or are absent entirely, and dates arrive in formats
/// nobody agreed to. Modelling that as optional is honest; modelling it as
/// required would push the lie into a parser that has to invent something.
@immutable
class Chapter {
  const Chapter({
    required this.id,
    this.number,
    this.name,
    this.publishedAt,
    this.scanlator,
    this.language,
  });

  final ChapterId id;
  final double? number;
  final String? name;
  final DateTime? publishedAt;
  final String? scanlator;
  final String? language;
}
