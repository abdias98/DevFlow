'use strict';
const { createOrder, getOrder, ValidationError } = require('../orders/orders');
const { checkout, CheckoutError } = require('../orders/checkout');
const { send, readJson } = require('./respond');

async function postOrder(req, res) {
  let body;
  try { body = await readJson(req); } catch { return send(res, 400, { error: 'invalid JSON' }); }
  try {
    return send(res, 201, await createOrder(body));
  } catch (err) {
    if (err instanceof ValidationError) return send(res, 422, { error: err.message });
    throw err;
  }
}

function showOrder(req, res, { id }) {
  const o = getOrder(id);
  return o ? send(res, 200, o) : send(res, 404, { error: 'not found' });
}

async function postCheckout(req, res, { id }) {
  let body;
  try { body = await readJson(req); } catch { return send(res, 400, { error: 'invalid JSON' }); }
  try {
    return send(res, 200, await checkout(id, body));
  } catch (err) {
    if (err instanceof CheckoutError) return send(res, err.status, { error: err.message });
    throw err;
  }
}

module.exports = { postOrder, showOrder, postCheckout };
