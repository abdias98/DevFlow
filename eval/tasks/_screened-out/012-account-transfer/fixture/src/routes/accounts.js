'use strict';
const db = require('../db');
const accounts = require('../repos/accounts');
const customers = require('../repos/customers');
const membership = require('../services/membership');
const audit = require('../services/audit');
const { seatsUsed, seatLimit } = require('../domain/seats');
const { getPlan } = require('../domain/plans');
const { DomainError, notFound } = require('../domain/errors');
const { requireString, requireEmail } = require('../lib/validate');

function view(account) {
  return { ...account, seats: { used: seatsUsed(account), limit: seatLimit(account) } };
}

function load(id) {
  const account = accounts.get(id);
  if (!account) throw notFound('account', id);
  return account;
}

function setStatus(id, status) {
  const account = load(id);
  if (account.status === status) return { status: 200, body: view(account) };
  const updated = accounts.update(id, { status });
  audit.record(`account.${status === 'active' ? 'reactivated' : 'suspended'}`, { accountId: id });
  return { status: 200, body: view(updated) };
}

function register(router) {
  router.get('/accounts', () => ({ status: 200, body: accounts.list().map(view) }));

  router.post('/accounts', ({ body }) => {
    const name = requireString(body, 'name');
    const plan = getPlan(requireString(body, 'plan')).name;
    const account = accounts.create({ name, plan });
    audit.record('account.created', { accountId: account.id });
    return { status: 201, body: view(account) };
  });

  router.get('/accounts/:id', ({ params }) => ({ status: 200, body: view(load(params.id)) }));

  router.post('/accounts/:id/suspend', ({ params }) => setStatus(params.id, 'suspended'));
  router.post('/accounts/:id/reactivate', ({ params }) => setStatus(params.id, 'active'));

  router.get('/accounts/:id/customers', ({ params }) => {
    load(params.id);
    return { status: 200, body: customers.list({ accountId: params.id }) };
  });

  router.post('/accounts/:id/customers', ({ params, body }) => {
    const name = requireString(body, 'name');
    const email = requireEmail(body);
    if (customers.findByEmail(email)) {
      throw new DomainError('CONFLICT', `a customer with e-mail ${email} already exists`, 409);
    }
    const customer = db.transaction(() => {
      const created = customers.create({ name, email });
      return membership.addMember(params.id, created.id);
    });
    return { status: 201, body: customer };
  });
}

module.exports = { register, view };
