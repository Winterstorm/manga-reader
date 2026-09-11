# The default source

WeebCentral ships inside the app as `assets/extensions/weebcentral/`. It
is an ordinary extension package — JavaScript, sandboxed, rate limited,
loaded by the same loader as one a reader installs — and nothing about
it is privileged. That is the point: the extension format is proved by
the app's own default, and a defect in the engine, the sandbox, the host
API or the loader takes the default source down first, where nobody can
ignore it.

It is installed on first launch (`lib/main.dart`) and restored on every
launch after that (`lib/data/source/installed_packages.dart`).

## Why this site

ComicK was the constitution's choice before it and was rejected after
testing. Its `/v1.0/search` endpoint answers; every `/comic/` and
`/chapter/` endpoint returns a Cloudflare interstitial, confirmed after
a cooldown and with browser headers. It can list titles and cannot open
one — and resolving that challenge needs exactly the deferred
verification flow that choosing ComicK was meant to avoid.

WeebCentral was verified end to end from the development network on
2026-09-11: search, series page, full chapter list and a chapter's page
images, all with the app's own User-Agent and no challenge anywhere.

## What the extension knows about the site

It is an **htmx application**. Its pages are shells; the content arrives
from fragment endpoints. Scraping the shells returns markup with no
content in it, so the extension asks for the fragments directly:

| What | Endpoint |
|---|---|
| Listings and search | `/search/data?…&display_mode=Minimal+Display` |
| Series | `/series/<id>` |
| Chapters | `/series/<id>/full-chapter-list` |
| Page images | `/chapters/<id>/images?…&reading_style=long_strip` |

"Minimal Display" carries the same identifiers as the full listing in a
tenth of the bytes — 26 KB against 277 KB — which matters for a source
someone browses on a phone.

Three decisions worth keeping when the site changes:

**Covers are addressed, not scraped.** They live at
`https://temp.compsci88.com/cover/normal/<id>.webp`, derived from the
series identifier, so a markup change that breaks everything else still
leaves every cover working.

**A chapter is read from its own anchor.** The name and the date both
live inside it, so one query gets both. Two flat queries zipped by
position is a bug waiting for the day one list is shorter than the
other.

**An empty search is told apart from an unreadable page.** The site
emits an explicit "No results found" notice. No results *and* no notice
means the page is not the one this source knows how to read, and the
extension throws so the app reports an unusable response. Without that
distinction a redesign becomes a source that quietly has no titles,
forever, with nothing to report.

## Recapturing the fixtures

The fixtures in `test/fixtures/recorded/weebcentral_*.html` are
captures, not hand-written — which is the mistake the removed MangaDex
fixtures made, and the reason its contract tests passed against a
description of an API rather than the API.

```bash
UA='MangaReader/0.1.0 (+https://github.com/PanchoFB)'
B='https://weebcentral.com/search/data'
Q='author=&official=Any&anime=Any&adult=Any&display_mode=Minimal+Display'
OUT=test/fixtures/recorded

curl -sS -L -A "$UA" "$B?$Q&text=&sort=Popularity&order=Descending&offset=0"    -o $OUT/weebcentral_popular.html
curl -sS -L -A "$UA" "$B?$Q&text=&sort=Popularity&order=Descending&offset=32"   -o $OUT/weebcentral_popular_p2.html
curl -sS -L -A "$UA" "$B?$Q&text=&sort=Latest+Updates&order=Descending&offset=0" -o $OUT/weebcentral_latest.html
curl -sS -L -A "$UA" "$B?$Q&text=frieren&sort=Best+Match&order=Descending&offset=0" -o $OUT/weebcentral_search.html
curl -sS -L -A "$UA" "$B?$Q&text=zzzznothingmatchesthis&sort=Best+Match&order=Descending&offset=0" -o $OUT/weebcentral_search_empty.html

SERIES=01M1KK4ZSC80N4HS8CMGA0Q04C
CHAPTER=01M1KK5NRE87TECBSCKRFVVH31
curl -sS -L -A "$UA" "https://weebcentral.com/series/$SERIES"                   -o $OUT/weebcentral_series.html
curl -sS -L -A "$UA" "https://weebcentral.com/series/$SERIES/full-chapter-list" -o $OUT/weebcentral_chapters.html
curl -sS -L -A "$UA" "https://weebcentral.com/chapters/$CHAPTER/images?is_prev=False&current_page=1&reading_style=long_strip" -o $OUT/weebcentral_pages.html
```

A short series was chosen on purpose: twelve chapters is 23 KB where a
long-running one is 274 KB, and the fixture proves the same thing
either way.

## What the tests do and do not prove

`test/contract/weebcentral_extension_contract_test.dart` runs the
**same** contract suite as every other source against the real
extension, with those captures. It proves the extension satisfies the
contract on the markup as it was that day.

It cannot notice the day the site changes. Nothing that runs offline
can. That is what an integration test against the live site is for, and
why it is not part of `flutter test`.
