# Recorded responses

Everything in here is served to tests instead of the network (Principle VIII).

## Provenance

| File | Source | Verified against the live API |
|---|---|---|
| `listing_reference.json` | Generated. Its only job is to be ~50 KB of realistic listing-shaped JSON for the latency budget | Not applicable |
| `weebcentral_*.html` | **Captured from the live site on 2026-09-11**, with the app's own User-Agent | **Yes** |

## MangaDex is gone

Its fixtures and the source that used them were removed on 2026-09-11.

They were never captures. `api.mangadex.org` did not resolve from the
environment they were written in, so they were authored from the
published API documentation — fixtures that record what the docs say
rather than what the service sends, which is the kind that keeps passing
while the real integration is broken. That risk was written down at the
time and never came due, because the source never reached a device.

ComicK, which replaced it in the constitution, turned out to answer
listings and challenge everything else — so the default source became
WeebCentral, and its fixtures **are** captures. They were taken with
`curl` and the app's own User-Agent, in the same shapes the extension
asks for, and the listings were captured in the site's "Minimal
Display" mode: it carries the same identifiers as the full one in a
tenth of the bytes, 26 KB against 277 KB.

Recapture them with the commands in `docs/weebcentral-source.md`. What
they cannot tell you is the day the site is redesigned; that is what
`integration_test/live_source_test.dart` is for, and why it is not part
of `flutter test`.
