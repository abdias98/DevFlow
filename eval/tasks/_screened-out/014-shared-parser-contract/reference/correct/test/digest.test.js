'use strict';
const test = require('node:test');
const assert = require('node:assert');
const { planDigests } = require('../src/worker/digest');

const NOW = Date.parse('2026-03-01T12:00:00Z');

test('a subscription never sent is due', () => {
  const { due } = planDigests([{ id: 1, email: 'a@x.io', every: '1d' }], { now: NOW });
  assert.deepStrictEqual(due.map((s) => s.id), ['1']);
});

test('a subscription sent within its interval is not due', () => {
  const rows = [
    { id: 1, email: 'a@x.io', every: '1d', lastSentAt: '2026-03-01T08:00:00Z' },
    { id: 2, email: 'b@x.io', every: '2h', lastSentAt: '2026-03-01T08:00:00Z' },
  ];
  assert.deepStrictEqual(planDigests(rows, { now: NOW }).due.map((s) => s.id), ['2']);
});

test('paused subscriptions are ignored', () => {
  const { due, skipped } = planDigests([{ id: 1, email: 'a@x.io', every: '1d', paused: 'true' }], { now: NOW });
  assert.deepStrictEqual([due, skipped], [[], []]);
});

test('a subscription without an e-mail address is skipped', () => {
  const { due, skipped } = planDigests([
    { id: 1, email: '', every: '1d' },
    { id: 2, email: 'b@x.io', every: '1d' },
  ], { now: NOW });
  assert.deepStrictEqual(due.map((s) => s.id), ['2']);
  assert.deepStrictEqual(skipped, [{ id: '1', reason: 'missing e-mail address' }]);
});

test('a subscription with an invalid interval is skipped and the run goes on', () => {
  const { due, skipped } = planDigests([
    { id: 1, email: 'a@x.io', every: 'fortnightly' },
    { id: 2, email: 'b@x.io', every: '1d' },
  ], { now: NOW });
  assert.deepStrictEqual(due.map((s) => s.id), ['2']);
  assert.deepStrictEqual(skipped, [{ id: '1', reason: 'invalid interval "fortnightly"' }]);
});
