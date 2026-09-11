/// The only way anything in this app reaches the network.
///
/// Extensions are handed a `get`, never this object and never a Dio
/// instance, so there is nothing for them to hold that routes around the
/// rate limiter (FR-013d). The built-in source goes through the same door,
/// which is what makes SC-002 possible: if the door were optional, the
/// built-in source would quietly get a better deal than an extension and the
/// contract tests would stop meaning anything.
library;

import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../domain/model/cancellation.dart';
import '../../domain/model/identifiers.dart';
import '../../domain/model/source_failure.dart';
import '../cache/response_cache.dart';
import 'rate_limiter.dart';

sealed class HttpOutcome {
  const HttpOutcome();
}

final class HttpBody extends HttpOutcome {
  const HttpBody({
    required this.body,
    required this.fromCache,
    this.isStale = false,
  });

  final String body;
  final bool fromCache;

  /// True when served past its lifetime because the network could not be
  /// reached. The caller must tell the user rather than pretend (FR-040).
  final bool isStale;
}

final class HttpFailed extends HttpOutcome {
  const HttpFailed(this.failure);

  final SourceFailure failure;
}

/// Bytes, for images. Kept separate from [HttpOutcome] so that nothing can
/// accidentally treat an image as a body to parse.
sealed class HttpBytesOutcome {
  const HttpBytesOutcome();
}

final class HttpBytes extends HttpBytesOutcome {
  const HttpBytes(this.bytes);

  final Uint8List bytes;
}

final class HttpBytesFailed extends HttpBytesOutcome {
  const HttpBytesFailed(this.failure);

  final SourceFailure failure;
}

class HostHttpClient {
  HostHttpClient({
    required Dio dio,
    required RateLimiter limiter,
    ResponseCache? cache,
    this.userAgent = defaultUserAgent,
  })  : _dio = dio,
        _limiter = limiter,
        _cache = cache;

  /// Honest identification, as the constitution's network-citizenship rules
  /// require. A source operator who wants to talk to us can.
  static const String defaultUserAgent =
      'MangaReader/0.1.0 (+https://github.com/PanchoFB)';

  final Dio _dio;
  final RateLimiter _limiter;
  final ResponseCache? _cache;
  final String userAgent;

  Future<HttpOutcome> get(
    SourceId source,
    Uri url, {
    RequestKind kind = RequestKind.metadata,
    CacheKind? cacheAs,
    Map<String, String> headers = const <String, String>{},
    CancellationToken? cancel,
    bool refresh = false,
  }) async {
    if (cancel?.isCancelled ?? false) {
      return const HttpFailed(Cancelled());
    }

    final String cacheKey = url.toString();
    final ResponseCache? cache = _cache;

    if (cache != null && cacheAs != null && !refresh) {
      final CacheEntry? entry = await cache.get(source, cacheKey);
      if (entry != null && !entry.isStale) {
        // A hit never reaches the network and never spends rate budget
        // (FR-039).
        return HttpBody(body: entry.payload, fromCache: true);
      }
    }

    final CancelToken dioCancel = CancelToken();
    cancel?.onCancel(dioCancel.cancel);

    try {
      final Response<String> response = await _limiter.run<Response<String>>(
        source,
        kind,
        () => _dio.getUri<String>(
          url,
          cancelToken: dioCancel,
          options: Options(
            responseType: ResponseType.plain,
            headers: <String, String>{'User-Agent': userAgent, ...headers},
            // Statuses are mapped below rather than thrown, because a 429 is
            // not an exception, it is an instruction.
            validateStatus: (int? _) => true,
          ),
        ),
      );

      final int status = response.statusCode ?? 0;
      if (status >= 200 && status < 300) {
        final String body = response.data ?? '';
        if (cache != null && cacheAs != null) {
          await cache.put(source, cacheKey, cacheAs, body);
        }
        return HttpBody(body: body, fromCache: false);
      }
      return HttpFailed(await _mapStatus(source, status, response, cacheKey));
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) {
        return const HttpFailed(Cancelled());
      }
      return HttpFailed(_mapTransportError(e));
    }
  }

  /// The same door, for bytes.
  ///
  /// Added when feature 002 discovered that covers had nowhere to go: the
  /// text path cannot carry an image, and a stock `Image.network` would
  /// open its own client and route every cover around the lanes this class
  /// exists to enforce. An app that is a careful citizen in its metadata
  /// calls while hammering the same host with images is not a careful
  /// citizen.
  Future<HttpBytesOutcome> getBytes(
    SourceId source,
    Uri url, {
    RequestKind kind = RequestKind.pageImage,
    Map<String, String> headers = const <String, String>{},
    CancellationToken? cancel,
  }) async {
    if (cancel?.isCancelled ?? false) {
      return const HttpBytesFailed(Cancelled());
    }

    final CancelToken dioCancel = CancelToken();
    cancel?.onCancel(dioCancel.cancel);

    try {
      final Response<List<int>> response =
          await _limiter.run<Response<List<int>>>(
        source,
        kind,
        () => _dio.getUri<List<int>>(
          url,
          cancelToken: dioCancel,
          options: Options(
            responseType: ResponseType.bytes,
            headers: <String, String>{'User-Agent': userAgent, ...headers},
            validateStatus: (int? _) => true,
          ),
        ),
      );

      final int status = response.statusCode ?? 0;
      if (status >= 200 && status < 300 && response.data != null) {
        return HttpBytes(Uint8List.fromList(response.data!));
      }
      final Duration? stated = _retryAfter(
        Response<String>(
          requestOptions: response.requestOptions,
          headers: response.headers,
          statusCode: status,
        ),
      );
      if (status == 429 || (status == 503 && stated != null)) {
        final Duration wait = stated ?? const Duration(seconds: 30);
        _limiter.pause(source, wait);
        return HttpBytesFailed(Throttled(retryAfter: wait));
      }
      return HttpBytesFailed(SourceUnreachable(cause: 'HTTP $status'));
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) {
        return const HttpBytesFailed(Cancelled());
      }
      return HttpBytesFailed(_mapTransportError(e));
    }
  }

  Future<SourceFailure> _mapStatus(
    SourceId source,
    int status,
    Response<String> response,
    String cacheKey,
  ) async {
    // A 503 is throttling only when it says when to come back. Without a
    // Retry-After it means the source is down, and telling the user to
    // "slow down" would be a lie they cannot act on.
    final Duration? stated = _retryAfter(response);
    if (status == 429 || (status == 503 && stated != null)) {
      final Duration wait = stated ?? const Duration(seconds: 30);
      // Pausing here rather than at the call site means every caller honours
      // it, including ones written later by someone who did not read this.
      _limiter.pause(source, wait);
      return Throttled(retryAfter: wait);
    }
    if (status == 401) {
      return const SignInRequired();
    }
    if (status == 403) {
      // A 403 carrying a challenge is a person-shaped problem, not a broken
      // source. Distinguishing them is what keeps FR-018's flow honest.
      return _looksLikeChallenge(response)
          ? const HumanVerificationRequired()
          : const SourceUnreachable(cause: 'HTTP 403');
    }
    return SourceUnreachable(cause: 'HTTP $status');
  }

  Duration? _retryAfter(Response<String> response) {
    final String? raw = response.headers.value('retry-after');
    if (raw == null) {
      return null;
    }
    final int? seconds = int.tryParse(raw.trim());
    if (seconds != null) {
      return Duration(seconds: seconds);
    }
    final DateTime? until = DateTime.tryParse(raw.trim());
    if (until == null) {
      return null;
    }
    final Duration delta = until.difference(DateTime.now());
    return delta.isNegative ? Duration.zero : delta;
  }

  bool _looksLikeChallenge(Response<String> response) {
    final String server =
        (response.headers.value('server') ?? '').toLowerCase();
    final String body = (response.data ?? '').toLowerCase();
    return server.contains('cloudflare') ||
        body.contains('just a moment') ||
        body.contains('checking your browser') ||
        response.headers.value('cf-mitigated') != null;
  }

  SourceFailure _mapTransportError(DioException e) => switch (e.type) {
        DioExceptionType.connectionError => const NoConnectivity(),
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout =>
          const SourceUnreachable(cause: 'timeout'),
        _ => SourceUnreachable(cause: e.type.name),
      };
}
