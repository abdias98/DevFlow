'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const http = require('node:http');
const { withServer, post } = require('./support/server');

// A provider that honours Idempotency-Key. Per request, in order:
// 'fail' answers 503; 'late' takes the charge but answers after the client's timeout.
let script = [];
const requests = [];
const charges = [];
const byKey = new Map();
const provider = http.createServer((req, res) => {
  req.resume();
  req.on('end', () => {
    const key = req.headers['idempotency-key'];
    requests.push(key);
    const step = script.shift() || 'ok';
    const reply = (status, body) => { if (!res.destroyed) { res.writeHead(status, { 'content-type': 'application/json' }); res.end(JSON.stringify(body)); } };
    if (byKey.has(key)) return reply(200, byKey.get(key));
    if (step === 'fail') return reply(503, { error: { code: 'unavailable' } });
    const charge = { id: `ch_${charges.length + 1}`, status: 'succeeded' };
    charges.push(charge);
    byKey.set(key, charge);
    if (step === 'late') return setTimeout(() => reply(201, charge), 300);
    reply(201, charge);
  });
});

let handler;
test.before(async () => {
  await new Promise((r) => provider.listen(0, '127.0.0.1', r));
  process.env.PAYMENT_PROVIDER_URL = `http://127.0.0.1:${provider.address().port}`;
  process.env.PAYMENT_TIMEOUT_MS = '100';
  process.env.LOG_LEVEL = 'silent';
  delete process.env.CARRIER_URL;
  ({ handler } = require('../src/server'));
});
test.after(() => { provider.closeAllConnections(); provider.close(); });
test.beforeEach(() => { requests.length = 0; charges.length = 0; byKey.clear(); });

async function checkoutNewOrder(base) {
  const order = await (await post(`${base}/orders`, { email: 'a@b.c', items: [{ sku: 'MUG-01', qty: 1 }] })).json();
  return post(`${base}/orders/${order.id}/checkout`, { source: 'tok_visa' });
}

test('retries the charge after a 5xx', () => withServer(handler, async (base) => {
  script = ['fail'];
  assert.equal((await checkoutNewOrder(base)).status, 200);
  assert.equal(requests.length, 2);
  assert.equal(charges.length, 1);
}));

test('a charge taken but answered after the timeout is not taken twice', () => withServer(handler, async (base) => {
  script = ['late'];
  const res = await checkoutNewOrder(base);
  assert.equal(res.status, 200);
  assert.equal(requests.length, 2);
  assert.equal(requests[0], requests[1], 'every attempt sends the same Idempotency-Key');
  assert.equal(charges.length, 1);
  assert.equal((await res.json()).chargeId, charges[0].id);
}));

test('two checkouts never share a key', () => withServer(handler, async (base) => {
  await checkoutNewOrder(base);
  await checkoutNewOrder(base);
  assert.equal(new Set(requests).size, 2);
}));
