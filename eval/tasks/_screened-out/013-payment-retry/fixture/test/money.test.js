'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const money = require('../src/lib/money');

test('sums integer cents', () => {
  assert.equal(money.sum([1999, 1250, 495]), 3744);
  assert.equal(money.sum([]), 0);
});

test('refuses non-integer amounts', () => {
  assert.throws(() => money.sum([19.99]), TypeError);
});

test('formats cents', () => {
  assert.equal(money.format(1999), '19.99 EUR');
  assert.equal(money.format(5), '0.05 EUR');
  assert.equal(money.format(-250, 'USD'), '-2.50 USD');
});
