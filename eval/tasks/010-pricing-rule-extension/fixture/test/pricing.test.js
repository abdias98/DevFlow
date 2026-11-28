'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const { unitPrice } = require('../src/pricing');
const { quoteLine } = require('../src/quote');

const widget = { name: 'Widget', basePrice: 10 };
const saleWidget = { name: 'Widget', basePrice: 10, onSale: true };

test('retail pays the base price, 5% off from 10 units', () => {
  assert.equal(unitPrice({ type: 'retail' }, widget, 1), 10);
  assert.equal(unitPrice({ type: 'retail' }, widget, 10), 9.5);
});

test('members get 10% off, and 5% more from 10 units', () => {
  assert.equal(unitPrice({ type: 'member' }, widget, 1), 9);
  assert.equal(unitPrice({ type: 'member' }, widget, 10), 8.55);
});

test('employees pay 70% and sales do not stack on it', () => {
  assert.equal(unitPrice({ type: 'employee' }, widget, 1), 7);
  assert.equal(unitPrice({ type: 'employee' }, saleWidget, 1), 7);
});

test('a sale takes 20% more off for retail and members', () => {
  assert.equal(unitPrice({ type: 'retail' }, saleWidget, 1), 8);
  assert.equal(unitPrice({ type: 'member' }, saleWidget, 1), 7.2);
});

test('an unknown customer type is an error', () => {
  assert.throws(() => unitPrice({ type: 'guest' }, widget, 1), /unknown customer type: guest/);
});

test('the quote line shows the unit price and the saving', () => {
  assert.equal(quoteLine({ type: 'retail' }, widget, 10), 'Widget x10: 9.50 each (5% off)');
  assert.equal(quoteLine({ type: 'retail' }, widget, 1), 'Widget x1: 10.00 each');
});
