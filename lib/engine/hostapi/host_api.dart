/// The Dart half of the sandbox boundary.
///
/// `host_facade.dart` is what an extension sees; this is what actually
/// happens. The split matters: the facade can only ask, and every answer is
/// decided here, where the rate limiter, the cache, the preference store and
/// the capability log already are.
///
/// The default is refusal. An operation that is not in the switch below does
/// not fall through to something permissive — it is denied and recorded
/// (FR-017, FR-024).
library;

import 'dart:convert';

import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html;

import '../../data/http/host_http_client.dart';
import '../../data/http/rate_limiter.dart';
import '../../data/persistence/source_preference_dao.dart';
import '../../domain/model/identifiers.dart';
import '../../domain/model/source_failure.dart';
import '../package/manifest.dart';
import '../runtime/capability_log.dart';

/// Mirrors `quickjs_ffi`'s reply shape without importing the engine package
/// into the app's own layers.
class HostAnswer {
  const HostAnswer.ok(this.json) : accepted = true;
  const HostAnswer.refused(this.json) : accepted = false;

  final bool accepted;
  final String json;
}

class HostApi {
  HostApi({
    required this.source,
    required this.packageId,
    required HostHttpClient http,
    required SourcePreferenceStore preferences,
    required CapabilityLog log,
  })  : _http = http,
        _prefs = preferences,
        _log = log;

  final SourceId source;
  final String packageId;

  SourceFailure? _lastTransport;

  /// The transport failure, if any, that occurred while serving the call
  /// just made.
  ///
  /// An extension's promise rejects when a request fails, and by the time
  /// that rejection surfaces as a thrown value the reason has become a
  /// string an extension could have forged or wrapped. The host knows what
  /// actually happened, so it says so here rather than letting every
  /// network problem reach the user as "this source sent something we
  /// couldn't read" — which is both untrue and unactionable.
  SourceFailure? takeTransportFailure() {
    final SourceFailure? failure = _lastTransport;
    _lastTransport = null;
    return failure;
  }

  void clearTransportFailure() => _lastTransport = null;
  final HostHttpClient _http;
  final SourcePreferenceStore _prefs;
  final CapabilityLog _log;

  Future<HostAnswer> handle(String op, Map<String, Object?> args) async {
    switch (op) {
      case 'http.get':
        return _httpGet(args);
      case 'parse.html':
        return _parseHtml(args);
      case 'prefs.get':
        return _prefsGet(args);
      case 'prefs.set':
        return _prefsSet(args);
      case 'meta.apiVersion':
        return HostAnswer.ok(jsonEncode(kHostApiVersion.toString()));
      case 'meta.log':
        // Rate-limited by being dropped rather than queued: an extension
        // must not be able to fill the user's log with its own text.
        return const HostAnswer.ok('null');
      default:
        await _log.record(packageId, DeniedKind.forbiddenCapability,
            detail: _safeOpName(op));
        return HostAnswer.refused(jsonEncode('that is not available'));
    }
  }

  Future<HostAnswer> _httpGet(Map<String, Object?> args) async {
    final Object? url = args['url'];
    if (url is! String || url.isEmpty) {
      return HostAnswer.refused(jsonEncode('a url is required'));
    }
    final Uri? parsed = Uri.tryParse(url);
    // Only http(s). A file:, data: or custom scheme would be a way out of
    // the sandbox dressed as a fetch.
    if (parsed == null || (parsed.scheme != 'https' && parsed.scheme != 'http')) {
      await _log.record(packageId, DeniedKind.forbiddenCapability,
          detail: 'a request to something that is not a web address');
      return HostAnswer.refused(jsonEncode('only web addresses can be fetched'));
    }

    final HttpOutcome outcome = await _http.get(
      source,
      parsed,
      kind: args['kind'] == 'pageImage'
          ? RequestKind.pageImage
          : RequestKind.metadata,
      headers: _stringMap(args['headers']),
    );

    return switch (outcome) {
      HttpBody(:final String body, :final bool fromCache, :final bool isStale) =>
        HostAnswer.ok(jsonEncode(<String, Object?>{
          'status': 200,
          'body': body,
          'fromCache': fromCache,
          'isStale': isStale,
        })),
      HttpFailed(:final SourceFailure failure) => () {
          _lastTransport = failure;
          return HostAnswer.refused(jsonEncode(_failureName(failure)));
        }(),
    };
  }

  Future<HostAnswer> _parseHtml(Map<String, Object?> args) async {
    final Object? source = args['source'];
    final Object? selector = args['selector'];
    if (source is! String || selector is! String) {
      return HostAnswer.refused(jsonEncode('source and selector are required'));
    }
    final List<dom.Element> found;
    try {
      found = html.parse(source).querySelectorAll(selector);
    } on Object {
      // A malformed selector is the extension's mistake, not a crash.
      return HostAnswer.refused(jsonEncode('that selector could not be used'));
    }
    // Query in, plain data out. Handing back a live DOM node would be both a
    // capability leak and an expensive thing to marshal (research R5).
    return HostAnswer.ok(jsonEncode(<Map<String, Object?>>[
      for (final dom.Element e in found)
        <String, Object?>{
          'tag': e.localName,
          'text': e.text.trim(),
          'html': e.innerHtml,
          'attributes': <String, String>{
            for (final MapEntry<Object, String> a in e.attributes.entries)
              '${a.key}': a.value,
          },
        },
    ]));
  }

  Future<HostAnswer> _prefsGet(Map<String, Object?> args) async {
    final Object? key = args['key'];
    if (key is! String || key.isEmpty) {
      return HostAnswer.refused(jsonEncode('a key is required'));
    }
    return HostAnswer.ok(jsonEncode(await _prefs.get(source, key)));
  }

  Future<HostAnswer> _prefsSet(Map<String, Object?> args) async {
    final Object? key = args['key'];
    if (key is! String || key.isEmpty) {
      return HostAnswer.refused(jsonEncode('a key is required'));
    }
    await _prefs.set(source, key, args['value']);
    return const HostAnswer.ok('null');
  }

  static Map<String, String> _stringMap(Object? raw) {
    if (raw is! Map<Object?, Object?>) {
      return const <String, String>{};
    }
    return <String, String>{
      for (final MapEntry<Object?, Object?> e in raw.entries)
        if (e.value is String) '${e.key}': e.value! as String,
    };
  }

  /// The extension is told which kind of failure occurred, never the
  /// diagnostic detail. Detail is for the user's log, not for the code that
  /// might have caused it.
  static String _failureName(SourceFailure failure) => switch (failure) {
        NoConnectivity() => 'offline',
        Throttled() => 'throttled',
        HumanVerificationRequired() => 'verificationRequired',
        SignInRequired() || SignInExpired() => 'signInRequired',
        Cancelled() => 'cancelled',
        _ => 'unreachable',
      };

  /// An operation name reaching the log is attacker-controlled text, so it
  /// is reduced to a shape before being written.
  static String _safeOpName(String op) {
    final String trimmed = op.length > 32 ? op.substring(0, 32) : op;
    return RegExp(r'^[A-Za-z0-9._]+$').hasMatch(trimmed)
        ? trimmed
        : 'an unrecognised request';
  }
}
