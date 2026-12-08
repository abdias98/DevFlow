'use strict';
const { sendJson } = require('../../shared');

const startedAt = Date.now();

module.exports = {
  match(method, path) {
    return method === 'GET' && path === '/health' ? {} : null;
  },
  async handle(req, res) {
    sendJson(res, 200, { status: 'ok', uptimeMs: Date.now() - startedAt });
  },
};
