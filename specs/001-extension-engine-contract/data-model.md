# Data Model: Extension Engine and Source API Contract

**Feature**: `001-extension-engine-contract` | **Date**: 2026-09-10

Two populations of data live here and they must not be confused. **Persisted**
entities survive restarts, appear in migrations, and some appear in the backup.
**Transient** entities exist only for the duration of a call and are never
written anywhere. Getting one into the wrong group is how a cache becomes a
privacy leak or a secret ends up in an export.

## Naming

The specification names entities as a reader would; persistence names them as a
schema must. The mapping is one-to-one and there is no third concept hiding in
the gap:

| spec.md Key Entity | Persisted table | Why the name differs |
|---|---|---|
| Extension Package | `InstalledPackage` | The table holds only packages actually installed here, not the concept in general |
| Source | `SourceDescriptor` | The row is the declaration of a source, not the live object that serves requests |

Every other entity keeps its specification name. Use the specification names in
conversation and in the contracts; use the table names only in `lib/data/`.

## Persisted entities

### InstalledPackage

| Field | Type | Rules |
|---|---|---|
| `packageId` | text, PK | Immutable. Reverse-DNS style, non-empty |
| `name` | text | Human-readable |
| `version` | text | Semantic version of the package |
| `requiredHostApi` | text | Semantic version range the package requires |
| `originRepository` | text | Where it came from; carried into the backup (FR-034) |
| `installedAt` | datetime | |
| `state` | enum | `loaded`, `unloaded`, `refused` |
| `refusalReason` | text, nullable | Populated only for `refused` (FR-026, FR-011, FR-008) |

Relationships: one package provides one or more `SourceDescriptor` (FR-012).
Removing a package removes its sources (FR-012b) and discards their cached
responses (FR-043).

### SourceDescriptor

| Field | Type | Rules |
|---|---|---|
| `sourceId` | text, PK | **Immutable once published** (FR-011a). Unique across all loaded packages (FR-011) |
| `packageId` | text, FK | Null for the built-in source |
| `name` | text | |
| `language` | text | One language per source, by design |
| `iconRef` | text | |
| `isAdult` | boolean | Drives default visibility (FR-009a) |
| `isEnabled` | boolean | Default true, except adult sources which stay hidden until the setting is on |
| `supportedFilters` | json | Declared search filters (FR-003) |
| `isAvailable` | boolean | False when its package is gone but saved data still references it (FR-011c) |

State transitions: `available & enabled` ⇄ `available & disabled` (user action);
`available` → `unavailable` (package removed or update dropped it) — never to
deletion; `unavailable` → `available` (package reinstalled, same identifier).

### RetiredSourceMapping

| Field | Type | Rules |
|---|---|---|
| `retiredSourceId` | text, PK | |
| `replacementSourceId` | text | Must resolve to a known source |
| `packageId` | text, FK | The package that declared the mapping |
| `appliedAt` | datetime, nullable | Non-null once applied; the host applies each mapping **exactly once** (FR-011b) |

Validation: a mapping whose replacement does not exist is refused, not applied.
Chains across successive updates resolve transitively, and a cycle is refused.

### SourcePreference

| Field | Type | Rules |
|---|---|---|
| `sourceId` | text, PK part | Scoped to one source; unreachable from any other (FR-015) |
| `key` | text, PK part | |
| `value` | json | |

Included in the backup (FR-034). Survives unload and reload of its package
(User Story 2, scenario 5).

### RateLimitPolicy

| Field | Type | Rules |
|---|---|---|
| `sourceId` | text, PK part | |
| `requestKind` | enum, PK part | `metadata` or `pageImage` |
| `maxInFlight` | int | Default 2 for metadata, 6 for page images (FR-013a) |
| `maxPerSecond` | num | Default 1 for metadata |
| `origin` | enum | `default`, `declared`, `clamped` — a clamp is recorded, never silent (FR-013b) |

### CachedResponse

| Field | Type | Rules |
|---|---|---|
| `sourceId` | text, PK part | |
| `requestKey` | text, PK part | |
| `kind` | enum | `listing`, `search`, `details`, `chapters`, `cover` |
| `payload` | blob | Metadata in the database; images on the filesystem |
| `retrievedAt` | datetime | Shown to the user as staleness (FR-040) |
| `expiresAt` | datetime, nullable | Null for covers, which do not expire (FR-038) |
| `retrievedUnderSession` | boolean | Discarded on sign-out when true (FR-043) |

**Excluded from the backup** (FR-042). Bounded by an LRU ceiling.

### DeniedCapabilityEvent

| Field | Type | Rules |
|---|---|---|
| `id` | int, PK | |
| `packageId` | text | |
| `attempt` | text | What was attempted |
| `at` | datetime | |

User-inspectable (FR-024). Also records rate-limit clamps (FR-013b).

## Secrets — persisted, but never in the database

`SourceSession` and its credentials live in the **platform secure store**, keyed
by `sourceId`, never in SQLite and never in a backup (FR-035, FR-019). They hold
a verification cookie or a sign-in token, plus its expiry. Extension code cannot
read them (FR-019a, SC-009). Signing out erases both the secret and every cached
response taken under it (FR-019c, FR-043).

*Phase 4 material. Defined now so the contract reserves its shape.*

## Transient entities

Returned by contract calls, never written to disk as-is.

- **Title** — `sourceId`, `titleId` (source-scoped), `name`, `coverRef`,
  `description`, `authors[]`, `status`, `tags[]`.
- **Chapter** — `sourceId`, `titleId`, `chapterId`, `number` (nullable — sources
  do lie), `name`, `publishedAt` (nullable), `scanlator`, `language`.
- **PageReference** — `index`, `imageUrl`, `requestHeaders` (FR-006). Carries
  everything needed to fetch the image, and never the bytes.
- **PagedResult\<T\>** — `items[]`, `hasMore`, `nextCursor`.
- **SourceFailure** — a sealed type, not a string. One case per FR-005:
  `noConnectivity`, `sourceUnreachable`, `throttled(retryAfter)`,
  `humanVerificationRequired`, `signInRequired`, `signInExpired`,
  `unusableResponse`, `cancelled`. Callers branch on the case, never on text.
- **HostApiVersion** — the semantic version the host implements, readable from
  inside the sandbox (FR-025).
- **AuthenticationDescriptor** — a source's declarative statement of what
  signing in needs, executed by the host (FR-019). Phase 4.

## Validation at the boundary

Everything an extension returns is validated against these shapes before it
reaches the domain (FR-023). A failed validation becomes
`SourceFailure.unusableResponse` — it is never persisted, never displayed, and
never partially accepted. This is the single choke point that keeps a
misbehaving parser from poisoning the library.

## Migrations

Drift versioned schemas with generated per-version snapshots. Every migration is
tested forward against real data written by the previous version (Principle IX).
Schema version 1 is everything above except the Phase 4 tables, which arrive in
their own version rather than being reserved empty.
