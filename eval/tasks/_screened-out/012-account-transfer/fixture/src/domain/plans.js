'use strict';
const { DomainError } = require('./errors');

// seats: null means unlimited.
const PLANS = Object.freeze({
  starter: Object.freeze({ name: 'starter', seats: 3, monthlyPrice: 49 }),
  team: Object.freeze({ name: 'team', seats: 10, monthlyPrice: 199 }),
  enterprise: Object.freeze({ name: 'enterprise', seats: null, monthlyPrice: 990 }),
});

function getPlan(name) {
  const plan = PLANS[name];
  if (!plan) throw new DomainError('VALIDATION', `unknown plan ${name}`, 422);
  return plan;
}

function planNames() {
  return Object.keys(PLANS);
}

module.exports = { getPlan, planNames };
