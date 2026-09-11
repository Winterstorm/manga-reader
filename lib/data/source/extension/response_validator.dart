/// The choke point where extension output becomes domain data, or does not
/// (FR-023).
///
/// Everything an extension returns arrives here as plain decoded JSON and
/// leaves as typed domain values or as a single typed failure. Nothing gets
/// through partially validated, because a half-accepted listing is how a
/// misbehaving parser poisons a library: the first nine titles look fine and
/// the tenth writes a null where an identifier belongs.
///
/// The rule applied throughout: reject the response, never repair it. An
/// invented default here is a lie the user cannot see and the extension
/// author never learns about.
library;

import '../../../domain/model/chapter.dart';
import '../../../domain/model/identifiers.dart';
import '../../../domain/model/page_reference.dart';
import '../../../domain/model/paged_result.dart';
import '../../../domain/model/source_failure.dart';
import '../../../domain/model/source_result.dart';
import '../../../domain/model/title.dart';

class ResponseValidator {
  const ResponseValidator(this.sourceId);

  final SourceId sourceId;

  SourceResult<PagedResult<Title>> titles(Object? raw) {
    final Map<String, Object?>? root = _object(raw);
    if (root == null) {
      return _reject('the response was not an object');
    }
    final Object? items = root['items'];
    if (items is! List<Object?>) {
      return _reject('items was ${_describe(items)}, expected a list');
    }
    final List<Title> out = <Title>[];
    for (int i = 0; i < items.length; i++) {
      final Map<String, Object?>? entry = _object(items[i]);
      if (entry == null) {
        return _reject('items[$i] was ${_describe(items[i])}');
      }
      final Object? id = entry['titleId'];
      final Object? name = entry['name'];
      if (id is! String || id.isEmpty) {
        return _reject('items[$i].titleId was ${_describe(id)}');
      }
      if (name is! String || name.isEmpty) {
        return _reject('items[$i].name was ${_describe(name)}');
      }
      out.add(
        Title(
          id: TitleId(sourceId, id),
          name: name,
          coverRef: _optionalString(entry['coverRef']),
          description: _optionalString(entry['description']),
          authors: _stringList(entry['authors']),
          tags: _stringList(entry['tags']),
          status: _status(entry['status']),
        ),
      );
    }

    final Object? hasMore = root['hasMore'];
    if (hasMore is! bool) {
      return _reject('hasMore was ${_describe(hasMore)}, expected a boolean');
    }
    final Object? cursor = root['nextCursor'];
    if (hasMore && cursor == null) {
      return _reject('hasMore was true but no cursor was given');
    }
    if (!hasMore && cursor != null) {
      return _reject('a final page still offered a cursor');
    }
    return Ok<PagedResult<Title>>(
      PagedResult<Title>(
        items: out,
        hasMore: hasMore,
        nextCursor: cursor == null ? null : PageCursor('$cursor'),
      ),
    );
  }

  SourceResult<List<Chapter>> chapters(Object? raw, TitleId title) {
    if (raw is! List<Object?>) {
      return _reject('the response was ${_describe(raw)}, expected a list');
    }
    final List<Chapter> out = <Chapter>[];
    for (int i = 0; i < raw.length; i++) {
      final Map<String, Object?>? entry = _object(raw[i]);
      if (entry == null) {
        return _reject('chapters[$i] was ${_describe(raw[i])}');
      }
      final Object? id = entry['chapterId'];
      if (id is! String || id.isEmpty) {
        return _reject('chapters[$i].chapterId was ${_describe(id)}');
      }
      // Number, name, date and scanlator are all allowed to be absent.
      // Sources genuinely omit them, and demanding them would force the
      // extension author to invent something (T011a).
      out.add(
        Chapter(
          id: ChapterId(title, id),
          number: _optionalNumber(entry['number']),
          name: _optionalString(entry['name']),
          publishedAt: _optionalDate(entry['publishedAt']),
          scanlator: _optionalString(entry['scanlator']),
          language: _optionalString(entry['language']),
        ),
      );
    }
    return Ok<List<Chapter>>(out);
  }

  SourceResult<List<PageReference>> pages(Object? raw) {
    if (raw is! List<Object?>) {
      return _reject('the response was ${_describe(raw)}, expected a list');
    }
    final List<PageReference> out = <PageReference>[];
    for (int i = 0; i < raw.length; i++) {
      final Map<String, Object?>? entry = _object(raw[i]);
      if (entry == null) {
        return _reject('pages[$i] was ${_describe(raw[i])}');
      }
      final Object? url = entry['imageUrl'];
      if (url is! String || url.isEmpty) {
        return _reject('pages[$i].imageUrl was ${_describe(url)}');
      }
      // The index is assigned here rather than trusted. An extension that
      // returns pages out of order or with duplicate indices would otherwise
      // produce a chapter that reads wrongly, which is worse than one that
      // fails to open.
      out.add(
        PageReference(
          index: i,
          imageUrl: url,
          requestHeaders: _stringMap(entry['requestHeaders']),
        ),
      );
    }
    return Ok<List<PageReference>>(out);
  }

  Failed<T> _reject<T>(String detail) =>
      Failed<T>(UnusableResponse(detail: detail));

  static Map<String, Object?>? _object(Object? raw) {
    if (raw is! Map<Object?, Object?>) {
      return null;
    }
    return raw.map(
        (Object? k, Object? v) => MapEntry<String, Object?>('$k', v));
  }

  static String? _optionalString(Object? raw) =>
      raw is String && raw.isNotEmpty ? raw : null;

  static double? _optionalNumber(Object? raw) => switch (raw) {
        final num n => n.toDouble(),
        final String s => double.tryParse(s),
        _ => null,
      };

  static DateTime? _optionalDate(Object? raw) => switch (raw) {
        final String s => DateTime.tryParse(s),
        final int ms => DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true),
        _ => null,
      };

  static List<String> _stringList(Object? raw) => raw is List<Object?>
      ? raw.whereType<String>().toList(growable: false)
      : const <String>[];

  static Map<String, String> _stringMap(Object? raw) {
    final Map<String, Object?>? map = _object(raw);
    if (map == null) {
      return const <String, String>{};
    }
    return <String, String>{
      for (final MapEntry<String, Object?> e in map.entries)
        if (e.value is String) e.key: e.value! as String,
    };
  }

  /// Describes a value for the diagnostic log without quoting its content.
  /// A hostile extension would otherwise choose what appears in our logs.
  static String _describe(Object? value) => switch (value) {
        null => 'null',
        String() => 'a string',
        num() => 'a number',
        bool() => 'a boolean',
        List<Object?>() => 'a list',
        Map<Object?, Object?>() => 'an object',
        _ => 'an unexpected value',
      };
}

/// A source's publication status, or unknown.
///
/// Unknown is the answer for anything unrecognised, absent or of the
/// wrong type, and never a rejection: a source that spells its status
/// differently is a source with one field we cannot read, not a source
/// that failed. Before this existed the field was simply dropped, so
/// every extension-provided title arrived as unknown however carefully
/// it had reported itself — which is the sort of hole that survives a
/// contract suite, because nothing asserts a value nobody sets.
PublicationStatus _status(Object? raw) => switch (raw) {
      'ongoing' => PublicationStatus.ongoing,
      'completed' => PublicationStatus.completed,
      'hiatus' => PublicationStatus.hiatus,
      'cancelled' => PublicationStatus.cancelled,
      _ => PublicationStatus.unknown,
    };
