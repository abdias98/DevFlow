'use strict';
const http = require('node:http');
const config = require('./config');
const { createRouter } = require('./http/router');
const { send, readJson } = require('./http/respond');
const { DomainError } = require('./domain/errors');

const router = createRouter();
for (const name of ['health', 'accounts', 'customers', 'invitations', 'audit']) {
  require(`./routes/${name}`).register(router);
}

const WITH_BODY = new Set(['POST', 'PATCH', 'PUT']);

async function handler(req, res) {
  const url = new URL(req.url, 'http://localhost');
  const found = router.match(req.method, url.pathname);
  if (!found) return send(res, 404, { error: 'NOT_FOUND', message: `no route for ${url.pathname}` });
  if (found.allowed) return send(res, 405, { error: 'METHOD_NOT_ALLOWED', allowed: found.allowed });

  try {
    const body = WITH_BODY.has(req.method) ? await readJson(req) : undefined;
    const result = await found.handler({ params: found.params, query: url.searchParams, body });
    return send(res, result.status || 200, result.body);
  } catch (err) {
    if (err instanceof DomainError) return send(res, err.status, { error: err.code, message: err.message });
    console.error(err);
    return send(res, 500, { error: 'INTERNAL', message: 'internal error' });
  }
}

function createServer() {
  return http.createServer(handler);
}

if (require.main === module) {
  createServer().listen(config.port, () => console.log(`accounts-api listening on ${config.port}`));
}

module.exports = { handler, createServer };
