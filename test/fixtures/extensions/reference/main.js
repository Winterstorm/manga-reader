// The reference extension.
//
// It is synthetic on purpose (FR-029): a real site in a contract test is a
// network test in disguise, and the point of this package is to prove the
// contract can be satisfied by something other than the built-in source, not
// to prove any particular website still exists.
//
// It is written the way a real extension would be — every request goes
// through host.http, every answer is built from what came back — so that the
// contract suite exercises the actual boundary rather than a shortcut.

const BASE = 'https://reference.invalid';

function get(path) {
  return host.http.get(BASE + path, { kind: 'metadata' })
    .then(function (response) { return JSON.parse(response.body); });
}

function toTitle(entry) {
  return {
    titleId: entry.id,
    name: entry.name,
    coverRef: BASE + '/cover/' + entry.id + '.jpg',
    description: entry.description,
    authors: entry.authors || [],
    tags: entry.tags || [],
  };
}

function listing(path, cursor) {
  const offset = cursor ? parseInt(cursor, 10) : 0;
  // The separator depends on whether the path already carries a query.
  const join = path.indexOf('?') === -1 ? '?' : '&';
  return get(path + join + 'offset=' + offset).then(function (doc) {
    const items = doc.items.map(toTitle);
    const hasMore = offset + items.length < doc.total;
    return {
      items: items,
      hasMore: hasMore,
      nextCursor: hasMore ? String(offset + items.length) : null,
    };
  });
}

globalThis.__source = {
  popular: function (args) { return listing('/popular', args.cursor); },
  latest: function (args) { return listing('/latest', args.cursor); },

  search: function (args) {
    return listing('/search?q=' + encodeURIComponent(args.query || ''),
                   args.cursor);
  },

  details: function (args) {
    return get('/title/' + args.titleId).then(toTitle);
  },

  chapters: function (args) {
    return get('/title/' + args.titleId + '/chapters').then(function (doc) {
      return doc.chapters.map(function (c) {
        return {
          chapterId: c.id,
          // Deliberately passes through whatever the source said, including
          // nothing at all. Inventing a number here would hide the very case
          // the contract's degenerate-data tests exist for.
          number: c.number,
          name: c.title,
          publishedAt: c.publishedAt,
          scanlator: c.group,
          language: c.lang,
        };
      });
    });
  },

  pages: function (args) {
    return get('/chapter/' + args.chapterId + '/pages').then(function (doc) {
      return doc.files.map(function (f) {
        return {
          imageUrl: BASE + '/img/' + doc.hash + '/' + f,
          requestHeaders: { Referer: BASE + '/' },
        };
      });
    });
  },
};
