'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const { withServer } = require('./support/server');

test('moves a customer to another account', () => withServer(async (call) => {
  const res = await call('POST', '/customers/cus_001/move', { accountId: 'acc_umbrella' });
  assert.equal(res.status, 200);
  assert.equal(res.body.accountId, 'acc_umbrella');
  assert.ok(!(await call('GET', '/accounts/acc_acme')).body.memberIds.includes('cus_001'));
  assert.ok((await call('GET', '/accounts/acc_umbrella')).body.memberIds.includes('cus_001'));
}));

test('unknown customers and accounts are 404', () => withServer(async (call) => {
  assert.equal((await call('POST', '/customers/cus_999/move', { accountId: 'acc_umbrella' })).status, 404);
  assert.equal((await call('POST', '/customers/cus_001/move', { accountId: 'acc_nope' })).status, 404);
}));
