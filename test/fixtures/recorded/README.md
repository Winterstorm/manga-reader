# Recorded responses

Everything in here is served to tests instead of the network (Principle VIII).

## Provenance

| File | Source | Verified against the live API |
|---|---|---|
| `listing_reference.json` | Generated. Its only job is to be ~50 KB of realistic listing-shaped JSON for the latency budget | Not applicable |

## MangaDex is gone

Its fixtures and the source that used them were removed on 2026-09-11.

They were never captures. `api.mangadex.org` did not resolve from the
environment they were written in, so they were authored from the
published API documentation — fixtures that record what the docs say
rather than what the service sends, which is the kind that keeps passing
while the real integration is broken. That risk was written down at the
time and never came due, because the source never reached a device.

The host still does not resolve. ComicK does, at `api.comick.dev`
(verified 2026-09-11; the `api.comick.fun` host named in the
constitution no longer resolves). When that source is written, its
fixtures should be **captured**, not authored.
