'use strict';

const { round2 } = require('./money');
const { payRate } = require('./pricing');

// The line shown to the customer for `qty` units of `item`.
function quoteLine(customer, item, qty) {
  const rate = payRate(customer, item, qty);
  const unit = round2(item.basePrice * rate);
  const off = Math.round((1 - rate) * 100);
  const saving = off > 0 ? ` (${off}% off)` : '';
  return `${item.name} x${qty}: ${unit.toFixed(2)} each${saving}`;
}

module.exports = { quoteLine };
