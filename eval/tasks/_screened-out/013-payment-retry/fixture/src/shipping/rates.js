'use strict';

// Flat rates by postcode zone, used when no carrier is configured.
const ZONES = [
  { prefix: /^0[1-9]|^[1-4]/, cents: 495 },
  { prefix: /^[5-9]/, cents: 695 },
];

function flatRate(postcode) {
  const pc = String(postcode || '').trim();
  const zone = ZONES.find((z) => z.prefix.test(pc));
  return zone ? zone.cents : 895;
}

module.exports = { flatRate };
