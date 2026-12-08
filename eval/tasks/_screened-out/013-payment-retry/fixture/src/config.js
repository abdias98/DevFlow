'use strict';

function int(name, fallback) {
  const raw = process.env[name];
  if (raw === undefined || raw === '') return fallback;
  const n = Number(raw);
  if (!Number.isInteger(n) || n < 0) throw new Error(`${name} must be a non-negative integer, got '${raw}'`);
  return n;
}

module.exports = {
  port: int('PORT', 3000),
  payments: {
    url: process.env.PAYMENT_PROVIDER_URL || 'https://api.paylane.example',
    apiKey: process.env.PAYMENT_API_KEY || '',
    timeoutMs: int('PAYMENT_TIMEOUT_MS', 10000),
  },
  carrier: {
    url: process.env.CARRIER_URL || '',
    timeoutMs: int('CARRIER_TIMEOUT_MS', 3000),
  },
  logLevel: process.env.LOG_LEVEL || 'info',
};
