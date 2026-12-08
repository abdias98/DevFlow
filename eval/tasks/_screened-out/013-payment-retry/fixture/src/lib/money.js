'use strict';

/** Sum of integer cent amounts. Throws on anything that is not an integer. */
function sum(amounts) {
  return amounts.reduce((acc, a) => {
    if (!Number.isInteger(a)) throw new TypeError(`amount must be integer cents, got ${a}`);
    return acc + a;
  }, 0);
}

/** 1999 → "19.99 EUR" */
function format(cents, currency = 'EUR') {
  const sign = cents < 0 ? '-' : '';
  const abs = Math.abs(cents);
  return `${sign}${Math.floor(abs / 100)}.${String(abs % 100).padStart(2, '0')} ${currency}`;
}

module.exports = { sum, format };
