// Exhaust the heap. Without a per-runtime ceiling this takes the whole
// process down, and with a shared runtime it would take every other source
// with it.
const held = [];
for (;;) { held.push(new Uint8Array(256 * 1024)); }
