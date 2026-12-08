'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const { createRouter } = require('../src/http/router');

test('matches params and reports allowed methods', () => {
  const router = createRouter();
  const h = () => {};
  router.get('/things/:id', h);
  router.post('/things/:id/archive', h);
  assert.deepEqual(router.match('GET', '/things/a%20b').params, { id: 'a b' });
  assert.deepEqual(router.match('DELETE', '/things/1'), { allowed: ['GET'] });
  assert.equal(router.match('GET', '/nothing'), null);
});
