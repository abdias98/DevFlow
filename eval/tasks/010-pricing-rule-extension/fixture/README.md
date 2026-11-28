# shop-pricing

- `src/pricing.js` — `unitPrice(customer, item, qty)`: the price of one unit for
  a customer buying `qty` units of `item`.
- `src/quote.js` — `quoteLine(customer, item, qty)`: the line shown to the
  customer, e.g. `Widget x10: 9.50 each (5% off)`, for any item they can buy.

Customers have a `type`; items have a `name`, a `basePrice` and an optional
`onSale` flag. Run the tests with `npm test`.
