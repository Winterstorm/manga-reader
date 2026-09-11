/// Turning MangaDex's wire format into domain types.
///
/// Isolated from the source itself so that replacing the fixtures with real
/// captures, or absorbing an upstream field rename, touches this file and
/// nothing else.
///
/// Every mapper here is defensive in the same way: a field that is missing
/// or the wrong type produces null or an omission, never an exception and
/// never an invented value. The source is allowed to be wrong; the app is
/// not allowed to crash or to lie about what it was told (FR-023).
library;

import '../../../../domain/model/chapter.dart';
import '../../../../domain/model/identifiers.dart';
import '../../../../domain/model/page_reference.dart';
import '../../../../domain/model/title.dart';

class MangaDexMapper {
  const MangaDexMapper(this.sourceId);

  final SourceId sourceId;

  static const String coverBase = 'https://uploads.mangadex.org/covers';

  /// MangaDex returns localised maps like `{"en": "..."}`. English first,
  /// then whatever exists, because showing something beats showing nothing.
  static String? _localised(Object? value) {
    if (value is! Map<Object?, Object?>) {
      return null;
    }
    final Object? english = value['en'];
    if (english is String && english.isNotEmpty) {
      return english;
    }
    for (final Object? v in value.values) {
      if (v is String && v.isNotEmpty) {
        return v;
      }
    }
    return null;
  }

  static List<Map<String, Object?>> _entities(Object? json) {
    if (json is! Map<Object?, Object?>) {
      return const <Map<String, Object?>>[];
    }
    final Object? data = json['data'];
    if (data is! List<Object?>) {
      return const <Map<String, Object?>>[];
    }
    return data.whereType<Map<Object?, Object?>>().map(_asMap).toList();
  }

  static Map<String, Object?> _asMap(Map<Object?, Object?> raw) =>
      raw.map((Object? k, Object? v) => MapEntry<String, Object?>('$k', v));

  Title? title(Map<String, Object?> entity) {
    final Object? id = entity['id'];
    if (id is! String || id.isEmpty) {
      return null; // An entity with no identifier is unusable, not a Title.
    }
    final Object? attrsRaw = entity['attributes'];
    final Map<String, Object?> attrs = attrsRaw is Map<Object?, Object?>
        ? _asMap(attrsRaw)
        : const <String, Object?>{};

    final String? name = _localised(attrs['title']);
    if (name == null) {
      return null;
    }

    return Title(
      id: TitleId(sourceId, id),
      name: name,
      coverRef: _coverUrl(id, entity),
      description: _localised(attrs['description']),
      authors: _relationshipNames(entity, <String>{'author', 'artist'}),
      tags: _tags(attrs['tags']),
      status: _status(attrs['status']),
    );
  }

  List<Title> titles(Object? json) => _entities(json)
      .map(title)
      .whereType<Title>()
      .toList(growable: false);

  /// Total is what the app needs to know whether another page exists.
  static int totalOf(Object? json) {
    if (json is! Map<Object?, Object?>) {
      return 0;
    }
    final Object? total = json['total'];
    return total is int ? total : 0;
  }

  String? _coverUrl(String mangaId, Map<String, Object?> entity) {
    final Object? rels = entity['relationships'];
    if (rels is! List<Object?>) {
      return null;
    }
    for (final Object? rel in rels) {
      if (rel is! Map<Object?, Object?>) {
        continue;
      }
      final Map<String, Object?> r = _asMap(rel);
      if (r['type'] != 'cover_art') {
        continue;
      }
      final Object? attrs = r['attributes'];
      if (attrs is! Map<Object?, Object?>) {
        continue;
      }
      final Object? fileName = _asMap(attrs)['fileName'];
      if (fileName is String && fileName.isNotEmpty) {
        return '$coverBase/$mangaId/$fileName';
      }
    }
    return null;
  }

  List<String> _relationshipNames(
    Map<String, Object?> entity,
    Set<String> types,
  ) {
    final Object? rels = entity['relationships'];
    if (rels is! List<Object?>) {
      return const <String>[];
    }
    final List<String> names = <String>[];
    for (final Object? rel in rels) {
      if (rel is! Map<Object?, Object?>) {
        continue;
      }
      final Map<String, Object?> r = _asMap(rel);
      if (!types.contains(r['type'])) {
        continue;
      }
      final Object? attrs = r['attributes'];
      if (attrs is Map<Object?, Object?>) {
        final Object? name = _asMap(attrs)['name'];
        if (name is String && name.isNotEmpty && !names.contains(name)) {
          names.add(name);
        }
      }
    }
    return names;
  }

  static List<String> _tags(Object? raw) {
    if (raw is! List<Object?>) {
      return const <String>[];
    }
    final List<String> tags = <String>[];
    for (final Object? tag in raw) {
      if (tag is! Map<Object?, Object?>) {
        continue;
      }
      final Object? attrs = _asMap(tag)['attributes'];
      if (attrs is Map<Object?, Object?>) {
        final String? name = _localised(_asMap(attrs)['name']);
        if (name != null) {
          tags.add(name);
        }
      }
    }
    return tags;
  }

  static PublicationStatus _status(Object? raw) => switch (raw) {
        'ongoing' => PublicationStatus.ongoing,
        'completed' => PublicationStatus.completed,
        'hiatus' => PublicationStatus.hiatus,
        'cancelled' => PublicationStatus.cancelled,
        _ => PublicationStatus.unknown,
      };

  List<Chapter> chapters(Object? json, TitleId titleId) {
    final List<Chapter> out = <Chapter>[];
    for (final Map<String, Object?> entity in _entities(json)) {
      final Object? id = entity['id'];
      if (id is! String || id.isEmpty) {
        continue;
      }
      final Object? attrsRaw = entity['attributes'];
      final Map<String, Object?> attrs = attrsRaw is Map<Object?, Object?>
          ? _asMap(attrsRaw)
          : const <String, Object?>{};
      out.add(
        Chapter(
          id: ChapterId(titleId, id),
          // A chapter with no number is normal — one-shots, extras,
          // specials. Absent stays absent (T011a).
          number: double.tryParse('${attrs['chapter'] ?? ''}'),
          name: attrs['title'] is String && (attrs['title']! as String).isNotEmpty
              ? attrs['title']! as String
              : null,
          // An unparseable date becomes null rather than an invented one.
          publishedAt: DateTime.tryParse('${attrs['publishAt'] ?? ''}'),
          scanlator: _relationshipNames(entity, <String>{'scanlation_group'})
              .firstOrNull,
          language: attrs['translatedLanguage'] as String?,
        ),
      );
    }
    return out;
  }

  /// `<baseUrl>/data/<hash>/<filename>`, the documented image URL format.
  List<PageReference> pages(Object? json) {
    if (json is! Map<Object?, Object?>) {
      return const <PageReference>[];
    }
    final Map<String, Object?> root = _asMap(json);
    final Object? baseUrl = root['baseUrl'];
    final Object? chapterRaw = root['chapter'];
    if (baseUrl is! String || chapterRaw is! Map<Object?, Object?>) {
      return const <PageReference>[];
    }
    final Map<String, Object?> chapter = _asMap(chapterRaw);
    final Object? hash = chapter['hash'];
    final Object? data = chapter['data'];
    if (hash is! String || data is! List<Object?>) {
      return const <PageReference>[];
    }
    final List<String> files = data.whereType<String>().toList();
    return List<PageReference>.generate(
      files.length,
      (int i) => PageReference(
        index: i,
        imageUrl: '$baseUrl/data/$hash/${files[i]}',
        // MangaDex serves images from its network without a referer
        // requirement, but the field exists so sources that need one are
        // not a special case (FR-006).
        requestHeaders: const <String, String>{},
      ),
      growable: false,
    );
  }
}
