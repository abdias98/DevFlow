#!/usr/bin/env node
'use strict';
const fs = require('node:fs');
const { formatDuration } = require('../shared');
const { subscriptions } = require('../store');
const { planDigests } = require('../worker/digest');

const USAGE = `usage:
  relay import <file.json>     load subscriptions from a partner export
  relay digest --dry-run       print which subscriptions are due`;

function importFile(file) {
  const rows = JSON.parse(fs.readFileSync(file, 'utf8'));
  if (!Array.isArray(rows)) throw new Error(`${file}: expected a JSON array`);
  for (const row of rows) subscriptions.put(row);
  return rows.length;
}

function main(argv, out = process.stdout) {
  const [cmd, arg] = argv;
  if (cmd === 'import' && arg) {
    out.write(`imported ${importFile(arg)} subscriptions\n`);
    return 0;
  }
  if (cmd === 'digest' && arg === '--dry-run') {
    const { due, skipped } = planDigests(subscriptions.list());
    for (const sub of due) out.write(`due      ${sub.id}  every ${formatDuration(sub.everyMs)}\n`);
    for (const s of skipped) out.write(`skipped  ${s.id}  ${s.reason}\n`);
    return 0;
  }
  process.stderr.write(`${USAGE}\n`);
  return 2;
}

if (require.main === module) process.exitCode = main(process.argv.slice(2));

module.exports = { main };
