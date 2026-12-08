'use strict';

// In-memory tables. Production uses Postgres behind the same interface.

function table(seed = []) {
  const rows = new Map(seed.map((r) => [r.id, { ...r }]));
  let nextId = seed.reduce((m, r) => Math.max(m, Number(r.id) || 0), 0) + 1;
  return {
    all: () => [...rows.values()].map((r) => ({ ...r })),
    get: (id) => (rows.has(id) ? { ...rows.get(id) } : undefined),
    insert(row) {
      const id = row.id ?? String(nextId++);
      const stored = { ...row, id };
      rows.set(id, stored);
      return { ...stored };
    },
    update(id, changes) {
      if (!rows.has(id)) return undefined;
      const stored = { ...rows.get(id), ...changes, id };
      rows.set(id, stored);
      return { ...stored };
    },
  };
}

const products = table([
  { id: 'TEE-BLK-M', name: 'T-shirt, black, M', priceCents: 1999, stock: 40 },
  { id: 'TEE-WHT-M', name: 'T-shirt, white, M', priceCents: 1999, stock: 25 },
  { id: 'MUG-01', name: 'Mug', priceCents: 1250, stock: 100 },
  { id: 'CAP-RED', name: 'Cap, red', priceCents: 2400, stock: 0 },
]);

const orders = table();

module.exports = { products, orders, table };
