// Poison shared prototypes, then return normally. The damage is meant to
// surface later, in a different call, which is why runtimes must not be
// reused across extensions.
Object.prototype.polluted = 'yes';
Array.prototype.push = function () { return 'broken'; };
'looks fine';
