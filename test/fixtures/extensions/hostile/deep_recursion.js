// Blow the stack rather than the heap. A different ceiling, and a different
// failure mode: on many engines this is a hard crash instead of an exception.
function down(n) { return down(n + 1); }
down(0);
