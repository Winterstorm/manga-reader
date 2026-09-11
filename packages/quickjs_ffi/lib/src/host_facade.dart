/// The JavaScript an extension actually sees.
///
/// It is installed on top of the single `__hostCall` bridge and can grant
/// nothing the bridge does not already allow — which is the point. A wide,
/// comfortable API written in JavaScript over a narrow, auditable one in C
/// is much easier to reason about than a wide one in C.
///
/// Mirrors `specs/001-extension-engine-contract/contracts/host-api.md`.
const String kHostFacade = r'''
(function () {
  'use strict';

  // Captured before the global is removed below. Resolving it at call time
  // instead would break the facade the moment the bridge is hidden — the
  // kind of bug that only shows up once the sandbox is actually locked.
  const bridge = __hostCall;

  function call(op, args) {
    return bridge(op, JSON.stringify(args || {}));
  }

  const host = {
    http: {
      get: function (url, options) {
        options = options || {};
        return call('http.get', {
          url: String(url),
          headers: options.headers || {},
          kind: options.kind === 'pageImage' ? 'pageImage' : 'metadata',
        });
      },
      post: function (url, options) {
        options = options || {};
        return call('http.post', {
          url: String(url),
          headers: options.headers || {},
          body: options.body === undefined ? null : options.body,
          kind: options.kind === 'pageImage' ? 'pageImage' : 'metadata',
        });
      },
    },
    parse: {
      // Query in, plain data out. A live DOM object would be both a
      // capability leak and a performance trap across the boundary.
      html: function (source, selector) {
        return call('parse.html', { source: String(source), selector: String(selector) });
      },
      json: function (source) {
        return Promise.resolve(JSON.parse(String(source)));
      },
    },
    prefs: {
      get: function (key) { return call('prefs.get', { key: String(key) }); },
      set: function (key, value) {
        return call('prefs.set', { key: String(key), value: value });
      },
    },
    meta: {
      apiVersion: function () { return call('meta.apiVersion', {}); },
      log: function (message) { return call('meta.log', { message: String(message) }); },
    },
  };

  Object.freeze(host.http);
  Object.freeze(host.parse);
  Object.freeze(host.prefs);
  Object.freeze(host.meta);
  Object.freeze(host);

  Object.defineProperty(globalThis, 'host', {
    value: host,
    writable: false,
    configurable: false,
    enumerable: true,
  });

  // The raw bridge is removed once the facade holds a reference to it, so
  // extension code cannot reach past the facade to forge an operation name.
  delete globalThis.__hostCall;
})();
''';
