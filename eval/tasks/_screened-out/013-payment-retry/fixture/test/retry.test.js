'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const { withRetry, isTransient } = require('../src/lib/retry');

test('returns the first success', async () => {
  let calls = 0;
  const out = await withRetry(async () => { calls++; if (calls < 2) throw Object.assign(new Error('x'), { status: 503 }); return 'ok'; }, { baseDelayMs: 1 });
  assert.equal(out, 'ok');
  assert.equal(calls, 2);
});

test('gives up after the last attempt', async () => {
  let calls = 0;
  await assert.rejects(withRetry(async () => { calls++; throw Object.assign(new Error('x'), { code: 'ECONNRESET' }); }, { attempts: 3, baseDelayMs: 1 }));
  assert.equal(calls, 3);
});

test('does not retry a 4xx', async () => {
  let calls = 0;
  await assert.rejects(withRetry(async () => { calls++; throw Object.assign(new Error('x'), { status: 404 }); }, { baseDelayMs: 1 }));
  assert.equal(calls, 1);
});

test('classifies errors', () => {
  assert.equal(isTransient({ status: 500 }), true);
  assert.equal(isTransient({ status: 429 }), false);
  assert.equal(isTransient({ code: 'ETIMEDOUT' }), true);
  assert.equal(isTransient(new Error('boom')), false);
});
