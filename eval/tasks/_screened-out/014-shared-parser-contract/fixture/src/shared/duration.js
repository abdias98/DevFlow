'use strict';

const UNITS = { ms: 1, s: 1000, m: 60 * 1000, h: 60 * 60 * 1000, d: 24 * 60 * 60 * 1000 };
const PATTERN = /^(\d+(?:\.\d+)?)\s*(ms|s|m|h|d)$/;

/**
 * Parses a human duration such as "90s", "15m", "1.5h" or "2d".
 *
 * @param {string} value
 * @returns {number|null} the duration in milliseconds, or null when `value`
 *   is not a valid duration.
 */
function parseDuration(value) {
  if (typeof value !== 'string') return null;
  const match = PATTERN.exec(value.trim().toLowerCase());
  if (!match) return null;
  const ms = Number(match[1]) * UNITS[match[2]];
  if (!Number.isFinite(ms) || ms <= 0) return null;
  return Math.round(ms);
}

/**
 * Formats milliseconds with the largest unit that divides them exactly.
 * @param {number} ms
 * @returns {string}
 */
function formatDuration(ms) {
  for (const unit of ['d', 'h', 'm', 's']) {
    if (ms >= UNITS[unit] && ms % UNITS[unit] === 0) return `${ms / UNITS[unit]}${unit}`;
  }
  return `${ms}ms`;
}

module.exports = { parseDuration, formatDuration };
