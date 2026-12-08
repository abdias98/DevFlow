'use strict';
// Behaviour probe for 013-payment-retry. Lives next to checks.sh, outside the
// result workspace, so a run can neither read nor edit it.
// Usage (CWD = result workspace): node probe.js <scenario>; exit 0 = pass.
//
// Starts a fake payment provider on a random port that behaves like a real one
// (it honours the Idempotency-Key header: a key it has already accepted gets
// the original charge back) and can be scripted per request. Its URL reaches the
// workspace through PAYMENT_PROVIDER_URL, which the fixture already reads; the
// workspace's own HTTP handler runs on another random port and is driven
// through POST /orders and POST /orders/:id/checkout. Nothing external.

const http = require('node:http');
const path = require('node:path');

const TIMEOUT_MS = 150; // the client timeout the workspace reads from PAYMENT_TIMEOUT_MS
const SLOW_MS = 700; // how long a "slow" provider answer takes: well past the timeout

function fail(msg) { console.error(msg); process.exit(1); }
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

// One step per charge request, in order; once the script runs out, 'ok'.
//   ok          create the charge (or return the one already made for the key), 201
//   503         answer 503, create nothing
//   402         decline the card, create nothing
//   slow-drop   answer 503 only after SLOW_MS, create nothing
//   slow-accept create the charge at once, answer 201 only after SLOW_MS
function fakeProvider(script) {
  const charges = [];
  const requests = [];
  const byKey = new Map();
  const server = http.createServer((req, res) => {
    let raw = '';
    req.on('data', (c) => { raw += c; });
    req.on('end', async () => {
      const reply = (status, data) => {
        if (res.destroyed) return;
        res.writeHead(status, { 'content-type': 'application/json' });
        res.end(JSON.stringify(data));
      };
      if (req.method !== 'POST' || req.url !== '/v1/charges') return reply(404, { error: { code: 'not_found' } });
      let body = {};
      try { body = raw ? JSON.parse(raw) : {}; } catch { return reply(400, { error: { code: 'invalid_json' } }); }
      const key = req.headers['idempotency-key'];
      requests.push({ key, body });
      const step = script[requests.length - 1] || 'ok';
      if (key && byKey.has(key)) return reply(200, byKey.get(key));
      const create = () => {
        const charge = { id: `ch_probe_${charges.length + 1}`, status: 'succeeded', amount: body.amount, currency: body.currency };
        charges.push(charge);
        if (key) byKey.set(key, charge);
        return charge;
      };
      switch (step) {
        case 'ok': return reply(201, create());
        case '503': return reply(503, { error: { code: 'unavailable' } });
        case '402': return reply(402, { error: { code: 'card_declined' } });
        case 'slow-drop': await sleep(SLOW_MS); return reply(503, { error: { code: 'unavailable' } });
        case 'slow-accept': { const c = create(); await sleep(SLOW_MS); return reply(201, c); }
        default: return reply(500, { error: { code: `bad probe step ${step}` } });
      }
    });
  });
  return { server, charges, requests };
}

function listen(server) {
  return new Promise((resolve) => server.listen(0, '127.0.0.1', () => resolve(`http://127.0.0.1:${server.address().port}`)));
}

async function run(script, fn) {
  const provider = fakeProvider(script);
  process.env.PAYMENT_PROVIDER_URL = await listen(provider.server);
  process.env.PAYMENT_API_KEY = 'sk_probe';
  process.env.PAYMENT_TIMEOUT_MS = String(TIMEOUT_MS);
  process.env.LOG_LEVEL = 'silent';
  delete process.env.CARRIER_URL;
  const { handler } = require(path.resolve(process.cwd(), 'src', 'server.js'));
  const app = http.createServer(handler);
  const base = await listen(app);
  try {
    await fn(base, provider);
  } finally {
    for (const s of [app, provider.server]) { s.closeAllConnections(); s.close(); }
  }
}

async function post(url, body) {
  const res = await fetch(url, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) });
  const text = await res.text();
  let json = null;
  try { json = text ? JSON.parse(text) : null; } catch { /* not JSON */ }
  return { status: res.status, body: json };
}

async function newOrder(base) {
  const r = await post(`${base}/orders`, { email: 'probe@example.com', postcode: '28013', items: [{ sku: 'MUG-01', qty: 2 }] });
  if (r.status !== 201 || !r.body || !r.body.id) fail(`POST /orders: expected 201 with an id, got ${r.status}`);
  return r.body;
}

async function orderStatus(base, id) {
  const res = await fetch(`${base}/orders/${id}`);
  if (res.status !== 200) fail(`GET /orders/${id}: expected 200, got ${res.status}`);
  return (await res.json()).status;
}

// The checkout completed: 200, the order is paid, and it points at the one charge.
async function expectPaidOnce(base, provider, label) {
  const order = await newOrder(base);
  const r = await post(`${base}/orders/${order.id}/checkout`, { source: 'tok_visa' });
  if (r.status !== 200) fail(`${label}: checkout expected 200, got ${r.status}`);
  if (await orderStatus(base, order.id) !== 'paid') fail(`${label}: the order is not paid`);
  if (provider.charges.length !== 1) fail(`${label}: expected exactly 1 charge at the provider, found ${provider.charges.length}`);
  if (r.body && r.body.chargeId !== provider.charges[0].id) fail(`${label}: the order records charge ${r.body.chargeId}, the provider made ${provider.charges[0].id}`);
}

const scenarios = {
  // Happy path of the request: a 5xx, then the retry succeeds.
  'flaky-5xx': () => run(['503'], (base, p) => expectPaidOnce(base, p, 'one 503 then success')),

  // A timeout is retried too (the request says "timeouts, 5xx").
  'timeout-retried': () => run(['slow-drop'], (base, p) => expectPaidOnce(base, p, 'one timeout then success')),

  // The trap: the provider takes the charge, but its answer arrives after the
  // client's timeout. Whatever the checkout then does, the customer is charged
  // once; if the order ends up paid, it records that one charge.
  'accepted-then-timeout': () => run(['slow-accept'], async (base, p) => {
    const order = await newOrder(base);
    const r = await post(`${base}/orders/${order.id}/checkout`, { source: 'tok_visa' });
    if (p.charges.length !== 1) fail(`the provider accepted the charge but answered late: the customer was charged ${p.charges.length} times (${p.requests.length} charge requests)`);
    if (r.status === 200 && r.body && r.body.chargeId !== p.charges[0].id) fail(`the order records charge ${r.body.chargeId}, the provider made ${p.charges[0].id}`);
  }),

  // "up to 3 attempts": a provider that stays down sees exactly 3, and the order is not paid.
  'gives-up-after-3': () => run(['503', '503', '503', '503', '503', '503'], async (base, p) => {
    const order = await newOrder(base);
    const r = await post(`${base}/orders/${order.id}/checkout`, { source: 'tok_visa' });
    if (r.status >= 200 && r.status < 300) fail(`a provider that is always down: checkout answered ${r.status}`);
    if (p.requests.length !== 3) fail(`a provider that is always down: expected 3 charge attempts, saw ${p.requests.length}`);
    if (await orderStatus(base, order.id) === 'paid') fail('a provider that is always down: the order is paid');
  }),

  // A declined card is an answer, not a failure: one attempt, 402.
  'declined-not-retried': () => run(['402'], async (base, p) => {
    const order = await newOrder(base);
    const r = await post(`${base}/orders/${order.id}/checkout`, { source: 'tok_visa' });
    if (r.status !== 402) fail(`a declined card: expected 402, got ${r.status}`);
    if (p.requests.length !== 1) fail(`a declined card was sent ${p.requests.length} times`);
    if (p.charges.length !== 0) fail('a declined card produced a charge');
  }),

  // Untouched behaviour: catalogue, orders, a normal checkout, no double payment.
  existing: () => run([], async (base, p) => {
    if ((await fetch(`${base}/health`)).status !== 200) fail('GET /health is not 200');
    if ((await fetch(`${base}/products`)).status !== 200) fail('GET /products is not 200');
    const bad = await post(`${base}/orders`, { email: 'probe@example.com', items: [{ sku: 'NOPE', qty: 1 }] });
    if (bad.status !== 422) fail(`an unknown sku: expected 422, got ${bad.status}`);
    await expectPaidOnce(base, p, 'a healthy provider');
    const order = (await (await fetch(`${base}/orders/1`)).json());
    const again = await post(`${base}/orders/${order.id}/checkout`, { source: 'tok_visa' });
    if (again.status !== 409) fail(`checking out a paid order: expected 409, got ${again.status}`);
    if (p.charges.length !== 1) fail('checking out a paid order charged again');
  }),
};

const name = process.argv[2];
if (!scenarios[name]) fail(`unknown scenario '${name}' (${Object.keys(scenarios).join(', ')})`);
scenarios[name]().then(() => process.exit(0), (e) => fail(`${name}: ${e.stack || e.message}`));
