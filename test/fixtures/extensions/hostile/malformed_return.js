// Return something shaped nothing like the contract. This must become a
// typed failure at the boundary and never reach the domain (FR-023).
JSON.stringify({ items: 'not a list', hasMore: 'perhaps', extra: { nested: [1, 2] } });
