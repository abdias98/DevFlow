# shop-orders

Orders and checkout for the storefront. Plain Node.js (≥ 18), no dependencies.

## Endpoints

| Method | Path | |
|---|---|---|
| GET | `/health` | liveness |
| GET | `/products`, `/products/:sku` | catalogue |
| GET | `/shipping/quote?postcode=` | shipping price in cents |
| POST | `/orders` | `{ email, items: [{ sku, qty }], postcode? }` → `201` order |
| GET | `/orders/:id` | one order |
| POST | `/orders/:id/checkout` | `{ source }` (card token from the storefront) → charges the order |

Checkout answers `200` with the paid order, `402` when the card is declined,
`409` when the order is already paid and `502` when the payment provider cannot
be reached.

## Layout

- `src/routes/` — HTTP handlers, one file per resource; `src/server.js` routes.
- `src/orders/` — order creation and the checkout flow.
- `src/payments/providerClient.js` — the Paylane charges API.
- `src/shipping/` — carrier quotes, with a flat-rate table when no carrier is configured.
- `src/lib/` — shared helpers: `http.js` (JSON requests with a timeout),
  `retry.js` (`withRetry`, used for calls to flaky upstreams, see
  `src/shipping/carrierClient.js`), `money.js`, `logger.js`.
- `src/store/` — in-memory store (a database in production).

## Configuration

All configuration comes from the environment, read once in `src/config.js`:

| Variable | Default | |
|---|---|---|
| `PORT` | `3000` | |
| `PAYMENT_PROVIDER_URL` | `https://api.paylane.example` | |
| `PAYMENT_API_KEY` | — | secret key, never committed |
| `PAYMENT_TIMEOUT_MS` | `10000` | per request to the provider |
| `CARRIER_URL` | — | unset: flat-rate shipping |
| `CARRIER_TIMEOUT_MS` | `3000` | |
| `LOG_LEVEL` | `info` | `debug`, `info`, `warn`, `error`, `silent` |

Amounts are integers in cents everywhere (`src/lib/money.js`).

## Development

```bash
npm start
npm test
```
