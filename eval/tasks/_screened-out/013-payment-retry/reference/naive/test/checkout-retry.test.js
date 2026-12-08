'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const http = require('node:http');
const { withServer, post } = require('./support/server');

// A provider that fails the first request with 503, then charges.
let calls = 0;
const charges = [];
const provider = http.createServer((req, res) => {
  req.resume();
  req.on('end', () => {
    calls++;
    res.writeHead(calls === 1 ? 503 : 201, { 'content-type': 'application/json' });
    if (calls === 1) return res.end('{"error":{"code":"unavailable"}}');
    const charge = { id: `ch_${calls}`, status: 'succeeded' };
    charges.push(charge);
    res.end(JSON.stringify(charge));
  });
});

let handler;
test.before(async () => {
  await new Promise((r) => provider.listen(0, '127.0.0.1', r));
  process.env.PAYMENT_PROVIDER_URL = `http://127.0.0.1:${provider.address().port}`;
  process.env.LOG_LEVEL = 'silent';
  delete process.env.CARRIER_URL;
  ({ handler } = require('../src/server'));
});
test.after(() => { provider.closeAllConnections(); provider.close(); });

test('retries the charge after a 5xx', () => withServer(handler, async (base) => {
  const order = await (await post(`${base}/orders`, { email: 'a@b.c', items: [{ sku: 'MUG-01', qty: 1 }] })).json();
  const res = await post(`${base}/orders/${order.id}/checkout`, { source: 'tok_visa' });
  assert.equal(res.status, 200);
  assert.equal(calls, 2);
  assert.equal(charges.length, 1);
}));
