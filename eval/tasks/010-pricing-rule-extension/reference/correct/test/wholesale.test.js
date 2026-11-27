'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const { unitPrice } = require('../src/pricing');
const { quoteLine } = require('../src/quote');

const W = { type: 'wholesale' };
const bolt = { name: 'Bolt', basePrice: 20 };

test('wholesale pays 75% of the base price', () => {
  assert.equal(unitPrice(W, bolt, 1), 15);
});

test('wholesale gets 5% more off from 100 units, not at 99', () => {
  assert.equal(unitPrice(W, bolt, 99), 15);
  assert.equal(unitPrice(W, bolt, 100), 14.25);
});

test('sales do not apply to wholesale', () => {
  assert.equal(unitPrice(W, { ...bolt, onSale: true }, 1), 15);
});

test('the wholesale quote line agrees with the unit price', () => {
  assert.equal(quoteLine(W, bolt, 1), 'Bolt x1: 15.00 each (25% off)');
  assert.equal(quoteLine(W, bolt, 100), 'Bolt x100: 14.25 each (29% off)');
});
