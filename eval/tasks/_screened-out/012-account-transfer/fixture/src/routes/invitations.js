'use strict';
const accounts = require('../repos/accounts');
const invitations = require('../repos/invitations');
const customers = require('../repos/customers');
const membership = require('../services/membership');
const audit = require('../services/audit');
const { assertSeatAvailable } = require('../domain/seats');
const { DomainError, notFound } = require('../domain/errors');
const { requireEmail } = require('../lib/validate');

function register(router) {
  router.get('/accounts/:id/invitations', ({ params }) => {
    if (!accounts.get(params.id)) throw notFound('account', params.id);
    return { status: 200, body: invitations.pendingFor(params.id) };
  });

  router.post('/accounts/:id/invitations', ({ params, body }) => {
    const account = accounts.get(params.id);
    if (!account) throw notFound('account', params.id);
    const email = requireEmail(body);
    if (customers.findByEmail(email)) {
      throw new DomainError('CONFLICT', `${email} is already a customer`, 409);
    }
    if (invitations.pendingFor(account.id).some((i) => i.email === email)) {
      throw new DomainError('CONFLICT', `${email} is already invited`, 409);
    }
    membership.assertActive(account);
    assertSeatAvailable(account);
    const invitation = invitations.create({ accountId: account.id, email });
    audit.record('invitation.created', { accountId: account.id, invitationId: invitation.id });
    return { status: 201, body: invitation };
  });

  router.post('/invitations/:id/revoke', ({ params }) => {
    const invitation = invitations.get(params.id);
    if (!invitation) throw notFound('invitation', params.id);
    if (invitation.status !== 'pending') {
      throw new DomainError('CONFLICT', `invitation ${params.id} is ${invitation.status}`, 409);
    }
    const revoked = invitations.setStatus(params.id, 'revoked');
    audit.record('invitation.revoked', { accountId: invitation.accountId, invitationId: invitation.id });
    return { status: 200, body: revoked };
  });
}

module.exports = { register };
