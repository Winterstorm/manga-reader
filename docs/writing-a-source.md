# Writing a source

A source is JavaScript in a sandbox. It receives a request, asks the host to
fetch things, and returns plain data. It cannot read files, reach the
network directly, see other extensions, or touch anything the user saved.

This document is everything you need. If you find yourself reading the app's
source code to answer a question, that is a defect in this page — please say
so.

## The shape of a package

```
your-package/
├── manifest.json
└── main.js
```

### manifest.json

```json
{
  "manifestVersion": 1,
  "packageId": "io.yourname.yoursite",
  "name": "Your Site",
  "version": "1.0.0",
  "requiredHostApi": "1.0.0",
  "sources": [
    {
      "sourceId": "io.yourname.yoursite.en",
      "name": "Your Site (EN)",
      "language": "en",
      "entry": "main.js",
      "isAdult": false,
      "preferences": [
        { "key": "quality", "type": "select", "label": "Image quality",
          "default": "high", "options": ["high", "data saver"] }
      ]
    }
  ]
}
```

The manifest is read and validated **before any of your code runs**. If it is
wrong, nothing executes.

**`sourceId` is permanent.** It is the only link between a reader's saved
titles and your source. Changing it makes a different source and orphans
their data. If you must change one, declare the move:

```json
"retiredSources": [
  { "retiredSourceId": "io.yourname.yoursite.old",
    "replacementSourceId": "io.yourname.yoursite.en" }
]
```

The host applies each mapping exactly once and moves the reader's settings
across. A mapping pointing at an identifier that does not exist is refused
rather than guessed at, which leaves their data orphaned but intact.

One package may declare many sources — different sites of the same family,
or one site in several languages. Each is enabled and disabled on its own,
and a source nobody has enabled costs nothing: the engine for it never
starts.

### main.js

Register an object named `__source` with six methods. Each returns a promise.

```javascript
globalThis.__source = {
  popular:  function (args) { /* args.cursor */ },
  latest:   function (args) { /* args.cursor */ },
  search:   function (args) { /* args.query, args.filters, args.cursor */ },
  details:  function (args) { /* args.titleId */ },
  chapters: function (args) { /* args.titleId */ },
  pages:    function (args) { /* args.chapterId */ },
};
```

`test/fixtures/extensions/reference/main.js` in this repository is a complete
working example. It is deliberately small enough to read in one sitting.

## What you return

Listings — `popular`, `latest`, `search`:

```javascript
{
  items: [{ titleId, name, coverRef, description, authors: [], tags: [] }],
  hasMore: true,
  nextCursor: '20',        // required when hasMore is true, absent otherwise
}
```

`details` returns one of those entries. `chapters` returns a list:

```javascript
[{ chapterId, number, name, publishedAt, scanlator, language }]
```

`pages` returns a list in reading order:

```javascript
[{ imageUrl, requestHeaders: { Referer: 'https://yoursite/' } }]
```

**Leave out what you do not know.** A chapter with no number, no name or no
date is normal, and `null` is the right answer. Do not invent one: an
invented chapter number sorts a reader's list wrongly, and an invented date
lies to them about what is new. The app expects absence and handles it.

**Do not number your own pages.** The host assigns indices in the order you
return them, so a mistake produces a chapter that fails to open rather than
one that reads out of order.

Everything you return is validated before it becomes data. One bad entry
rejects the whole response rather than letting nine good titles and one
broken one into someone's library.

## What the host gives you

```javascript
host.http.get(url, { headers: {}, kind: 'metadata' | 'pageImage' })
  // -> { status, body, fromCache, isStale }
host.http.post(url, { headers: {}, body, kind })

host.parse.html(source, selector)  // -> [{ tag, text, html, attributes }]
host.parse.json(source)            // -> plain value

host.prefs.get(key)                // your source's settings, nobody else's
host.prefs.set(key, value)

host.meta.apiVersion()
host.meta.log(message)
```

Use `kind: 'pageImage'` for page images. It selects a wider request lane so
the reader can preload; using it for metadata requests instead will get your
source rate-limited, not sped up.

You do not control rate limiting, and you cannot raise it. Declare limits in
the manifest if your site needs *tighter* ones; anything above the host
ceiling is cut down to it and recorded where the user can see it.

## What the host does not give you

No file system. No library, reading progress or downloads. No credentials,
cookies or session tokens — not even for a source that is signed in; the
host attaches those itself and you never see them. No other extension's
anything. No clipboard, camera, location or notifications. No network client
other than `host.http`. No timers that outlive a call. No dynamic code
loading.

This is not a list of things that are discouraged. They are absent, and
reaching for one is recorded in a log the user can read.

## Limits your code runs under

- **A deadline.** Each call has one, five seconds by default. The clock stops
  while the host is fetching on your behalf, so a slow site costs you
  nothing — only your own code counts.
- **A memory ceiling**, 32 MB. Exceeding it ends that call and nothing else.
- **Your own engine.** Nothing you do to a prototype, a global or the heap
  can reach another source.
- **No state between calls.** Anything you need to remember goes in
  `host.prefs`.

## Failing well

Let the host's rejections propagate. When a request fails the host knows
whether the device is offline, the site is throttling, or a sign-in is
needed, and it turns that into something the reader can act on. If you catch
those and throw your own error instead, every one of them becomes "this
source sent something we couldn't read" — which is both untrue and useless
to them.

## Testing yours

Run it against the same contract suite the built-in source passes:

```bash
flutter test test/contract
```

The suite checks the things that are easy to get subtly wrong: that an empty
search is a success and not an error, that paging does not repeat the first
page, that cancelling stops work, and that degenerate chapter data does not
crash anything. If your source passes it, it will behave in the app exactly
as the built-in one does.
