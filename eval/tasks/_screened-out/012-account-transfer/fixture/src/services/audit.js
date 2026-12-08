'use strict';
const db = require('../db');
const config = require('../config');

let seq = 0;

function record(type, details) {
  const audit = db.table('audit');
  seq += 1;
  audit.set(seq, { seq, type, at: new Date().toISOString(), ...details });
  while (audit.size > config.auditLimit) audit.delete(audit.keys().next().value);
}

function recent(limit = 50) {
  return [...db.table('audit').values()].slice(-limit).reverse();
}

module.exports = { record, recent };
