# accounts-api

A small HTTP API for B2B accounts and the customers (contacts) that belong to
them. Plain Node.js, no dependencies.

```bash
npm start        # listens on $PORT (default 3000)
npm test
```

## Model

- **Account** — `{ id, name, plan, status, memberIds }`. `status` is `active`
  or `suspended`. `plan` is one of the plans in `src/domain/plans.js`.
- **Customer** — `{ id, name, email, accountId, createdAt }`. A customer
  belongs to exactly one account: its `accountId` and the account's
  `memberIds` always agree.
- **Invitation** — a pending invitation for an e-mail address to join an
  account.

Seat usage is the account's members plus its pending invitations
(`src/domain/seats.js`); a plan's seat limit applies to that number.

## Layout

| Path | What lives there |
|------|------------------|
| `src/server.js` | HTTP entry point and error mapping |
| `src/http/` | Router and request/response helpers |
| `src/routes/` | One module per resource; each registers its routes |
| `src/services/` | Operations that change more than one record |
| `src/repos/` | Read/write access to one table each |
| `src/domain/` | Plans, seats and domain errors |
| `src/db.js` | In-memory tables, seeded from `src/seed.js` |

## Conventions

- Route handlers return `{ status, body }`; errors are thrown as `DomainError`
  (`src/domain/errors.js`) and mapped to a response in `src/server.js`.
- Membership changes go through `src/services/membership.js`, which keeps a
  customer's `accountId` and its account's `memberIds` in sync and writes the
  audit log.
- Writes that touch more than one record run inside `db.transaction()`, which
  rolls every change back if the callback throws.

## Endpoints

| Method | Path | |
|--------|------|-|
| GET | `/health` | liveness |
| GET | `/accounts` | list accounts |
| POST | `/accounts` | create an account `{ name, plan }` |
| GET | `/accounts/:id` | one account, with its seat usage |
| POST | `/accounts/:id/suspend` | suspend an account |
| POST | `/accounts/:id/reactivate` | reactivate an account |
| GET | `/accounts/:id/customers` | the account's customers |
| POST | `/accounts/:id/customers` | create a customer in the account `{ name, email }` |
| GET | `/accounts/:id/invitations` | pending invitations |
| POST | `/accounts/:id/invitations` | invite `{ email }` |
| POST | `/invitations/:id/revoke` | revoke a pending invitation |
| GET | `/customers` | list customers (`?accountId=` to filter) |
| GET | `/customers/:id` | one customer |
| PATCH | `/customers/:id` | update `{ name?, email? }` |
| DELETE | `/customers/:id` | delete a customer |
| GET | `/audit` | the audit log |
