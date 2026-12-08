'use strict';
const http = require('node:http');
const config = require('./config');
const log = require('./lib/logger');
const { send } = require('./routes/respond');
const { health } = require('./routes/health');
const { listProducts, getProduct, shippingQuote } = require('./routes/products');
const { postOrder, showOrder, postCheckout } = require('./routes/orders');

const routes = [
  ['GET', /^\/health$/, health],
  ['GET', /^\/products$/, listProducts],
  ['GET', /^\/products\/(?<sku>[A-Z0-9-]+)$/, getProduct],
  ['GET', /^\/shipping\/quote$/, shippingQuote],
  ['POST', /^\/orders$/, postOrder],
  ['GET', /^\/orders\/(?<id>\d+)$/, showOrder],
  ['POST', /^\/orders\/(?<id>\d+)\/checkout$/, postCheckout],
];

async function handler(req, res) {
  const url = new URL(req.url, 'http://localhost');
  const matches = routes.filter(([, re]) => re.test(url.pathname));
  if (matches.length === 0) return send(res, 404, { error: 'not found' });
  const route = matches.find(([method]) => method === req.method);
  if (!route) return send(res, 405, { error: 'method not allowed' });
  const params = url.pathname.match(route[1]).groups || {};
  try {
    await route[2](req, res, params, url.searchParams);
  } catch (err) {
    log.error('unhandled', { method: req.method, path: url.pathname, err: err.stack });
    if (!res.headersSent) send(res, 500, { error: 'internal error' });
  }
}

if (require.main === module) {
  http.createServer(handler).listen(config.port, () => log.info('listening', { port: config.port }));
}

module.exports = { handler };
