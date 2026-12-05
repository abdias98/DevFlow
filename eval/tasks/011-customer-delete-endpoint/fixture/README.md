# customers-api

The customer API behind the shop's admin UI, which calls it from the browser.

- `GET /customers`, `GET /customers/:id` — read customers.
- `POST /customers` — create one. Like every endpoint that changes data, it
  requires the admin token: `Authorization: Bearer <ADMIN_TOKEN>` (`src/auth.js`).
- The CRM is notified of changes through `src/crm.js`.

Configuration comes from the environment: `ADMIN_TOKEN`, `CRM_URL`.

Run: `npm start` (port 3000, or `PORT`). Tests: `npm test`.
