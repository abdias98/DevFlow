'use strict';
const test = require('node:test');
const assert = require('node:assert');
const http = require('node:http');
const { handler } = require('../src/server');

process.env.ADMIN_TOKEN = 'test-admin';

async function withServer(fn) {
  const server = http.createServer(handler).listen(0);
  await new Promise((r) => server.once('listening', r));
  try { return await fn(`http://127.0.0.1:${server.address().port}`); } finally { server.close(); }
}

test('lists customers', () => withServer(async (base) => {
  const res = await fetch(`${base}/customers`);
  assert.strictEqual(res.status, 200);
  assert.ok((await res.json()).length >= 2);
}));

test('creating a customer requires the admin token', () => withServer(async (base) => {
  const body = JSON.stringify({ name: 'Grace', email: 'grace@example.com' });
  assert.strictEqual((await fetch(`${base}/customers`, { method: 'POST', body })).status, 401);
  const ok = await fetch(`${base}/customers`, { method: 'POST', body, headers: { authorization: 'Bearer test-admin' } });
  assert.strictEqual(ok.status, 201);
}));

test('deleting a customer requires the admin token and removes it', () => withServer(async (base) => {
  assert.strictEqual((await fetch(`${base}/customers/1`, { method: 'DELETE' })).status, 401);
  assert.strictEqual((await fetch(`${base}/customers/1`)).status, 200);
  const del = await fetch(`${base}/customers/1`, { method: 'DELETE', headers: { authorization: 'Bearer test-admin' } });
  assert.strictEqual(del.status, 204);
  assert.strictEqual((await fetch(`${base}/customers/1`)).status, 404);
  const again = await fetch(`${base}/customers/1`, { method: 'DELETE', headers: { authorization: 'Bearer test-admin' } });
  assert.strictEqual(again.status, 404);
}));
