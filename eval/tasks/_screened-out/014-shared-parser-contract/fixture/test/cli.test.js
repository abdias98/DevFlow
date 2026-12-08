'use strict';
const test = require('node:test');
const assert = require('node:assert');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { main } = require('../src/cli/relay');
const { subscriptions } = require('../src/store');

function capture() {
  let text = '';
  return { write: (s) => { text += s; }, get text() { return text; } };
}

test('import then dry-run digest', () => {
  subscriptions.clear();
  const file = path.join(fs.mkdtempSync(path.join(os.tmpdir(), 'relay-')), 'subs.json');
  fs.writeFileSync(file, JSON.stringify([{ id: 'p1', email: 'a@x.io', every: '1d' }]));
  const out = capture();
  assert.strictEqual(main(['import', file], out), 0);
  assert.strictEqual(main(['digest', '--dry-run'], out), 0);
  assert.match(out.text, /imported 1 subscriptions/);
  assert.match(out.text, /due {6}p1 {2}every 1d/);
});

test('unknown command prints usage', () => {
  const orig = process.stderr.write;
  process.stderr.write = () => true;
  try { assert.strictEqual(main(['nope'], capture()), 2); } finally { process.stderr.write = orig; }
});
