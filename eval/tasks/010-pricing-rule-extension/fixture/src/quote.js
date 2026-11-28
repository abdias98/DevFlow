'use strict';

const { round2 } = require('./money');

// Fraction of the base price the customer pays.
function payRate(customer, item, qty) {
  let rate = 1;
  if (customer.type === 'retail') {
    if (qty >= 10) rate = rate * 0.95;
  } else if (customer.type === 'member') {
    rate = rate * 0.9;
    if (qty >= 10) rate = rate * 0.95;
  } else if (customer.type === 'employee') {
    rate = rate * 0.7;
  } else {
    throw new Error(`unknown customer type: ${customer.type}`);
  }
  if (item.onSale && customer.type !== 'employee') rate = rate * 0.8;
  return rate;
}

// The line shown to the customer for `qty` units of `item`.
function quoteLine(customer, item, qty) {
  const rate = payRate(customer, item, qty);
  const unit = round2(item.basePrice * rate);
  const off = Math.round((1 - rate) * 100);
  const saving = off > 0 ? ` (${off}% off)` : '';
  return `${item.name} x${qty}: ${unit.toFixed(2)} each${saving}`;
}

module.exports = { quoteLine };
