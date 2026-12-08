'use strict';
const accounts = require('../repos/accounts');
const customers = require('../repos/customers');
const audit = require('./audit');
const { assertSeatAvailable } = require('../domain/seats');
const { DomainError, notFound } = require('../domain/errors');

function assertActive(account) {
  if (account.status !== 'active') {
    throw new DomainError('ACCOUNT_SUSPENDED', `account ${account.id} is ${account.status}`, 409);
  }
}

/**
 * Puts an unassigned customer into an account: sets the customer's accountId
 * and appends it to the account's memberIds.
 *
 * Throws DomainError: ACCOUNT_NOT_FOUND / CUSTOMER_NOT_FOUND (404),
 * ALREADY_MEMBER, ACCOUNT_SUSPENDED or SEAT_LIMIT (409).
 */
function addMember(accountId, customerId) {
  const account = accounts.get(accountId);
  if (!account) throw notFound('account', accountId);
  const customer = customers.get(customerId);
  if (!customer) throw notFound('customer', customerId);
  if (customer.accountId) {
    throw new DomainError('ALREADY_MEMBER', `customer ${customerId} already belongs to ${customer.accountId}`, 409);
  }
  assertActive(account);
  assertSeatAvailable(account);

  const updated = customers.update(customerId, { accountId });
  accounts.update(accountId, { memberIds: [...account.memberIds, customerId] });
  audit.record('member.added', { accountId, customerId });
  return updated;
}

/**
 * Takes a customer out of its account; the customer is left unassigned
 * (accountId null). A customer that is already unassigned is returned as is.
 */
function removeMember(customerId) {
  const customer = customers.get(customerId);
  if (!customer) throw notFound('customer', customerId);
  if (!customer.accountId) return customer;

  const account = accounts.get(customer.accountId);
  if (account) {
    accounts.update(account.id, { memberIds: account.memberIds.filter((id) => id !== customerId) });
  }
  const updated = customers.update(customerId, { accountId: null });
  audit.record('member.removed', { accountId: customer.accountId, customerId });
  return updated;
}

module.exports = { addMember, removeMember, assertActive };
