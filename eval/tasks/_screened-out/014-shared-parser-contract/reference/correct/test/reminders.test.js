'use strict';
const test = require('node:test');
const assert = require('node:assert');
const { withServer, postJson } = require('./helpers');

test('creates a reminder due after the given duration', () => withServer(async (base) => {
  const before = Date.now();
  const res = await postJson(`${base}/reminders`, { text: 'stand up', in: '15m' });
  assert.strictEqual(res.status, 201);
  const body = await res.json();
  assert.match(body.id, /^rem_/);
  const due = Date.parse(body.dueAt);
  assert.ok(due >= before + 900000 && due <= Date.now() + 900000);
}));

test('rejects a reminder without text', () => withServer(async (base) => {
  const res = await postJson(`${base}/reminders`, { in: '5m' });
  assert.strictEqual(res.status, 400);
  assert.deepStrictEqual(await res.json(), { error: 'text is required' });
}));

test('rejects a reminder with an invalid duration', () => withServer(async (base) => {
  const res = await postJson(`${base}/reminders`, { text: 'x', in: 'later' });
  assert.strictEqual(res.status, 400);
  const { error } = await res.json();
  assert.match(error, /"later"/);
  assert.match(error, /ms, s, m, h, d/);
}));

test('lists reminders soonest first and deletes one', () => withServer(async (base) => {
  const late = await (await postJson(`${base}/reminders`, { text: 'late', in: '2d' })).json();
  await postJson(`${base}/reminders`, { text: 'early', in: '1m' });
  const list = await (await fetch(`${base}/reminders`)).json();
  assert.ok(list.findIndex((r) => r.text === 'early') < list.findIndex((r) => r.text === 'late'));
  assert.strictEqual((await fetch(`${base}/reminders/${late.id}`, { method: 'DELETE' })).status, 204);
  assert.strictEqual((await fetch(`${base}/reminders/${late.id}`, { method: 'DELETE' })).status, 404);
}));
