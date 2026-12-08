'use strict';
const invitations = require('../repos/invitations');
const { getPlan } = require('./plans');
const { DomainError } = require('./errors');

/** Seats in use: the account's members plus its pending invitations. */
function seatsUsed(account) {
  return account.memberIds.length + invitations.pendingFor(account.id).length;
}

/** The plan's seat limit, or null when the plan is unlimited. */
function seatLimit(account) {
  return getPlan(account.plan).seats;
}

/** Throws SEAT_LIMIT (409) when the account has no free seat. */
function assertSeatAvailable(account) {
  const limit = seatLimit(account);
  if (limit !== null && seatsUsed(account) >= limit) {
    throw new DomainError('SEAT_LIMIT', `account ${account.id} has no free seat (${limit} on the ${account.plan} plan)`, 409);
  }
}

module.exports = { seatsUsed, seatLimit, assertSeatAvailable };
