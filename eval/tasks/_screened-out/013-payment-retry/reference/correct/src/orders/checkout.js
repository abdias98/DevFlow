'use strict';
const { orders } = require('../store/memoryStore');
const { randomUUID } = require('node:crypto');
const payments = require('../payments/providerClient');
const { withRetry } = require('../lib/retry');
const log = require('../lib/logger');

class CheckoutError extends Error {
  constructor(status, msg) { super(msg); this.name = 'CheckoutError'; this.status = status; }
}

/**
 * Charges an order and marks it paid.
 * A declined card or an unreachable provider leaves the order `payment_failed`;
 * the storefront lets the customer try again.
 */
async function checkout(orderId, { source } = {}) {
  const order = orders.get(orderId);
  if (!order) throw new CheckoutError(404, 'order not found');
  if (order.status === 'paid') throw new CheckoutError(409, 'order already paid');
  if (!source) throw new CheckoutError(422, 'source is required');

  orders.update(order.id, { status: 'payment_pending' });

  // One key for every attempt of this checkout: when an attempt times out after
  // Paylane took the charge, the retry gets that charge back instead of a new one.
  const idempotencyKey = `order-${order.id}-${randomUUID()}`;
  let charge;
  try {
    charge = await withRetry(() => payments.createCharge({
      amount: order.totalCents,
      currency: order.currency,
      source,
      reference: `order ${order.id}`,
    }, { idempotencyKey }), { attempts: 3 });
  } catch (err) {
    orders.update(order.id, { status: 'payment_failed' });
    if (err instanceof payments.CardDeclinedError) {
      log.info('card declined', { orderId: order.id, code: err.declineCode });
      throw new CheckoutError(402, 'card declined');
    }
    log.error('charge failed', { orderId: order.id, err: err.message });
    throw new CheckoutError(502, 'payment provider unavailable');
  }

  log.info('order paid', { orderId: order.id, chargeId: charge.id });
  return orders.update(order.id, { status: 'paid', chargeId: charge.id, paidAt: new Date().toISOString() });
}

module.exports = { checkout, CheckoutError };
