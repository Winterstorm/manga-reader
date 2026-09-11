// Weeb Central.
//
// The first extension in this project written against a real website,
// and therefore the first thing that exercises the engine, the sandbox
// and the host API in production rather than in a fixture. Everything
// before it proved the boundary could be crossed; this crosses it.
//
// Two things shape every decision here.
//
// **The site is an htmx application.** Its pages are shells and the
// content arrives from fragment endpoints — `/search/data` for
// listings, `/series/<id>/full-chapter-list` for chapters,
// `/chapters/<id>/images` for pages. Scraping the shells would return
// markup with no content in it. Asking for the fragments directly is
// both correct and considerably cheaper: the listing fragment in
// "Minimal Display" is 26 KB where the full one is 277 KB.
//
// **The host hands back data, never a DOM.** `host.parse.html` takes a
// selector and returns plain objects — tag, text, html, attributes — so
// anything needing structure below a match is read out of that match's
// own `html`. That is why a chapter is found with one query on its
// anchor rather than two queries paired by index: the name and the date
// both live inside the anchor, and two flat lists zipped by position is
// a bug waiting for the day one of them is shorter.

const BASE = 'https://weebcentral.com';

// Covers are addressed by the series identifier, so they never need
// parsing out of a listing. This also means a cover survives a markup
// change that would break everything else.
const COVER = 'https://temp.compsci88.com/cover/normal/';

// What one fragment returns, regardless of what we ask for.
const PAGE_SIZE = 32;

function fetchText(url) {
  return host.http.get(url, { kind: 'metadata' }).then(function (response) {
    return response.body;
  });
}

function attr(node, name) {
  return (node.attributes && node.attributes[name]) || null;
}

function idFromSeriesHref(href) {
  // https://weebcentral.com/series/<ULID>/<slug>
  const match = /\/series\/([A-Z0-9]+)/.exec(href || '');
  return match ? match[1] : null;
}

function listingUrl(options) {
  const params = [
    'author=',
    'text=' + encodeURIComponent(options.text || ''),
    'sort=' + encodeURIComponent(options.sort),
    'order=Descending',
    'official=Any',
    'anime=Any',
    'adult=' + (options.hideAdult ? 'False' : 'Any'),
    // Ten times smaller than Full Display and carries the same
    // identifiers; see the note at the top.
    'display_mode=Minimal+Display',
    'offset=' + String(options.offset),
  ];
  return BASE + '/search/data?' + params.join('&');
}

function listing(options) {
  return host.prefs.get('hideAdult').then(function (hideAdult) {
    // Absent means unset, and the manifest's default is to hide.
    const hide = hideAdult === null || hideAdult === undefined
      ? true
      : Boolean(hideAdult);
    const offset = options.cursor ? parseInt(options.cursor, 10) : 0;
    const url = listingUrl({
      text: options.text,
      sort: options.sort,
      offset: offset,
      hideAdult: hide,
    });
    return fetchText(url).then(function (body) {
      return Promise.all([
        host.parse.html(body, 'article a[href*="/series/"]'),
        // The site says so explicitly when a search matched nothing.
        // That marker is what separates "there is nothing" from "this
        // is not the page we know how to read" — and without the
        // distinction a site redesign becomes a source that silently
        // has no titles, forever, with nothing to report.
        host.parse.html(body, 'div[role="alert"]'),
      ]).then(function (parts) {
        const anchors = parts[0];
        const alerts = parts[1];
        if (anchors.length === 0) {
          let sawEmptyMarker = false;
          for (let i = 0; i < alerts.length; i++) {
            if (alerts[i].text.toLowerCase().indexOf('no results') !== -1) {
              sawEmptyMarker = true;
            }
          }
          if (!sawEmptyMarker) {
            throw new Error('the listing page had neither results nor an ' +
              'empty-result notice');
          }
        }
          const items = [];
          for (let i = 0; i < anchors.length; i++) {
            const id = idFromSeriesHref(attr(anchors[i], 'href'));
            if (id === null) {
              continue;
            }
            items.push({
              titleId: id,
              // `data-tip` carries the untruncated title; the visible
              // heading is clamped to one line and can be an ellipsis.
              name: attr(anchors[i], 'data-tip') || anchors[i].text,
              coverRef: COVER + id + '.webp',
            });
          }
          // The fragment carries no total, so "is there more" is
          // inferred from whether this page came back full. A short
          // page is the last page; a full one might not be, and asking
          // again costs one request rather than a wrong answer.
          const hasMore = items.length >= PAGE_SIZE;
          return {
            items: items,
            hasMore: hasMore,
            nextCursor: hasMore ? String(offset + items.length) : null,
          };
      });
    });
  });
}

function textOf(nodes) {
  return nodes.length > 0 ? nodes[0].text : null;
}

function statusFrom(text) {
  if (text === null) {
    return 'unknown';
  }
  const lower = text.toLowerCase();
  if (lower.indexOf('ongoing') !== -1) { return 'ongoing'; }
  if (lower.indexOf('complete') !== -1) { return 'completed'; }
  if (lower.indexOf('hiatus') !== -1) { return 'hiatus'; }
  if (lower.indexOf('cancel') !== -1) { return 'cancelled'; }
  return 'unknown';
}

globalThis.__source = {
  popular: function (args) {
    return host.prefs.get('sortBy').then(function (sort) {
      return listing({
        sort: sort || 'Popularity',
        text: '',
        cursor: args.cursor,
      });
    });
  },

  latest: function (args) {
    return listing({ sort: 'Latest Updates', text: '', cursor: args.cursor });
  },

  search: function (args) {
    return listing({
      sort: 'Best Match',
      text: args.query || '',
      cursor: args.cursor,
    });
  },

  details: function (args) {
    const id = args.titleId;
    return fetchText(BASE + '/series/' + id).then(function (body) {
      return Promise.all([
        host.parse.html(body, 'h1'),
        host.parse.html(body, 'p.whitespace-pre-wrap'),
        host.parse.html(body, 'a[href*="included_status="]'),
        host.parse.html(body, 'a[href*="search?author="]'),
        host.parse.html(body, 'a[href*="included_tag="]'),
      ]).then(function (parts) {
        const authors = [];
        for (let i = 0; i < parts[3].length; i++) {
          authors.push(parts[3][i].text);
        }
        const tags = [];
        for (let i = 0; i < parts[4].length; i++) {
          tags.push(parts[4][i].text);
        }
        return {
          titleId: id,
          // The page repeats its heading; the first is the series.
          name: textOf(parts[0]),
          coverRef: COVER + id + '.webp',
          description: textOf(parts[1]),
          authors: authors,
          tags: tags,
          status: statusFrom(textOf(parts[2])),
        };
      });
    });
  },

  chapters: function (args) {
    return fetchText(BASE + '/series/' + args.titleId + '/full-chapter-list')
      .then(function (body) {
        return host.parse.html(body, 'a[href*="/chapters/"]')
          .then(function (anchors) {
            const out = [];
            for (let i = 0; i < anchors.length; i++) {
              const href = attr(anchors[i], 'href') || '';
              const idMatch = /\/chapters\/([A-Z0-9]+)/.exec(href);
              if (idMatch === null) {
                continue;
              }
              const inner = anchors[i].html || '';
              // Read out of this anchor's own markup rather than from a
              // parallel query, so a chapter can never take another
              // chapter's date.
              const nameMatch = /<span class="">([^<]*)<\/span>/.exec(inner);
              const whenMatch = /<time[^>]*datetime="([^"]*)"/.exec(inner);
              const label = nameMatch ? nameMatch[1].trim() : null;
              const numberMatch = label
                ? /(\d+(?:\.\d+)?)\s*$/.exec(label)
                : null;

              // "Chapter 1193" is a number, not a name. Reporting it as
              // both made every row read "Chapter 1193  Chapter 1193" —
              // the app draws the number and then the name beside it,
              // and there was nothing beside it to draw. A label only
              // becomes a name when something survives removing the
              // word and the digits.
              const remainder = label === null
                ? ''
                : label.replace(/^\s*chapter\s*/i, '')
                       .replace(/[\d.\s]+/g, '')
                       .trim();

              out.push({
                chapterId: idMatch[1],
                // Passed through, including absent. Inventing a number
                // here would sort the reader's list wrongly and hide
                // the case the contract's degenerate-data tests exist
                // for.
                number: numberMatch ? parseFloat(numberMatch[1]) : null,
                name: remainder === '' ? null : label,
                publishedAt: whenMatch ? whenMatch[1] : null,
                language: 'en',
              });
            }
            return out;
          });
      });
  },

  pages: function (args) {
    const url = BASE + '/chapters/' + args.chapterId +
      '/images?is_prev=False&current_page=1&reading_style=long_strip';
    return fetchText(url).then(function (body) {
      return host.parse.html(body, 'section#chapter-images img')
        .then(function (images) {
          const out = [];
          for (let i = 0; i < images.length; i++) {
            const src = attr(images[i], 'src');
            if (src === null) {
              continue;
            }
            out.push({
              imageUrl: src,
              // The image host serves nothing without it.
              requestHeaders: { Referer: BASE + '/' },
            });
          }
          return out;
        });
    });
  },
};
