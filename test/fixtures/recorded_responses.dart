/// Recorded HTTP responses, and a guard that makes reaching the real network
/// impossible rather than merely discouraged.
///
/// Principle VIII: "Tests MUST NOT depend on the network or on real sources."
/// A convention cannot enforce that — someone adds a client, the suite goes
/// green on their machine and red in CI, or worse, green everywhere and
/// hammering a real source. So the guard replaces the process-wide HTTP
/// client factory with one that throws, naming the test that did it.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Thrown when a test tries to open a real connection.
class NetworkAccessInTestError extends Error {
  NetworkAccessInTestError(this.uri);

  final Uri uri;

  @override
  String toString() =>
      'A test tried to reach $uri.\n'
      'Tests use recorded responses (Principle VIII). Load one with '
      'RecordedResponses.json(...) and serve it through a fake transport '
      'instead of a real client.';
}

class _NoNetwork extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _ThrowingClient();
}

class _ThrowingClient implements HttpClient {
  // Every convenience method is spelled out rather than left to
  // noSuchMethod, so the error names the URL the test actually asked for.
  // A guard that says "unknown" sends the next person hunting.
  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) =>
      throw NetworkAccessInTestError(url);

  @override
  Future<HttpClientRequest> getUrl(Uri url) => openUrl('GET', url);

  @override
  Future<HttpClientRequest> postUrl(Uri url) => openUrl('POST', url);

  @override
  Future<HttpClientRequest> putUrl(Uri url) => openUrl('PUT', url);

  @override
  Future<HttpClientRequest> deleteUrl(Uri url) => openUrl('DELETE', url);

  @override
  Future<HttpClientRequest> patchUrl(Uri url) => openUrl('PATCH', url);

  @override
  Future<HttpClientRequest> headUrl(Uri url) => openUrl('HEAD', url);

  @override
  Future<HttpClientRequest> open(
    String method,
    String host,
    int port,
    String path,
  ) =>
      openUrl(method, Uri(scheme: 'http', host: host, port: port, path: path));

  @override
  Future<HttpClientRequest> get(String host, int port, String path) =>
      open('GET', host, port, path);

  @override
  Future<HttpClientRequest> post(String host, int port, String path) =>
      open('POST', host, port, path);

  @override
  Future<HttpClientRequest> put(String host, int port, String path) =>
      open('PUT', host, port, path);

  @override
  Future<HttpClientRequest> delete(String host, int port, String path) =>
      open('DELETE', host, port, path);

  @override
  Future<HttpClientRequest> patch(String host, int port, String path) =>
      open('PATCH', host, port, path);

  @override
  Future<HttpClientRequest> head(String host, int port, String path) =>
      open('HEAD', host, port, path);

  @override
  void close({bool force = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw NetworkAccessInTestError(
        Uri.parse('via ${invocation.memberName}'),
      );
}

/// Installs the guard for the enclosing test file. Call in `setUpAll`.
void forbidRealNetwork() {
  final HttpOverrides? previous = HttpOverrides.current;
  setUpAll(() => HttpOverrides.global = _NoNetwork());
  tearDownAll(() => HttpOverrides.global = previous);
}

/// Loads a recorded payload from `test/fixtures/recorded/`.
abstract final class RecordedResponses {
  static const String _dir = 'test/fixtures/recorded';

  static String raw(String name) {
    final File file = File('$_dir/$name');
    if (!file.existsSync()) {
      throw StateError(
        'No recorded response named "$name" in $_dir. '
        'Record one rather than reaching for the network.',
      );
    }
    return file.readAsStringSync();
  }

  static Map<String, dynamic> json(String name) =>
      jsonDecode(raw(name)) as Map<String, dynamic>;

  /// The fixed payload every latency budget in this feature is measured
  /// against (T013a).
  static String get referenceListing => raw('listing_reference.json');
}
