'use strict';
const { normalizeSubscriptions } = require('./subscriptions');

/**
 * Decides which subscriptions get a digest in this run.
 *
 * @param {object[]} rows raw subscription rows
 * @param {{ now?: number }} [options]
 * @returns {{ due: object[], skipped: { id: string, reason: string }[] }}
 */
function planDigests(rows, { now = Date.now() } = {}) {
  const due = [];
  const skipped = [];
  for (const sub of normalizeSubscriptions(rows)) {
    if (sub.paused) continue;
    if (!sub.email.includes('@')) {
      skipped.push({ id: sub.id, reason: 'missing e-mail address' });
      continue;
    }
    if (sub.everyMs === null) {
      skipped.push({ id: sub.id, reason: `invalid interval ${JSON.stringify(sub.every)}` });
      continue;
    }
    if (sub.lastSentAt === null || now - sub.lastSentAt >= sub.everyMs) due.push(sub);
  }
  return { due, skipped };
}

module.exports = { planDigests };
