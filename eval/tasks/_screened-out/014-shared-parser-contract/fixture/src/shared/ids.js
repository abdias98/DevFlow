'use strict';
const crypto = require('node:crypto');

/** A short random id with a type prefix, e.g. "rem_3f9a1c2b". */
function newId(prefix) {
  return `${prefix}_${crypto.randomBytes(4).toString('hex')}`;
}

module.exports = { newId };
