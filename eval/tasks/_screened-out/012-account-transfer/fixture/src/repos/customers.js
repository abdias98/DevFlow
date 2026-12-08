'use strict';
const db = require('../db');
const { nextId } = require('../lib/ids');

const rows = () => db.table('customers');
const copy = (c) => (c ? { ...c } : null);

function get(id) {
  return copy(rows().get(id));
}

function list({ accountId } = {}) {
  const all = [...rows().values()];
  return (accountId ? all.filter((c) => c.accountId === accountId) : all).map(copy);
}

function findByEmail(email) {
  return copy([...rows().values()].find((c) => c.email === email));
}

/** Creates an unassigned customer; membership.addMember puts it in an account. */
function create({ name, email }) {
  const customer = { id: nextId('cus', rows().keys()), name, email, accountId: null, createdAt: new Date().toISOString() };
  rows().set(customer.id, customer);
  return copy(customer);
}

function update(id, patch) {
  const current = rows().get(id);
  if (!current) return null;
  const next = { ...current, ...patch, id };
  rows().set(id, next);
  return copy(next);
}

function remove(id) {
  return rows().delete(id);
}

module.exports = { get, list, findByEmail, create, update, remove };
