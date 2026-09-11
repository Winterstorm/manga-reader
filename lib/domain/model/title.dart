import 'package:meta/meta.dart';

import 'identifiers.dart';

enum PublicationStatus { ongoing, completed, hiatus, cancelled, unknown }

/// A work offered by a source. Transient: returned by a call, never persisted
/// in this shape.
@immutable
class Title {
  const Title({
    required this.id,
    required this.name,
    this.coverRef,
    this.description,
    this.authors = const <String>[],
    this.tags = const <String>[],
    this.status = PublicationStatus.unknown,
  });

  final TitleId id;
  final String name;

  /// A reference the image layer can fetch, not image bytes.
  final String? coverRef;
  final String? description;
  final List<String> authors;
  final List<String> tags;
  final PublicationStatus status;
}
