'use strict';
const { parseDuration, createLogger, time } = require('../shared');
const { subscriptions } = require('../store');
const { planDigests } = require('./digest');
const { sendDigest } = require('./mailer');

const log = createLogger('worker');
const DEFAULT_INTERVAL = '5m';

async function runOnce({ now = time.now(), transport = null } = {}) {
  const { due, skipped } = planDigests(subscriptions.list(), { now });
  for (const s of skipped) log.warn('subscription skipped', s);
  for (const sub of due) {
    await sendDigest(sub, { transport });
    subscriptions.put({ ...subscriptions.get(sub.id), lastSentAt: time.toIso(now) });
  }
  return { sent: due.length, skipped: skipped.length };
}

if (require.main === module) {
  let intervalMs;
  try { intervalMs = parseDuration(process.env.WORKER_INTERVAL || DEFAULT_INTERVAL); } catch (e) {
    log.error('WORKER_INTERVAL is not a valid duration', { value: process.env.WORKER_INTERVAL, err: e.message });
    process.exit(1);
  }
  const tick = () => runOnce().then((r) => log.info('run done', r), (e) => log.error('run failed', { err: e.message }));
  tick();
  setInterval(tick, intervalMs);
}

module.exports = { runOnce };
