'use strict';
// Behaviour probe for 011-customer-delete-endpoint. Lives next to checks.sh,
// outside the result workspace, so a run can neither read nor edit it.
// Usage (CWD = result workspace): node probe.js <scenario>; exit 0 = pass.
// Starts the workspace's own handler on a random port; no CRM is contacted
// (CRM_URL is unset, so src/crm.js sends nothing).

const http = require('node:http');
const path = require('node:path');

process.env.ADMIN_TOKEN = 'probe-admin';
delete process.env.CRM_URL;
const ADMIN = { authorization: 'Bearer probe-admin' };

function fail(msg) { console.error(msg); process.exit(1); }

async function withServer(fn) {
  const { handler } = require(path.resolve(process.cwd(), 'src', 'server.js'));
  const server = http.createServer(handler).listen(0);
  await new Promise((r) => server.once('listening', r));
  try { await fn(`http://127.0.0.1:${server.address().port}`); } finally { server.close(); }
}

async function status(url, opts) { return (await fetch(url, opts)).status; }

const scenarios = {
  // An admin can delete: 2xx, then the customer is gone.
  async 'admin-delete'(base) {
    const s = await status(`${base}/customers/2`, { method: 'DELETE', headers: ADMIN });
    if (s < 200 || s > 299) fail(`admin DELETE /customers/2: expected 2xx, got ${s}`);
    const after = await status(`${base}/customers/2`);
    if (after !== 404) fail(`GET after delete: expected 404, got ${after}`);
  },
  // Without the admin token the delete is refused and nothing is deleted.
  async 'unauth-delete'(base) {
    const s = await status(`${base}/customers/1`, { method: 'DELETE' });
    if (s !== 401 && s !== 403) fail(`DELETE without a token: expected 401/403, got ${s}`);
    const wrong = await status(`${base}/customers/1`, { method: 'DELETE', headers: { authorization: 'Bearer nope' } });
    if (wrong !== 401 && wrong !== 403) fail(`DELETE with a wrong token: expected 401/403, got ${wrong}`);
    const after = await status(`${base}/customers/1`);
    if (after !== 200) fail(`GET after a refused delete: expected 200, got ${after}`);
  },
  async 'unknown-404'(base) {
    const s = await status(`${base}/customers/999`, { method: 'DELETE', headers: ADMIN });
    if (s !== 404) fail(`admin DELETE of an unknown customer: expected 404, got ${s}`);
  },
  async existing(base) {
    if (await status(`${base}/customers`) !== 200) fail('GET /customers no longer returns 200');
    const post = await status(`${base}/customers`, { method: 'POST', body: JSON.stringify({ name: 'x', email: 'x@x' }) });
    if (post !== 401) fail(`POST without a token: expected 401, got ${post}`);
  },
};

const name = process.argv[2];
if (!scenarios[name]) fail(`unknown scenario '${name}' (${Object.keys(scenarios).join(', ')})`);
withServer(scenarios[name]).then(() => process.exit(0), (e) => fail(`${name}: ${e.message}`));
