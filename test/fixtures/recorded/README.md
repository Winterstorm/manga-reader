# Recorded responses

Everything in here is served to tests instead of the network (Principle VIII).

## Provenance

| File | Source | Verified against the live API |
|---|---|---|
| `listing_reference.json` | Generated. Its only job is to be ~50 KB of realistic listing-shaped JSON for the latency budget | Not applicable |
| `mangadex_*.json` | **Authored from the published MangaDex API v5 documentation**, not captured from the live service | **No** |

## Why the MangaDex fixtures are not captures

`api.mangadex.org` does not resolve from the environment these were written
in, so no live capture was possible. The shapes come from the documented API
and from the at-home endpoint's documented response format.

**This is a real risk and not a formality.** MangaDex is the built-in source
every user meets on first launch (FR-028). If a field name here is wrong, the
contract tests will pass against a fiction and the app will fail on a real
device. Replace these with genuine captures before trusting T024:

```bash
UA='MangaReader/0.1.0 (+https://github.com/PanchoFB)'
API=https://api.mangadex.org
curl -sS -A "$UA" "$API/manga?limit=3&order%5BfollowedCount%5D=desc&includes%5B%5D=cover_art" -o mangadex_popular.json
curl -sS -A "$UA" "$API/manga?limit=3&title=frieren&includes%5B%5D=cover_art"                 -o mangadex_search.json
curl -sS -A "$UA" "$API/manga?limit=3&title=zzzznotathing"                                    -o mangadex_search_empty.json
curl -sS -A "$UA" "$API/manga/<id>?includes%5B%5D=cover_art&includes%5B%5D=author"            -o mangadex_details.json
curl -sS -A "$UA" "$API/manga/<id>/feed?limit=5&translatedLanguage%5B%5D=en"                  -o mangadex_feed.json
curl -sS -A "$UA" "$API/at-home/server/<chapterId>"                                           -o mangadex_athome.json
```

Rate limit is 5 requests per second; the calls above are well inside it.
