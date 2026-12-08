'use strict';

const counters = new Map();

// Sequential, human-readable ids: cus_009, inv_002 ...
function nextId(prefix, existing) {
  let n = counters.get(prefix) || 0;
  for (const id of existing) {
    const m = id.match(/_(\d+)$/);
    if (m && Number(m[1]) > n) n = Number(m[1]);
  }
  n += 1;
  counters.set(prefix, n);
  return `${prefix}_${String(n).padStart(3, '0')}`;
}

function slugId(prefix, name) {
  return `${prefix}_${String(name).toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '')}`;
}

module.exports = { nextId, slugId };
