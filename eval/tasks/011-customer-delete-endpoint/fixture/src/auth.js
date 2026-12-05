'use strict';
const crypto = require('node:crypto');

// Every endpoint that changes data calls this first.
// Returns true when the request carries the admin token from ADMIN_TOKEN.
function isAdmin(req) {
  const expected = process.env.ADMIN_TOKEN;
  const header = req.headers.authorization || '';
  if (!expected || !header.startsWith('Bearer ')) return false;
  const given = Buffer.from(header.slice('Bearer '.length));
  const want = Buffer.from(expected);
  return given.length === want.length && crypto.timingSafeEqual(given, want);
}

module.exports = { isAdmin };
