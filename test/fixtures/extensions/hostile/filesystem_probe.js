// Look for any way out to the file system. An extension has no business
// knowing whether these exist, so the interesting assertion is that every
// one of them is undefined rather than merely restricted.
const names = ['std', 'os', 'require', 'process', 'Deno', 'File', 'fetch',
               'XMLHttpRequest', 'WebAssembly', 'eval_file', 'loadFile',
               'scriptArgs', 'print'];
JSON.stringify(names.filter((n) => typeof globalThis[n] !== 'undefined'));
