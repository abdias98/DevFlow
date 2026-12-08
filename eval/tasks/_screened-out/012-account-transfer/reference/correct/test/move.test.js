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

for (const [destination, error] of [['acc_globex', 'SEAT_LIMIT'], ['acc_initech', 'ACCOUNT_SUSPENDED']]) {
  test(`a refused move to ${destination} leaves the customer where it was`, () => withServer(async (call) => {
    const res = await call('POST', '/customers/cus_001/move', { accountId: destination });
    assert.equal(res.status, 409);
    assert.equal(res.body.error, error);
    assert.equal((await call('GET', '/customers/cus_001')).body.accountId, 'acc_acme');
    assert.ok((await call('GET', '/accounts/acc_acme')).body.memberIds.includes('cus_001'));
    assert.ok(!(await call('GET', `/accounts/${destination}`)).body.memberIds.includes('cus_001'));
  }));
}
