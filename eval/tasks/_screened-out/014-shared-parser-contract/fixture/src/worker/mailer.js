'use strict';
const { createLogger } = require('../shared');

const log = createLogger('mailer');

/** Sends one digest. Without SMTP_URL it only logs what it would send. */
async function sendDigest(sub, { transport = null } = {}) {
  const message = {
    to: sub.email,
    subject: `Your digest: ${sub.topics.join(', ') || 'everything'}`,
  };
  if (!transport) {
    log.info('dry send', message);
    return { sent: false, message };
  }
  await transport.send(message);
  return { sent: true, message };
}

module.exports = { sendDigest };
