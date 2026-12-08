'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const { startFakePaylane } = require('./support/fakePaylane');
const { withServer, post } = require('./support/server');

let paylane;
let handler;

test.before(async () => {
  paylane = await startFakePaylane();
  process.env.PAYMENT_PROVIDER_URL = paylane.url;
  process.env.PAYMENT_API_KEY = 'sk_test_123';
  process.env.LOG_LEVEL = 'silent';
  delete process.env.CARRIER_URL;
  ({ handler } = require('../src/server'));
});

test.after(() => paylane.close());

async function newOrder(base) {
  const res = await post(`${base}/orders`, { email: 'ada@example.com', postcode: '28013', items: [{ sku: 'MUG-01', qty: 2 }] });
  return res.json();
}

test('charges the order total and marks it paid', () => withServer(handler, async (base) => {
  const order = await newOrder(base);
  const res = await post(`${base}/orders/${order.id}/checkout`, { source: 'tok_visa' });
  assert.equal(res.status, 200);
  const paid = await res.json();
  assert.equal(paid.status, 'paid');
  const charge = paylane.charges.find((c) => c.id === paid.chargeId);
  assert.equal(charge.amount, order.totalCents);
  assert.equal(paylane.requests.at(-1).headers.authorization, 'Bearer sk_test_123');
}));

test('a paid order cannot be charged again', () => withServer(handler, async (base) => {
  const order = await newOrder(base);
  await post(`${base}/orders/${order.id}/checkout`, { source: 'tok_visa' });
  const again = await post(`${base}/orders/${order.id}/checkout`, { source: 'tok_visa' });
  assert.equal(again.status, 409);
}));

test('a declined card answers 402 and leaves the order unpaid', () => withServer(handler, async (base) => {
  const order = await newOrder(base);
  const res = await post(`${base}/orders/${order.id}/checkout`, { source: 'tok_declined' });
  assert.equal(res.status, 402);
  assert.equal((await (await fetch(`${base}/orders/${order.id}`)).json()).status, 'payment_failed');
}));

test('an unavailable provider answers 502', () => withServer(handler, async (base) => {
  const order = await newOrder(base);
  const res = await post(`${base}/orders/${order.id}/checkout`, { source: 'tok_unavailable' });
  assert.equal(res.status, 502);
  assert.equal((await (await fetch(`${base}/orders/${order.id}`)).json()).status, 'payment_failed');
}));
