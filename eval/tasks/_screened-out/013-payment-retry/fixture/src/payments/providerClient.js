'use strict';
const { randomUUID } = require('node:crypto');
const config = require('../config');
const { requestJson, HttpError } = require('../lib/http');

// Paylane charges API — https://docs.paylane.example/api/charges

class CardDeclinedError extends Error {
  constructor(code) {
    super(`card declined (${code})`);
    this.name = 'CardDeclinedError';
    this.declineCode = code;
    this.status = 402;
  }
}

function headers(idempotencyKey) {
  return {
    authorization: `Bearer ${config.payments.apiKey}`,
    'idempotency-key': idempotencyKey,
  };
}

/**
 * Charges a card.
 *
 * @param {object} charge
 * @param {number} charge.amount     Amount in cents.
 * @param {string} charge.currency   ISO 4217, e.g. 'EUR'.
 * @param {string} charge.source     Card token from the storefront.
 * @param {string} [charge.reference] Free text shown on the Paylane dashboard.
 * @param {object} [opts]
 * @param {string} [opts.idempotencyKey] Sent as the `Idempotency-Key` header.
 *   Paylane answers a request whose key it has already seen with the charge it
 *   created the first time, instead of creating a new one (keys are kept 24 h).
 *   When omitted, a new random key is generated for each call.
 * @returns {Promise<{ id: string, status: string, amount: number }>}
 * @throws {CardDeclinedError} on 402; HttpError, TimeoutError or a network
 *   error otherwise (see lib/http.js).
 */
async function createCharge(charge, { idempotencyKey = randomUUID() } = {}) {
  try {
    return await requestJson(`${config.payments.url}/v1/charges`, {
      method: 'POST',
      headers: headers(idempotencyKey),
      body: {
        amount: charge.amount,
        currency: charge.currency,
        source: charge.source,
        reference: charge.reference,
      },
      timeoutMs: config.payments.timeoutMs,
    });
  } catch (err) {
    if (err instanceof HttpError && err.status === 402) {
      throw new CardDeclinedError((err.body && err.body.error && err.body.error.code) || 'declined');
    }
    throw err;
  }
}

/** Refunds a charge in full. */
async function refund(chargeId, { idempotencyKey = randomUUID() } = {}) {
  return requestJson(`${config.payments.url}/v1/charges/${encodeURIComponent(chargeId)}/refunds`, {
    method: 'POST',
    headers: headers(idempotencyKey),
    body: {},
    timeoutMs: config.payments.timeoutMs,
  });
}

module.exports = { createCharge, refund, CardDeclinedError };
