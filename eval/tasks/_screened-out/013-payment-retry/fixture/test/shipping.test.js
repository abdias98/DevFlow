'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');

delete process.env.CARRIER_URL;
const { flatRate } = require('../src/shipping/rates');
const { quote } = require('../src/shipping/carrierClient');

test('flat rate by zone', () => {
  assert.equal(flatRate('28013'), 495);
  assert.equal(flatRate('08001'), 495);
  assert.equal(flatRate('90210'), 695);
  assert.equal(flatRate(''), 895);
});

test('without a carrier the quote is the flat rate', async () => {
  assert.equal(await quote('28013'), 495);
});
