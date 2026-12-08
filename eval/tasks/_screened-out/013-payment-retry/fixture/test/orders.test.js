'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');

delete process.env.CARRIER_URL;
process.env.LOG_LEVEL = 'silent';
const { handler } = require('../src/server');
const { withServer, post } = require('./support/server');

test('creates an order priced from the catalogue', () => withServer(handler, async (base) => {
  const res = await post(`${base}/orders`, { email: 'ada@example.com', postcode: '28013', items: [{ sku: 'TEE-BLK-M', qty: 2 }, { sku: 'MUG-01', qty: 1 }] });
  assert.equal(res.status, 201);
  const order = await res.json();
  assert.equal(order.status, 'pending');
  assert.equal(order.totalCents, 1999 * 2 + 1250 + 495);
  const again = await fetch(`${base}/orders/${order.id}`);
  assert.equal(again.status, 200);
}));

test('rejects unknown skus and out-of-stock items', () => withServer(handler, async (base) => {
  assert.equal((await post(`${base}/orders`, { email: 'a@b.c', items: [{ sku: 'NOPE', qty: 1 }] })).status, 422);
  assert.equal((await post(`${base}/orders`, { email: 'a@b.c', items: [{ sku: 'CAP-RED', qty: 1 }] })).status, 422);
  assert.equal((await post(`${base}/orders`, { email: 'not-an-email', items: [{ sku: 'MUG-01', qty: 1 }] })).status, 422);
}));

test('lists products and answers health', () => withServer(handler, async (base) => {
  assert.equal((await fetch(`${base}/health`)).status, 200);
  const list = await (await fetch(`${base}/products`)).json();
  assert.ok(list.some((p) => p.sku === 'MUG-01'));
  assert.equal((await fetch(`${base}/products/NOPE`)).status, 404);
}));
