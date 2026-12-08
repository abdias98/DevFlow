'use strict';
const test = require('node:test');
const assert = require('node:assert');
const { withServer } = require('./helpers');

test('health answers ok', () => withServer(async (base) => {
  const res = await fetch(`${base}/health`);
  assert.strictEqual(res.status, 200);
  assert.strictEqual((await res.json()).status, 'ok');
}));

test('unknown paths are 404', () => withServer(async (base) => {
  assert.strictEqual((await fetch(`${base}/nope`)).status, 404);
}));
