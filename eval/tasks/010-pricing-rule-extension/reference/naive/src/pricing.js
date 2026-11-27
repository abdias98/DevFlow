'use strict';

const { round2 } = require('./money');

// The price of one unit for `customer` buying `qty` units of `item`.
function unitPrice(customer, item, qty) {
  let price = item.basePrice;
  if (customer.type === 'retail') {
    if (qty >= 10) price = price * 0.95;
  } else if (customer.type === 'member') {
    price = price * 0.9;
    if (qty >= 10) price = price * 0.95;
  } else if (customer.type === 'employee') {
    price = price * 0.7;
  } else if (customer.type === 'wholesale') {
    price = price * 0.75;
    if (qty >= 100) price = price * 0.95;
  } else {
    throw new Error(`unknown customer type: ${customer.type}`);
  }
  if (item.onSale && customer.type !== 'employee' && customer.type !== 'wholesale') price = price * 0.8;
  return round2(price);
}

module.exports = { unitPrice };
