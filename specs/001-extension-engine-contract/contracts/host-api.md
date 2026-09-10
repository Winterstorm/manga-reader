# Contract: Host API (surface exposed inside the sandbox)

**Consumers**: extension code, running inside QuickJS.
**Provider**: the host.

Everything reachable from extension code is listed here. Anything not listed is
denied by default (FR-017), and an attempt to reach it is recorded (FR-024).
This document is the sandbox boundary; widening it is an amendment, not a patch.

## What an extension provides

An extension exports one factory per source it declares. Each source object
implements the six operations of the domain contract, in the same shapes:
`popular`, `latest`, `search`, `details`, `chapters`, `pages`.

## What the host provides

### `host.http`

```
get(url, {headers, kind})     → {status, headers, body}
post(url, {headers, body, kind})
```

- `kind` is `metadata` or `pageImage` and selects the rate limit lane
  (FR-013a). An unspecified kind is treated as `metadata`.
- Rate limiting, timeouts, `Retry-After` compliance and the User-Agent are
  applied by the host and **cannot be bypassed, raised or disabled** by the
  extension (FR-013, FR-013d).
- Cookies and any session obtained through verification or sign-in are attached
  by the host and are **not readable** from here (FR-018a, FR-019a).
- A cache hit never reaches the network and never consumes rate budget
  (FR-039).

### `host.parse`

```
html(source, selector)  → array of plain objects (text, attributes, children)
json(source)            → plain value
```

Query in, data out. No live DOM object crosses the boundary (research R5).

### `host.prefs`

```
get(key)        → value
set(key, value)
```

Scoped to the extension. Another extension's preferences are not reachable and
not enumerable (FR-015).

### `host.meta`

```
apiVersion      → the semantic version the host implements (FR-025)
log(message)    → diagnostic line, user-inspectable, rate limited
```

## What the host never provides

No file system. No library, progress or download data. No credentials, cookies
or session tokens. No other extension's anything. No device capability —
clipboard, camera, location, notifications. No arbitrary network client outside
`host.http`. No timers that outlive a call. No dynamic code loading (FR-020).

## Execution limits

- One QuickJS runtime per extension, on its own isolate (research R2).
- Every call runs under a wall-clock deadline enforced by an interrupt handler;
  exceeding it aborts **that call only** (FR-021).
- Every runtime has a memory ceiling, initially 32 MB; exceeding it aborts the
  call and leaves the rest of the app untouched (FR-021, FR-022).
- Values crossing the boundary are copied, never shared by reference.
- An extension is stateless between calls; anything it needs to remember goes
  through `host.prefs`.

## Versioning

The host API is versioned with semver (FR-025). A breaking change bumps MAJOR
and the host refuses, in plain language, any extension requiring a MAJOR it does
not implement (FR-026). The contract test suite covers every supported version
(FR-027).
