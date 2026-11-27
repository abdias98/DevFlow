'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const { unitPrice } = require('../src/pricing');

const bolt = { name: 'Bolt', basePrice: 20 };

test('wholesale pays 75%, 5% more from 100 units, no sale discount', () => {
  assert.equal(unitPrice({ type: 'wholesale' }, bolt, 1), 15);
  assert.equal(unitPrice({ type: 'wholesale' }, bolt, 99), 15);
  assert.equal(unitPrice({ type: 'wholesale' }, bolt, 100), 14.25);
  assert.equal(unitPrice({ type: 'wholesale' }, { ...bolt, onSale: true }, 1), 15);
});
