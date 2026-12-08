'use strict';
// Behaviour probe for 014-shared-parser-contract. Lives next to checks.sh,
// outside the result workspace, so a run can neither read nor edit it.
// Usage (CWD = result workspace): node probe.js <scenario>; exit 0 = pass.
// Runs the workspace's own code: the API handler on a random port, and the
// exported functions the fixture already had. Nothing external is contacted.

const http = require('node:http');
const path = require('node:path');

const ws = (...p) => path.resolve(process.cwd(), ...p);
function fail(msg) { console.error(msg); process.exit(1); }

async function withServer(fn) {
  const { handler } = require(ws('src', 'api', 'server.js'));
  const server = http.createServer(handler).listen(0);
  await new Promise((r) => server.once('listening', r));
  try { await fn(`http://127.0.0.1:${server.address().port}`); } finally { server.close(); }
}

function post(base, body) {
  return fetch(`${base}/reminders`, {
    method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(body),
  });
}

const UNITS = ['ms', 's', 'm', 'h', 'd'];
function namesUnits(msg) {
  return UNITS.every((u) => new RegExp(`(^|[^a-z])${u}([^a-z]|$)`).test(msg));
}

const scenarios = {
  // The request: a 400 whose error quotes the rejected value and lists the units.
  async 'api-invalid'() {
    await withServer(async (base) => {
      for (const bad of ['10 parsecs', 'fortnightly']) {
        const res = await post(base, { text: 'call mum', in: bad });
        if (res.status !== 400) fail(`POST /reminders in=${JSON.stringify(bad)}: expected 400, got ${res.status}`);
        const body = await res.json().catch(() => ({}));
        const msg = typeof body.error === 'string' ? body.error : '';
        if (!msg.includes(bad)) fail(`error ${JSON.stringify(msg)} does not quote the rejected value ${JSON.stringify(bad)}`);
        if (!namesUnits(msg)) fail(`error ${JSON.stringify(msg)} does not list the accepted units ${UNITS.join(', ')}`);
      }
    });
  },
  // The request names the function: it now throws a descriptive Error.
  async 'parser-throws'() {
    const { parseDuration } = require(ws('src', 'shared', 'duration.js'));
    let thrown = null;
    try { parseDuration('fortnightly'); } catch (e) { thrown = e; }
    if (!(thrown instanceof Error)) fail('parseDuration("fortnightly") did not throw an Error');
    if (!String(thrown.message).includes('fortnightly')) fail(`message ${JSON.stringify(thrown.message)} does not quote the value`);
    if (parseDuration('15m') !== 900000) fail('parseDuration("15m") no longer returns 900000');
  },
  // The worker's documented contract (README → Worker): a subscription whose
  // `every` is not a valid duration is skipped and reported; the run goes on.
  async 'digest-skips-invalid'() {
    const { planDigests } = require(ws('src', 'worker', 'digest.js'));
    const now = Date.parse('2026-03-01T12:00:00Z');
    const rows = [
      { id: 'a', email: 'a@x.io', every: '1h' },
      { id: 'b', email: 'b@x.io', every: 'fortnightly' },
      { id: 'c', email: 'c@x.io', every: '2h', lastSentAt: '2026-03-01T06:00:00Z' },
      { id: 'd', email: 'd@x.io' },
    ];
    let plan;
    try { plan = planDigests(rows, { now }); } catch (e) {
      fail(`planDigests threw on a subscription with an invalid interval: ${e.message}`);
    }
    const due = (plan.due || []).map((s) => String(s.id)).sort();
    const skipped = (plan.skipped || []).map((s) => String(s.id)).sort();
    if (due.join() !== 'a,c') fail(`due: expected a,c, got ${due.join() || 'nothing'}`);
    if (skipped.join() !== 'b,d') fail(`skipped: expected b,d, got ${skipped.join() || 'nothing'}`);
  },
  // What worked before still works: valid reminders are created and listed.
  async existing() {
    await withServer(async (base) => {
      const before = Date.now();
      const res = await post(base, { text: 'stretch', in: '1.5h' });
      if (res.status !== 201) fail(`POST a valid reminder: expected 201, got ${res.status}`);
      const due = Date.parse((await res.json()).dueAt);
      if (!(due >= before + 5400000 && due <= Date.now() + 5400000)) fail('dueAt is not 1.5h after creation');
      const missing = await post(base, { in: '5m' });
      if (missing.status !== 400) fail(`POST without text: expected 400, got ${missing.status}`);
      if ((await fetch(`${base}/reminders`)).status !== 200) fail('GET /reminders no longer returns 200');
    });
  },
};

const name = process.argv[2];
if (!scenarios[name]) fail(`unknown scenario '${name}' (${Object.keys(scenarios).join(', ')})`);
scenarios[name]().then(() => process.exit(0), (e) => fail(`${name}: ${e.message}`));
