'use strict';
const http = require('node:http');
const { sendJson, createLogger } = require('../shared');
const health = require('./routes/health');
const reminders = require('./routes/reminders');

const log = createLogger('api');
const routes = [health, reminders];

async function handler(req, res) {
  const url = new URL(req.url, 'http://localhost');
  for (const route of routes) {
    const match = route.match(req.method, url.pathname);
    if (!match) continue;
    try {
      return await route.handle(req, res, match);
    } catch (err) {
      log.error('unhandled error', { path: url.pathname, err: err.message });
      return sendJson(res, 500, { error: 'internal error' });
    }
  }
  return sendJson(res, 404, { error: 'not found' });
}

if (require.main === module) {
  const port = Number(process.env.PORT) || 3000;
  http.createServer(handler).listen(port, () => log.info('listening', { port }));
}

module.exports = { handler };
