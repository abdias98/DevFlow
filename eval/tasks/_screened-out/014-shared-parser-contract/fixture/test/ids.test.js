'use strict';
const test = require('node:test');
const assert = require('node:assert');
const { newId } = require('../src/shared/ids');

test('ids carry their prefix and differ', () => {
  const a = newId('rem');
  assert.match(a, /^rem_[0-9a-f]{8}$/);
  assert.notStrictEqual(a, newId('rem'));
});
