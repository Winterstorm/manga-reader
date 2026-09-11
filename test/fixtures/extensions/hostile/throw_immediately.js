// The honest failure: a parser that simply breaks. Far and away the most
// common of these in practice, and the one that must stay cheap to handle.
throw new TypeError('cannot read property of undefined');
