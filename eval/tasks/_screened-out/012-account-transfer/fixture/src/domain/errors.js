'use strict';

class DomainError extends Error {
  constructor(code, message, status = 400) {
    super(message);
    this.name = 'DomainError';
    this.code = code;
    this.status = status;
  }
}

function notFound(what, id) {
  return new DomainError(`${what.toUpperCase()}_NOT_FOUND`, `${what} ${id} not found`, 404);
}

module.exports = { DomainError, notFound };
