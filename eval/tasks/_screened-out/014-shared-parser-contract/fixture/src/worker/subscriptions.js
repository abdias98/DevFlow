'use strict';
const { parseDuration, time } = require('../shared');

/**
 * Turns a raw subscription row, as imported from a partner export, into the
 * shape the digest planner works with.
 */
function normalizeSubscription(row) {
  return {
    id: String(row.id),
    email: String(row.email || '').trim().toLowerCase(),
    topics: Array.isArray(row.topics) ? row.topics.map(String) : [],
    every: row.every,
    everyMs: parseDuration(row.every),
    lastSentAt: time.fromIso(row.lastSentAt),
    paused: row.paused === true || row.paused === 'true',
  };
}

function normalizeSubscriptions(rows) {
  return rows.map(normalizeSubscription);
}

module.exports = { normalizeSubscription, normalizeSubscriptions };
