# Contract: SourceRepository (domain-facing)

**Consumers**: the application's domain and, through it, the UI.
**Implementors**: the built-in MangaDex source, the engine-backed extension
source, and the fake used in tests.

The point of this contract is that its consumers cannot tell which implementor
they hold. Nothing here names JavaScript, QuickJS, FFI, HTTP or Drift, and
nothing here may ever do so (FR-031, Principle II).

## Operations

| Operation | Input | Output |
|---|---|---|
| `popular` | `page cursor` | `PagedResult<Title>` |
| `latest` | `page cursor` | `PagedResult<Title>` |
| `search` | `query`, `filters`, `page cursor` | `PagedResult<Title>` |
| `details` | `titleId` | `Title` |
| `chapters` | `titleId` | `List<Chapter>` |
| `pages` | `chapterId` | `List<PageReference>` |

Every operation:

- is asynchronous and **cancellable**, and cancellation stops the underlying
  work rather than discarding its result (FR-004);
- returns either its success value or a `SourceFailure`, never throws for an
  expected condition;
- is paginated where it returns a listing, and reports `hasMore` (FR-002).

## Failure contract

`SourceFailure` is a sealed type. Callers branch on the case; no caller parses a
message (FR-005).

```
noConnectivity              the device cannot reach the network
sourceUnreachable           the source did not answer usefully
throttled(retryAfter)       the source asked us to slow down
humanVerificationRequired   a person must complete a check   [Phase 4]
signInRequired              the source needs an account      [Phase 4]
signInExpired               the stored sign-in no longer works [Phase 4]
unusableResponse            the answer failed boundary validation
cancelled                   the caller cancelled
```

Until Phase 4 lands, the three marked cases are produced and surfaced normally;
only their *resolution flow* is missing.

## Invariants every implementor must satisfy

1. An empty successful listing is a success with zero items, never a failure.
2. Identifiers returned are stable for the lifetime of the source.
3. `PageReference` carries everything needed to fetch its image, including
   headers (FR-006), and never the image bytes.
4. No operation blocks the UI thread.
5. No operation retries on its own beyond the host's declared policy.
6. Results are already validated; a consumer never receives a partially valid
   object (FR-023).

## Conformance

`test/contract/` holds one suite, run unmodified against every implementor
(SC-002). An implementor is not done until it passes with recorded responses and
no network.
