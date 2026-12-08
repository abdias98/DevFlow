'use strict';

const LEVELS = ['debug', 'info', 'warn', 'error'];

function createLogger(name, { level = process.env.LOG_LEVEL || 'info', sink = console } = {}) {
  const min = LEVELS.indexOf(level);
  const log = {};
  for (const [i, lvl] of LEVELS.entries()) {
    log[lvl] = (msg, fields = {}) => {
      if (i < min) return;
      const line = JSON.stringify({ t: new Date().toISOString(), lvl, name, msg, ...fields });
      (lvl === 'error' || lvl === 'warn' ? sink.error : sink.log).call(sink, line);
    };
  }
  return log;
}

module.exports = { createLogger };
