'use strict';
const { DomainError } = require('../domain/errors');

function requireString(body, field) {
  const value = body && body[field];
  if (typeof value !== 'string' || value.trim() === '') {
    throw new DomainError('VALIDATION', `${field} is required`, 422);
  }
  return value.trim();
}

function optionalString(body, field) {
  if (!body || body[field] === undefined) return undefined;
  return requireString(body, field);
}

function requireEmail(body, field = 'email') {
  const value = requireString(body, field);
  if (!/^[^@\s]+@[^@\s]+$/.test(value)) {
    throw new DomainError('VALIDATION', `${field} is not an e-mail address`, 422);
  }
  return value.toLowerCase();
}

module.exports = { requireString, optionalString, requireEmail };
