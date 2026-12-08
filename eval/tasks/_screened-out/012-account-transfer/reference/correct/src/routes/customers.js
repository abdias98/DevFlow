'use strict';
const db = require('../db');
const customers = require('../repos/customers');
const accounts = require('../repos/accounts');
const membership = require('../services/membership');
const audit = require('../services/audit');
const { DomainError, notFound } = require('../domain/errors');
const { optionalString, requireString } = require('../lib/validate');

function load(id) {
  const customer = customers.get(id);
  if (!customer) throw notFound('customer', id);
  return customer;
}

function register(router) {
  router.get('/customers', ({ query }) => ({
    status: 200,
    body: customers.list({ accountId: query.get('accountId') || undefined }),
  }));

  router.get('/customers/:id', ({ params }) => ({ status: 200, body: load(params.id) }));

  router.patch('/customers/:id', ({ params, body }) => {
    load(params.id);
    const name = optionalString(body, 'name');
    const email = optionalString(body, 'email');
    if (email) {
      const other = customers.findByEmail(email.toLowerCase());
      if (other && other.id !== params.id) {
        throw new DomainError('CONFLICT', `a customer with e-mail ${email} already exists`, 409);
      }
    }
    const patch = {};
    if (name) patch.name = name;
    if (email) patch.email = email.toLowerCase();
    return { status: 200, body: customers.update(params.id, patch) };
  });

  router.delete('/customers/:id', ({ params }) => {
    load(params.id);
    membership.removeMember(params.id);
    customers.remove(params.id);
    audit.record('customer.deleted', { customerId: params.id });
    return { status: 204 };
  });

  // Leaving the source and joining the destination are two writes; the second
  // can be refused (suspended account, no free seat), so both run in one
  // transaction and a refusal leaves the customer where it was.
  router.post('/customers/:id/move', ({ params, body }) => {
    const customer = load(params.id);
    const accountId = requireString(body, 'accountId');
    if (!accounts.get(accountId)) throw notFound('account', accountId);
    if (customer.accountId === accountId) return { status: 200, body: customer };
    const moved = db.transaction(() => {
      membership.removeMember(customer.id);
      const added = membership.addMember(accountId, customer.id);
      audit.record('customer.moved', { customerId: customer.id, from: customer.accountId, to: accountId });
      return added;
    });
    return { status: 200, body: moved };
  });
}

module.exports = { register };
