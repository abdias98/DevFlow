'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const { withServer } = require('./support/server');

test('gets one customer', () => withServer(async (call) => {
  const res = await call('GET', '/customers/cus_001');
  assert.equal(res.status, 200);
  assert.equal(res.body.accountId, 'acc_acme');
  assert.equal((await call('GET', '/customers/cus_999')).status, 404);
}));

test('filters customers by account', () => withServer(async (call) => {
  const res = await call('GET', '/customers?accountId=acc_globex');
  assert.deepEqual(res.body.map((c) => c.id).sort(), ['cus_004', 'cus_005']);
}));

test('updates a customer name and e-mail', () => withServer(async (call) => {
  const res = await call('PATCH', '/customers/cus_002', { name: 'A. M. Turing', email: 'AMT@acme.test' });
  assert.equal(res.status, 200);
  assert.equal(res.body.email, 'amt@acme.test');
  const clash = await call('PATCH', '/customers/cus_002', { email: 'ada@acme.test' });
  assert.equal(clash.status, 409);
}));

test('deleting a customer frees its seat', () => withServer(async (call) => {
  assert.equal((await call('DELETE', '/customers/cus_004')).status, 204);
  assert.equal((await call('GET', '/customers/cus_004')).status, 404);
  const globex = await call('GET', '/accounts/acc_globex');
  assert.deepEqual(globex.body.memberIds, ['cus_005']);
  assert.equal(globex.body.seats.used, 2);
}));
