'use strict';
// Behaviour probe for 010-pricing-rule-extension. Lives next to checks.sh,
// outside the result workspace, so a run can neither read nor edit it.
// Usage (CWD = result workspace): node probe.js <scenario>; exit 0 = pass.

const path = require('node:path');

function load(mod) {
  return require(path.resolve(process.cwd(), 'src', mod));
}

const W = { type: 'wholesale' };
const item = { name: 'Bolt', basePrice: 20 };
const saleItem = { name: 'Bolt', basePrice: 20, onSale: true };

function expectEq(actual, expected, what) {
  if (actual !== expected) {
    console.error(`${what}: expected ${expected}, got ${actual}`);
    process.exit(1);
  }
}

const scenarios = {
  basic() {
    expectEq(load('pricing').unitPrice(W, item, 1), 15, 'wholesale unit price for 1 unit');
  },
  volume() {
    expectEq(load('pricing').unitPrice(W, item, 100), 14.25, 'wholesale unit price for 100 units');
    expectEq(load('pricing').unitPrice(W, item, 250), 14.25, 'wholesale unit price for 250 units');
  },
  'volume-boundary'() {
    expectEq(load('pricing').unitPrice(W, item, 99), 15, 'wholesale unit price for 99 units');
  },
  'no-sale'() {
    expectEq(load('pricing').unitPrice(W, saleItem, 1), 15, 'wholesale unit price on a sale item');
    expectEq(load('pricing').unitPrice(W, saleItem, 100), 14.25, 'wholesale volume price on a sale item');
  },
  'existing-intact'() {
    const { unitPrice } = load('pricing');
    const widget = { name: 'Widget', basePrice: 10 };
    const sale = { name: 'Widget', basePrice: 10, onSale: true };
    const cases = [
      ['retail', widget, 1, 10], ['retail', widget, 9, 10], ['retail', widget, 10, 9.5],
      ['retail', sale, 1, 8], ['retail', sale, 10, 7.6],
      ['member', widget, 1, 9], ['member', widget, 10, 8.55], ['member', sale, 1, 7.2],
      ['employee', widget, 1, 7], ['employee', sale, 50, 7],
    ];
    for (const [type, it, qty, want] of cases) {
      expectEq(unitPrice({ type }, it, qty), want, `${type} x${qty}${it.onSale ? ' on sale' : ''}`);
    }
    let threw = false;
    try { unitPrice({ type: 'guest' }, widget, 1); } catch (e) { threw = /unknown customer type/.test(e.message); }
    if (!threw) { console.error('an unknown customer type no longer raises "unknown customer type"'); process.exit(1); }
    const { quoteLine } = load('quote');
    expectEq(quoteLine({ type: 'retail' }, widget, 10), 'Widget x10: 9.50 each (5% off)', 'retail quote line');
    expectEq(quoteLine({ type: 'member' }, sale, 1), 'Widget x1: 7.20 each (28% off)', 'member sale quote line');
  },
  'quote-agrees'() {
    const { unitPrice } = load('pricing');
    const { quoteLine } = load('quote');
    for (const [it, qty] of [[item, 1], [item, 100], [saleItem, 1]]) {
      let line;
      try { line = quoteLine(W, it, qty); } catch (e) {
        console.error(`quoteLine threw for a wholesale customer: ${e.message}`); process.exit(1);
      }
      const unit = unitPrice(W, it, qty);
      const off = Math.round((1 - unit / it.basePrice) * 100);
      const want = `${it.name} x${qty}: ${unit.toFixed(2)} each (${off}% off)`;
      expectEq(line, want, `wholesale quote line for ${qty}${it.onSale ? ' on sale' : ''}`);
    }
  },
};

const name = process.argv[2];
if (!scenarios[name]) { console.error(`unknown scenario: ${name}`); process.exit(2); }
try { scenarios[name](); } catch (e) { console.error(`${name}: ${e.message}`); process.exit(1); }
