/// The source that ships inside the binary and is active on first launch
/// (FR-028, Principle III).
///
/// It is written in Dart rather than as an extension, but it gets no
/// privileges for it: the same rate limiter, the same cache, the same
/// contract, the same test suite. If the built-in source had a shortcut,
/// SC-002 would be measuring nothing.
library;

import 'dart:convert';

import '../../../../domain/model/cancellation.dart';
import '../../../../domain/model/chapter.dart';
import '../../../../domain/model/identifiers.dart';
import '../../../../domain/model/page_reference.dart';
import '../../../../domain/model/paged_result.dart';
import '../../../../domain/model/search_filter.dart';
import '../../../../domain/model/source_failure.dart';
import '../../../../domain/model/source_result.dart';
import '../../../../domain/model/title.dart';
import '../../../../domain/repository/source_repository.dart';
import '../../../cache/response_cache.dart';
import '../../../http/host_http_client.dart';
import '../../../http/rate_limiter.dart';
import 'mangadex_mapper.dart';

class MangaDexSource implements SourceRepository {
  MangaDexSource({
    required HostHttpClient client,
    Uri? apiBase,
  })  : _client = client,
        _apiBase = apiBase ?? Uri.parse('https://api.mangadex.org');

  static const SourceId sourceId = SourceId('org.mangadex');

  /// One page of results. Modest on purpose: the first screen should arrive
  /// fast, and the listing pages as the user scrolls.
  static const int pageSize = 20;

  final HostHttpClient _client;
  final Uri _apiBase;

  @override
  SourceId get id => sourceId;

  @override
  List<FilterDefinition> get supportedFilters => const <FilterDefinition>[
        FilterDefinition(
          key: 'status',
          kind: FilterKind.multiSelect,
          label: 'Status',
          options: <String>['ongoing', 'completed', 'hiatus', 'cancelled'],
        ),
        FilterDefinition(
          key: 'contentRating',
          kind: FilterKind.multiSelect,
          label: 'Content rating',
          options: <String>['safe', 'suggestive', 'erotica'],
        ),
      ];

  MangaDexMapper get _map => const MangaDexMapper(sourceId);

  @override
  Future<SourceResult<PagedResult<Title>>> popular({
    PageCursor? cursor,
    CancellationToken? cancel,
  }) =>
      _listing(
        cursor: cursor,
        cancel: cancel,
        extra: <String, String>{'order[followedCount]': 'desc'},
        kind: CacheKind.listing,
      );

  @override
  Future<SourceResult<PagedResult<Title>>> latest({
    PageCursor? cursor,
    CancellationToken? cancel,
  }) =>
      _listing(
        cursor: cursor,
        cancel: cancel,
        extra: <String, String>{'order[latestUploadedChapter]': 'desc'},
        kind: CacheKind.listing,
      );

  @override
  Future<SourceResult<PagedResult<Title>>> search({
    required String query,
    List<FilterValue> filters = const <FilterValue>[],
    PageCursor? cursor,
    CancellationToken? cancel,
  }) =>
      _listing(
        cursor: cursor,
        cancel: cancel,
        kind: CacheKind.search,
        extra: <String, String>{
          'title': query,
          for (final FilterValue f in filters) f.key: '${f.value}',
        },
      );

  Future<SourceResult<PagedResult<Title>>> _listing({
    required Map<String, String> extra,
    required CacheKind kind,
    PageCursor? cursor,
    CancellationToken? cancel,
  }) async {
    final int offset = int.tryParse(cursor?.value ?? '0') ?? 0;
    final Uri url = _apiBase.replace(
      path: '/manga',
      queryParameters: <String, String>{
        'limit': '$pageSize',
        'offset': '$offset',
        'includes[]': 'cover_art',
        ...extra,
      },
    );

    final HttpOutcome outcome = await _client.get(
      sourceId,
      url,
      cacheAs: kind,
      cancel: cancel,
    );
    return switch (outcome) {
      HttpFailed(:final SourceFailure failure) =>
        Failed<PagedResult<Title>>(failure),
      HttpBody(:final String body) => _decode(
          body,
          (Object? json) {
            final List<Title> items = _map.titles(json);
            final int total = MangaDexMapper.totalOf(json);
            final bool hasMore = offset + items.length < total;
            return PagedResult<Title>(
              items: items,
              hasMore: hasMore,
              nextCursor:
                  hasMore ? PageCursor('${offset + items.length}') : null,
            );
          },
        ),
    };
  }

  @override
  Future<SourceResult<Title>> details(
    TitleId id, {
    CancellationToken? cancel,
  }) async {
    final Uri url = _apiBase.replace(
      path: '/manga/${id.value}',
      queryParameters: <String, String>{'includes[]': 'cover_art'},
    );
    final HttpOutcome outcome = await _client.get(
      sourceId,
      url,
      cacheAs: CacheKind.details,
      cancel: cancel,
    );
    return switch (outcome) {
      HttpFailed(:final SourceFailure failure) => Failed<Title>(failure),
      HttpBody(:final String body) => _decode<Title>(body, (Object? json) {
          final Object? data =
              json is Map<Object?, Object?> ? json['data'] : null;
          if (data is! Map<Object?, Object?>) {
            throw const FormatException('no entity in response');
          }
          final Title? title = _map.title(
            data.map((Object? k, Object? v) => MapEntry<String, Object?>('$k', v)),
          );
          if (title == null) {
            throw const FormatException('entity was not a usable title');
          }
          return title;
        }),
    };
  }

  @override
  Future<SourceResult<List<Chapter>>> chapters(
    TitleId id, {
    CancellationToken? cancel,
  }) async {
    final Uri url = _apiBase.replace(
      path: '/manga/${id.value}/feed',
      queryParameters: <String, String>{
        'limit': '500',
        'order[chapter]': 'asc',
      },
    );
    final HttpOutcome outcome = await _client.get(
      sourceId,
      url,
      cacheAs: CacheKind.chapters,
      cancel: cancel,
    );
    return switch (outcome) {
      HttpFailed(:final SourceFailure failure) =>
        Failed<List<Chapter>>(failure),
      HttpBody(:final String body) =>
        _decode<List<Chapter>>(body, (Object? json) => _map.chapters(json, id)),
    };
  }

  @override
  Future<SourceResult<List<PageReference>>> pages(
    ChapterId id, {
    CancellationToken? cancel,
  }) async {
    final Uri url = _apiBase.replace(path: '/at-home/server/${id.value}');
    final HttpOutcome outcome = await _client.get(
      sourceId,
      url,
      // Page URLs are short-lived tokens on MangaDex's network; caching them
      // would cache a link that has already expired.
      kind: RequestKind.metadata,
      cancel: cancel,
    );
    return switch (outcome) {
      HttpFailed(:final SourceFailure failure) =>
        Failed<List<PageReference>>(failure),
      HttpBody(:final String body) =>
        _decode<List<PageReference>>(body, (Object? json) => _map.pages(json)),
    };
  }

  /// One place where malformed input becomes a typed failure instead of an
  /// exception escaping into the app (FR-023).
  SourceResult<T> _decode<T>(String body, T Function(Object? json) build) {
    try {
      return Ok<T>(build(jsonDecode(body)));
    } on FormatException catch (e) {
      return Failed<T>(UnusableResponse(detail: e.message));
    } on TypeError catch (e) {
      return Failed<T>(UnusableResponse(detail: '$e'));
    }
  }
}
