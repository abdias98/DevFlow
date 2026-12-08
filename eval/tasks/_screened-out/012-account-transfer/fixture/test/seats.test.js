'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const { seatsUsed, seatLimit, assertSeatAvailable } = require('../src/domain/seats');

test('unlimited plans never run out of seats', () => {
  const account = { id: 'acc_x', plan: 'enterprise', memberIds: Array.from({ length: 500 }, (_, i) => `cus_${i}`) };
  assert.equal(seatLimit(account), null);
  assert.doesNotThrow(() => assertSeatAvailable(account));
});

test('a starter account with three members is full', () => {
  const account = { id: 'acc_y', plan: 'starter', memberIds: ['a', 'b', 'c'] };
  assert.equal(seatsUsed(account), 3);
  assert.throws(() => assertSeatAvailable(account), { code: 'SEAT_LIMIT' });
});
