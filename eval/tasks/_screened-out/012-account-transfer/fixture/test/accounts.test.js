'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const { withServer } = require('./support/server');

test('lists the seeded accounts with their seat usage', () => withServer(async (call) => {
  const { status, body } = await call('GET', '/accounts');
  assert.equal(status, 200);
  const acme = body.find((a) => a.id === 'acc_acme');
  assert.deepEqual(acme.seats, { used: 3, limit: 10 });
}));

test('creates an account on a known plan', () => withServer(async (call) => {
  const created = await call('POST', '/accounts', { name: 'Stark Industries', plan: 'starter' });
  assert.equal(created.status, 201);
  assert.equal(created.body.id, 'acc_stark-industries');
  assert.deepEqual(created.body.seats, { used: 0, limit: 3 });
  assert.equal((await call('POST', '/accounts', { name: 'X', plan: 'gold' })).status, 422);
}));

test('creates a customer inside an account', () => withServer(async (call) => {
  const res = await call('POST', '/accounts/acc_umbrella/customers', { name: 'Jill Valentine', email: 'jill@umbrella.test' });
  assert.equal(res.status, 201);
  assert.equal(res.body.accountId, 'acc_umbrella');
  const account = await call('GET', '/accounts/acc_umbrella');
  assert.ok(account.body.memberIds.includes(res.body.id));
}));

test('a full account refuses a new customer and keeps no trace of it', () => withServer(async (call) => {
  const res = await call('POST', '/accounts/acc_globex/customers', { name: 'Homer', email: 'homer@globex.test' });
  assert.equal(res.status, 409);
  assert.equal(res.body.error, 'SEAT_LIMIT');
  const all = await call('GET', '/customers');
  assert.ok(!all.body.some((c) => c.email === 'homer@globex.test'));
}));

test('a suspended account refuses a new customer', () => withServer(async (call) => {
  const res = await call('POST', '/accounts/acc_initech/customers', { name: 'Milton', email: 'milton@initech.test' });
  assert.equal(res.status, 409);
  assert.equal(res.body.error, 'ACCOUNT_SUSPENDED');
}));

test('suspends and reactivates an account', () => withServer(async (call) => {
  assert.equal((await call('POST', '/accounts/acc_acme/suspend')).body.status, 'suspended');
  assert.equal((await call('POST', '/accounts/acc_acme/reactivate')).body.status, 'active');
  assert.equal((await call('POST', '/accounts/acc_nope/suspend')).status, 404);
}));
