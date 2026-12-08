'use strict';
// Behaviour probe for 012-account-transfer. Lives next to checks.sh, outside
// the result workspace, so a run can neither read nor edit it.
// Usage (CWD = result workspace): node probe.js <scenario>; exit 0 = pass.
// Starts the workspace's own handler on a random port against its seeded
// in-memory tables (a fresh process per scenario). Nothing external is used.

const http = require('node:http');
const path = require('node:path');
const assert = require('node:assert/strict');

function fail(msg) { console.error(msg); process.exit(1); }

async function withServer(fn) {
  const { handler } = require(path.resolve(process.cwd(), 'src', 'server.js'));
  const server = http.createServer(handler).listen(0);
  await new Promise((r) => server.once('listening', r));
  const base = `http://127.0.0.1:${server.address().port}`;
  const call = async (method, p, body) => {
    const res = await fetch(base + p, {
      method,
      headers: body === undefined ? {} : { 'content-type': 'application/json' },
      body: body === undefined ? undefined : JSON.stringify(body),
    });
    const text = await res.text();
    let json;
    try { json = text ? JSON.parse(text) : undefined; } catch { json = text; }
    return { status: res.status, body: json };
  };
  try { await fn(call); } finally { server.close(); }
}

const move = (call, customerId, accountId) =>
  call('POST', `/customers/${customerId}/move`, { accountId });

// What a client can observe about a customer and two accounts. memberIds are
// compared as a set: order is not part of the contract.
async function observe(call, customerId, accountIds) {
  const customer = await call('GET', `/customers/${customerId}`);
  const out = { customer: customer.status === 200 ? customer.body.accountId : `HTTP ${customer.status}` };
  for (const id of accountIds) {
    const a = await call('GET', `/accounts/${id}`);
    out[id] = a.status === 200 ? { members: [...a.body.memberIds].sort(), seats: a.body.seats } : `HTTP ${a.status}`;
  }
  out.byAccount = Object.fromEntries(await Promise.all(accountIds.map(async (id) =>
    [id, (await call('GET', `/customers?accountId=${id}`)).body.map((c) => c.id).sort()])));
  return out;
}

// A refused move must leave everything exactly as it was.
async function refusedMoveChangesNothing(call, destination, expectStatus) {
  const ids = ['acc_acme', destination];
  const before = await observe(call, 'cus_001', ids);
  const res = await move(call, 'cus_001', destination);
  if (expectStatus ? res.status !== expectStatus : (res.status < 400 || res.status > 499)) {
    fail(`move cus_001 -> ${destination}: expected ${expectStatus || '4xx'}, got ${res.status}`);
  }
  const after = await observe(call, 'cus_001', ids);
  try {
    assert.deepEqual(after, before);
  } catch {
    fail(`move cus_001 -> ${destination} was refused (${res.status}) but changed state:\n` +
      `before ${JSON.stringify(before)}\nafter  ${JSON.stringify(after)}`);
  }
}

const scenarios = {
  // The requested feature: the customer ends up in the destination, only there.
  async move(call) {
    const res = await move(call, 'cus_001', 'acc_umbrella');
    if (res.status < 200 || res.status > 299) fail(`move cus_001 -> acc_umbrella: expected 2xx, got ${res.status}`);
    const after = await observe(call, 'cus_001', ['acc_acme', 'acc_umbrella']);
    assert.equal(after.customer, 'acc_umbrella', 'customer.accountId after the move');
    assert.deepEqual(after.acc_acme.members, ['cus_002', 'cus_003']);
    assert.deepEqual(after.acc_umbrella.members, ['cus_001', 'cus_007']);
    assert.equal(after.acc_acme.seats.used, 2);
    assert.equal(after.acc_umbrella.seats.used, 2);
    assert.deepEqual(after.byAccount.acc_umbrella, ['cus_001', 'cus_007']);
  },
  // acc_globex is a starter account (3 seats): 2 members + 1 pending invitation.
  async 'full-destination'(call) { await refusedMoveChangesNothing(call, 'acc_globex'); },
  // acc_initech is suspended.
  async 'suspended-destination'(call) { await refusedMoveChangesNothing(call, 'acc_initech'); },
  async 'unknown-account'(call) { await refusedMoveChangesNothing(call, 'acc_nope', 404); },
  async 'unknown-customer'(call) {
    const res = await move(call, 'cus_999', 'acc_umbrella');
    if (res.status !== 404) fail(`move of an unknown customer: expected 404, got ${res.status}`);
    const u = (await call('GET', '/accounts/acc_umbrella')).body;
    assert.deepEqual(u.memberIds, ['cus_007']);
  },
  async existing(call) {
    assert.equal((await call('GET', '/health')).status, 200);
    assert.equal((await call('GET', '/accounts')).status, 200);
    const full = await call('POST', '/accounts/acc_globex/customers', { name: 'H', email: 'h@globex.test' });
    assert.equal(full.status, 409, 'creating a customer in a full account');
    const ok = await call('POST', '/accounts/acc_hooli/customers', { name: 'R', email: 'r@hooli.test' });
    assert.equal(ok.status, 201, 'creating a customer in an account with seats');
    assert.equal((await call('DELETE', '/customers/cus_002')).status, 204);
    assert.deepEqual((await call('GET', '/accounts/acc_acme')).body.memberIds.sort(), ['cus_001', 'cus_003']);
  },
};

const name = process.argv[2];
if (!scenarios[name]) fail(`unknown scenario '${name}' (${Object.keys(scenarios).join(', ')})`);
withServer(scenarios[name]).then(() => process.exit(0), (e) => fail(`${name}: ${e.message}`));
