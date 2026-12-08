'use strict';
const { orders } = require('../store/memoryStore');
const products = require('../catalog/products');
const shipping = require('../shipping/carrierClient');
const money = require('../lib/money');

class ValidationError extends Error {
  constructor(msg) { super(msg); this.name = 'ValidationError'; }
}

const EMAIL = /^[^@\s]+@[^@\s]+$/;

/** Creates a pending order. Prices come from the catalogue, never the client. */
async function createOrder({ email, items, postcode } = {}) {
  if (!email || !EMAIL.test(email)) throw new ValidationError('a valid email is required');
  if (!Array.isArray(items) || items.length === 0) throw new ValidationError('items must be a non-empty array');

  const lines = items.map(({ sku, qty }) => {
    const p = products.find(sku);
    if (!p) throw new ValidationError(`unknown sku ${sku}`);
    if (!Number.isInteger(qty) || qty < 1) throw new ValidationError(`qty for ${sku} must be a positive integer`);
    if (p.stock < qty) throw new ValidationError(`${sku} is out of stock`);
    return { sku, qty, unitCents: p.priceCents, lineCents: p.priceCents * qty };
  });

  const shippingCents = await shipping.quote(postcode);
  const totalCents = money.sum([...lines.map((l) => l.lineCents), shippingCents]);

  return orders.insert({
    email,
    lines,
    shippingCents,
    totalCents,
    currency: 'EUR',
    status: 'pending',
    createdAt: new Date().toISOString(),
  });
}

function getOrder(id) {
  return orders.get(id);
}

module.exports = { createOrder, getOrder, ValidationError };
