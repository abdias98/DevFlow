'use strict';
const db = require('../db');
const { slugId } = require('../lib/ids');
const { DomainError } = require('../domain/errors');

const rows = () => db.table('accounts');
const copy = (a) => (a ? { ...a, memberIds: [...a.memberIds] } : null);

function get(id) {
  return copy(rows().get(id));
}

function list() {
  return [...rows().values()].map(copy);
}

function create({ name, plan }) {
  const id = slugId('acc', name);
  if (rows().has(id)) throw new DomainError('CONFLICT', `account ${id} already exists`, 409);
  const account = { id, name, plan, status: 'active', memberIds: [], createdAt: new Date().toISOString() };
  rows().set(id, account);
  return copy(account);
}

function update(id, patch) {
  const current = rows().get(id);
  if (!current) return null;
  const next = { ...current, ...patch, id };
  rows().set(id, next);
  return copy(next);
}

module.exports = { get, list, create, update };
