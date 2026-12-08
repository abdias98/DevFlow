'use strict';
const test = require('node:test');
const assert = require('node:assert');
const { subscriptions } = require('../src/store');
const { runOnce } = require('../src/worker/run');

test('a run sends due digests and records when', async () => {
  subscriptions.clear();
  subscriptions.put({ id: 's1', email: 'a@x.io', every: '1h', topics: ['news'] });
  const sent = [];
  const now = Date.parse('2026-03-01T12:00:00Z');
  const result = await runOnce({ now, transport: { send: async (m) => sent.push(m) } });
  assert.deepStrictEqual(result, { sent: 1, skipped: 0 });
  assert.strictEqual(sent[0].to, 'a@x.io');
  assert.strictEqual(subscriptions.get('s1').lastSentAt, '2026-03-01T12:00:00.000Z');
});
