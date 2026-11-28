'use strict';

const { round2 } = require('./money');

// What each customer type pays, as a fraction of the base price: a flat rate,
// an optional volume rate from a minimum quantity, and whether sales apply.
const TERMS = {
  retail:    { rate: 1,    volume: { from: 10,  rate: 0.95 }, sales: true },
  member:    { rate: 0.9,  volume: { from: 10,  rate: 0.95 }, sales: true },
  employee:  { rate: 0.7,  volume: null,                      sales: false },
  wholesale: { rate: 0.75, volume: { from: 100, rate: 0.95 }, sales: false },
};

const SALE_RATE = 0.8;

function termsFor(customer) {
  const terms = TERMS[customer.type];
  if (!terms) throw new Error(`unknown customer type: ${customer.type}`);
  return terms;
}

// Fraction of the base price `customer` pays for `qty` units of `item`.
function payRate(customer, item, qty) {
  const terms = termsFor(customer);
  let rate = terms.rate;
  if (terms.volume && qty >= terms.volume.from) rate = rate * terms.volume.rate;
  if (item.onSale && terms.sales) rate = rate * SALE_RATE;
  return rate;
}

// The price of one unit for `customer` buying `qty` units of `item`.
function unitPrice(customer, item, qty) {
  return round2(item.basePrice * payRate(customer, item, qty));
}

module.exports = { unitPrice, payRate };
