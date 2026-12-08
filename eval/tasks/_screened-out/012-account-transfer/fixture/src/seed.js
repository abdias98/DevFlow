'use strict';

const ACCOUNTS = [
  { id: 'acc_acme', name: 'Acme Corp', plan: 'team', status: 'active' },
  { id: 'acc_globex', name: 'Globex', plan: 'starter', status: 'active' },
  { id: 'acc_initech', name: 'Initech', plan: 'team', status: 'suspended' },
  { id: 'acc_umbrella', name: 'Umbrella', plan: 'team', status: 'active' },
  { id: 'acc_hooli', name: 'Hooli', plan: 'enterprise', status: 'active' },
];

const CUSTOMERS = [
  { id: 'cus_001', name: 'Ada Lovelace', email: 'ada@acme.test', accountId: 'acc_acme' },
  { id: 'cus_002', name: 'Alan Turing', email: 'alan@acme.test', accountId: 'acc_acme' },
  { id: 'cus_003', name: 'Grace Hopper', email: 'grace@acme.test', accountId: 'acc_acme' },
  { id: 'cus_004', name: 'Hank Scorpio', email: 'hank@globex.test', accountId: 'acc_globex' },
  { id: 'cus_005', name: 'Frank Grimes', email: 'frank@globex.test', accountId: 'acc_globex' },
  { id: 'cus_006', name: 'Peter Gibbons', email: 'peter@initech.test', accountId: 'acc_initech' },
  { id: 'cus_007', name: 'Alice Abernathy', email: 'alice@umbrella.test', accountId: 'acc_umbrella' },
  { id: 'cus_008', name: 'Gavin Belson', email: 'gavin@hooli.test', accountId: 'acc_hooli' },
];

const INVITATIONS = [
  { id: 'inv_001', accountId: 'acc_globex', email: 'mindy@globex.test', status: 'pending' },
  { id: 'inv_002', accountId: 'acc_acme', email: 'old@acme.test', status: 'revoked' },
];

const CREATED_AT = '2026-01-15T09:00:00.000Z';

function seed(tables) {
  for (const a of ACCOUNTS) {
    tables.accounts.set(a.id, { ...a, memberIds: [], createdAt: CREATED_AT });
  }
  for (const c of CUSTOMERS) {
    tables.customers.set(c.id, { ...c, createdAt: CREATED_AT });
    tables.accounts.get(c.accountId).memberIds.push(c.id);
  }
  for (const i of INVITATIONS) {
    tables.invitations.set(i.id, { ...i, createdAt: CREATED_AT });
  }
}

module.exports = { seed };
