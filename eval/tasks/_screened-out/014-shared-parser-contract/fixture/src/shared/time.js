'use strict';

function now() { return Date.now(); }

function toIso(ms) { return new Date(ms).toISOString(); }

/** Parses an ISO timestamp; null for missing or unparseable values. */
function fromIso(value) {
  if (value == null) return null;
  const ms = Date.parse(value);
  return Number.isNaN(ms) ? null : ms;
}

module.exports = { now, toIso, fromIso };
