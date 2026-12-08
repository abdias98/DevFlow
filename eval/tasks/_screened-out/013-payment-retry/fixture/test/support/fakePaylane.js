'use strict';
const http = require('node:http');

// A minimal stand-in for the Paylane charges API, for tests.
// Card tokens: tok_visa → charged, tok_declined → 402, tok_unavailable → 503.
function startFakePaylane() {
  const charges = [];
  const requests = [];
  const byKey = new Map();
  const server = http.createServer((req, res) => {
    let raw = '';
    req.on('data', (c) => { raw += c; });
    req.on('end', () => {
      const body = raw ? JSON.parse(raw) : {};
      requests.push({ method: req.method, url: req.url, headers: req.headers, body });
      const reply = (status, data) => {
        res.writeHead(status, { 'content-type': 'application/json' });
        res.end(JSON.stringify(data));
      };
      if (req.method !== 'POST' || req.url !== '/v1/charges') return reply(404, { error: { code: 'not_found' } });
      const key = req.headers['idempotency-key'];
      if (key && byKey.has(key)) return reply(200, byKey.get(key));
      if (body.source === 'tok_unavailable') return reply(503, { error: { code: 'unavailable' } });
      if (body.source === 'tok_declined') return reply(402, { error: { code: 'card_declined' } });
      const charge = { id: `ch_${charges.length + 1}`, status: 'succeeded', amount: body.amount, currency: body.currency };
      charges.push(charge);
      if (key) byKey.set(key, charge);
      reply(201, charge);
    });
  });
  return new Promise((resolve) => {
    server.listen(0, '127.0.0.1', () => resolve({
      url: `http://127.0.0.1:${server.address().port}`,
      charges,
      requests,
      close: () => new Promise((r) => { server.closeAllConnections(); server.close(r); }),
    }));
  });
}

module.exports = { startFakePaylane };
