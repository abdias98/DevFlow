'use strict';
const http = require('node:http');
const { handler } = require('../src/api/server');

async function withServer(fn) {
  const server = http.createServer(handler).listen(0);
  await new Promise((r) => server.once('listening', r));
  try { return await fn(`http://127.0.0.1:${server.address().port}`); } finally { server.close(); }
}

function postJson(url, body) {
  return fetch(url, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) });
}

module.exports = { withServer, postJson };
