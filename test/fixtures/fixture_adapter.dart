/// A Dio adapter that answers from `test/fixtures/recorded/` and from
/// nothing else.
///
/// This is how the built-in source faces the same contract suite as an
/// extension without either of them touching the network.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'recorded_responses.dart';

/// Faults the harness can arrange, expressed as the wire behaviour that
/// causes them rather than as the failure they should produce. Asserting the
/// mapping is the contract suite's job, not the fixture's.
enum WireFault { offline, serverError, tooManyRequests, malformedBody }

class FixtureAdapter implements HttpClientAdapter {
  FixtureAdapter(this.routes, {this.contentType = 'application/json'});

  /// Substring of the request URL to fixture filename.
  final Map<String, String> routes;

  /// What the recorded responses claim to be. A source that scrapes
  /// HTML must be served HTML: a fixture that lies about its type is a
  /// fixture that passes while the real integration does not.
  final String contentType;

  WireFault? pendingFault;

  /// Every URL this adapter was asked for, so a test can assert that a cache
  /// hit really did avoid the network.
  final List<String> requested = <String>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final String url = options.uri.toString();
    requested.add(url);

    final WireFault? fault = pendingFault;
    pendingFault = null;
    switch (fault) {
      case WireFault.offline:
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
          error: 'no route to host',
        );
      case WireFault.serverError:
        return _body('{"result":"error"}', 503,
            headers: <String, List<String>>{});
      case WireFault.tooManyRequests:
        return _body('{"result":"error"}', 429, headers: <String, List<String>>{
          'retry-after': <String>['30'],
        });
      case WireFault.malformedBody:
        // Well-formed at the transport level and meaningless above it,
        // which is what a source has to survive. For a JSON source that
        // is broken JSON; for an HTML one it is a page with none of the
        // structure the source knows how to read.
        return _body(
          contentType.startsWith('text/html')
              ? '<html><body><p>nothing the source can use</p></body></html>'
              : '{"result": "ok", "data": [ this is not json',
          200,
        );
      case null:
        break;
    }

    for (final MapEntry<String, String> route in routes.entries) {
      if (url.contains(route.key)) {
        return _body(RecordedResponses.raw(route.value), 200);
      }
    }
    throw StateError(
      'No fixture routed for $url.\n'
      'Add a route, or record the response — do not reach for the network.',
    );
  }

  ResponseBody _body(
    String payload,
    int status, {
    Map<String, List<String>> headers = const <String, List<String>>{},
  }) =>
      ResponseBody.fromString(
        payload,
        status,
        headers: <String, List<String>>{
          Headers.contentTypeHeader: <String>[contentType],
          ...headers,
        },
      );

  @override
  void close({bool force = false}) {}
}

/// Convenience for tests that want to assert on what was sent.
String prettyJson(String raw) =>
    const JsonEncoder.withIndent('  ').convert(jsonDecode(raw));
