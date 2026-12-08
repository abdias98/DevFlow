'use strict';
const test = require('node:test');
const assert = require('node:assert');
const { parseDuration, formatDuration } = require('../src/shared/duration');

test('parses each unit', () => {
  assert.strictEqual(parseDuration('250ms'), 250);
  assert.strictEqual(parseDuration('90s'), 90000);
  assert.strictEqual(parseDuration('15m'), 900000);
  assert.strictEqual(parseDuration('1.5h'), 5400000);
  assert.strictEqual(parseDuration('2d'), 172800000);
});

test('ignores case and surrounding spaces', () => {
  assert.strictEqual(parseDuration(' 10 M '), 600000);
});

test('returns null for values that are not durations', () => {
  assert.strictEqual(parseDuration('soon'), null);
  assert.strictEqual(parseDuration('10'), null);
  assert.strictEqual(parseDuration('0s'), null);
  assert.strictEqual(parseDuration(undefined), null);
});

test('formats with the largest exact unit', () => {
  assert.strictEqual(formatDuration(900000), '15m');
  assert.strictEqual(formatDuration(5400000), '90m');
  assert.strictEqual(formatDuration(1500), '1500ms');
});
