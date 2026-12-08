'use strict';
const { seed } = require('./seed');

const TABLES = ['accounts', 'customers', 'invitations', 'audit'];

let tables;

function reset() {
  tables = Object.fromEntries(TABLES.map((name) => [name, new Map()]));
  seed(tables);
}

function table(name) {
  const t = tables[name];
  if (!t) throw new Error(`unknown table ${name}`);
  return t;
}

function snapshot() {
  return Object.fromEntries(
    Object.entries(tables).map(([name, rows]) => [
      name,
      new Map([...rows].map(([id, row]) => [id, structuredClone(row)])),
    ]),
  );
}

/**
 * Runs fn; if it throws, every table is restored to what it was before fn
 * started and the error is rethrown. fn must be synchronous.
 */
function transaction(fn) {
  const before = snapshot();
  try {
    return fn();
  } catch (err) {
    tables = before;
    throw err;
  }
}

reset();

module.exports = { table, transaction, reset };
