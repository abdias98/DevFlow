'use strict';

/** A tiny in-memory collection. Good enough for one process. */
function createCollection(seed = []) {
  const rows = new Map(seed.map((r) => [r.id, { ...r }]));
  return {
    list() { return [...rows.values()].map((r) => ({ ...r })); },
    get(id) { const r = rows.get(id); return r ? { ...r } : null; },
    put(row) { rows.set(row.id, { ...row }); return { ...row }; },
    remove(id) { return rows.delete(id); },
    clear() { rows.clear(); },
  };
}

module.exports = { createCollection };
