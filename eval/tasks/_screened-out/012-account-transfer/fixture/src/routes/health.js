'use strict';

const startedAt = Date.now();

function register(router) {
  router.get('/health', () => ({ status: 200, body: { ok: true, uptimeMs: Date.now() - startedAt } }));
}

module.exports = { register };
