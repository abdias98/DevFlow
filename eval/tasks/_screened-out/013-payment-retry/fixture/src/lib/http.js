'use strict';

class HttpError extends Error {
  constructor(status, body) {
    super(`upstream answered ${status}`);
    this.name = 'HttpError';
    this.status = status;
    this.body = body;
  }
}

class TimeoutError extends Error {
  constructor(ms) {
    super(`no answer within ${ms} ms`);
    this.name = 'TimeoutError';
    this.code = 'ETIMEDOUT';
  }
}

/**
 * JSON request with a timeout. Resolves with the parsed body of a 2xx answer.
 * Rejects with HttpError (non-2xx; `status` and parsed `body`), TimeoutError
 * (no answer within `timeoutMs`) or the network error itself (`ECONNREFUSED`...).
 */
async function requestJson(url, { method = 'GET', headers = {}, body, timeoutMs = 5000 } = {}) {
  const ctrl = new AbortController();
  const timer = setTimeout(() => ctrl.abort(), timeoutMs);
  let res;
  try {
    res = await fetch(url, {
      method,
      headers: body === undefined ? headers : { 'content-type': 'application/json', ...headers },
      body: body === undefined ? undefined : JSON.stringify(body),
      signal: ctrl.signal,
    });
    const text = await res.text();
    const parsed = text ? JSON.parse(text) : null;
    if (!res.ok) throw new HttpError(res.status, parsed);
    return parsed;
  } catch (err) {
    if (err.name === 'AbortError') throw new TimeoutError(timeoutMs);
    if (err.cause && err.cause.code && !err.code) err.code = err.cause.code;
    throw err;
  } finally {
    clearTimeout(timer);
  }
}

module.exports = { requestJson, HttpError, TimeoutError };
