'use strict';
const audit = require('../services/audit');

function register(router) {
  router.get('/audit', ({ query }) => {
    const limit = Math.min(Number(query.get('limit')) || 50, 200);
    return { status: 200, body: audit.recent(limit) };
  });
}

module.exports = { register };
