'use strict';

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

const NETWORK_CODES = new Set(['ETIMEDOUT', 'ECONNRESET', 'ECONNREFUSED', 'EPIPE', 'UND_ERR_SOCKET']);

/** Timeouts, dropped connections and 5xx answers; never 4xx. */
function isTransient(err) {
  if (!err) return false;
  if (typeof err.status === 'number') return err.status >= 500;
  return NETWORK_CODES.has(err.code);
}

/**
 * Calls `fn` until it resolves, at most `attempts` times, waiting
 * `baseDelayMs`, then twice as long, between attempts. Stops at the first
 * error `shouldRetry` rejects and rethrows the last error.
 */
async function withRetry(fn, { attempts = 3, baseDelayMs = 50, shouldRetry = isTransient } = {}) {
  let lastErr;
  for (let attempt = 1; attempt <= attempts; attempt++) {
    try {
      return await fn(attempt);
    } catch (err) {
      lastErr = err;
      if (attempt === attempts || !shouldRetry(err)) break;
      await sleep(baseDelayMs * 2 ** (attempt - 1));
    }
  }
  throw lastErr;
}

module.exports = { withRetry, isTransient };
