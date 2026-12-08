'use strict';
const config = require('../config');
const { requestJson } = require('../lib/http');
const { withRetry } = require('../lib/retry');
const { flatRate } = require('./rates');
const log = require('../lib/logger');

/** Shipping price in cents for a parcel to `postcode`. */
async function quote(postcode) {
  if (!config.carrier.url) return flatRate(postcode);
  try {
    const body = await withRetry(() =>
      requestJson(`${config.carrier.url}/quotes?postcode=${encodeURIComponent(postcode)}`, {
        timeoutMs: config.carrier.timeoutMs,
      }),
    );
    return body.priceCents;
  } catch (err) {
    log.warn('carrier quote failed, using flat rate', { postcode, err: err.message });
    return flatRate(postcode);
  }
}

module.exports = { quote };
