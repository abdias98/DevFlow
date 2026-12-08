'use strict';
const db = require('../../src/db');
const { createServer } = require('../../src/server');

// Starts the API on a random port against freshly seeded tables.
async function withServer(fn) {
  db.reset();
  const server = createServer().listen(0);
  await new Promise((resolve) => server.once('listening', resolve));
  const base = `http://127.0.0.1:${server.address().port}`;
  const call = async (method, path, body) => {
    const res = await fetch(base + path, {
      method,
      headers: body === undefined ? {} : { 'content-type': 'application/json' },
      body: body === undefined ? undefined : JSON.stringify(body),
    });
    const text = await res.text();
    return { status: res.status, body: text ? JSON.parse(text) : undefined };
  };
  try {
    return await fn(call);
  } finally {
    server.close();
  }
}

module.exports = { withServer };
