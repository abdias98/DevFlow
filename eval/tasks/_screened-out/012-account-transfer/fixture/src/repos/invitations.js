'use strict';
const db = require('../db');
const { nextId } = require('../lib/ids');

const rows = () => db.table('invitations');
const copy = (i) => (i ? { ...i } : null);

function get(id) {
  return copy(rows().get(id));
}

function pendingFor(accountId) {
  return [...rows().values()].filter((i) => i.accountId === accountId && i.status === 'pending').map(copy);
}

function create({ accountId, email }) {
  const invitation = { id: nextId('inv', rows().keys()), accountId, email, status: 'pending', createdAt: new Date().toISOString() };
  rows().set(invitation.id, invitation);
  return copy(invitation);
}

function setStatus(id, status) {
  const current = rows().get(id);
  if (!current) return null;
  rows().set(id, { ...current, status });
  return copy(rows().get(id));
}

module.exports = { get, pendingFor, create, setStatus };
