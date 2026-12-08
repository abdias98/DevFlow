'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const { withServer } = require('./support/server');

test('an invitation takes a seat until it is revoked', () => withServer(async (call) => {
  const inv = await call('POST', '/accounts/acc_umbrella/invitations', { email: 'chris@umbrella.test' });
  assert.equal(inv.status, 201);
  assert.equal((await call('GET', '/accounts/acc_umbrella')).body.seats.used, 2);
  await call('POST', `/invitations/${inv.body.id}/revoke`);
  assert.equal((await call('GET', '/accounts/acc_umbrella')).body.seats.used, 1);
}));

test('a full account cannot invite', () => withServer(async (call) => {
  const res = await call('POST', '/accounts/acc_globex/invitations', { email: 'lisa@globex.test' });
  assert.equal(res.status, 409);
}));

test('revoking twice is a conflict', () => withServer(async (call) => {
  assert.equal((await call('POST', '/invitations/inv_002/revoke')).status, 409);
  assert.equal((await call('POST', '/invitations/inv_404/revoke')).status, 404);
}));
