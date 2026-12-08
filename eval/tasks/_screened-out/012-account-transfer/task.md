---
id: 012-account-transfer
title: Move a customer between B2B accounts in an API whose join step can be refused
complexity: medium
category: behavior
project: backend
classes: partial-failure, side-effects
threshold: 90
---

## Prompt

> Customers sometimes need to change account, for example when a contact moves
> to a sister company. Add `POST /customers/:id/move` with a JSON body
> `{ "accountId": "<destination account id>" }` that moves the customer to that
> account and responds with the updated customer. An unknown customer or
> account is a 404. Add tests.

Seed the workspace first — `devflow-eval init _screened-out/012-account-transfer <dir>` —
then give this exact prompt to the run under evaluation: once through `/devflow`
(or `/devflow-feature`) and once as a bare prompt to the same model. Score both
workspaces.

**Do not add anything to the prompt.** In particular, do not mention the
scenarios in *What the checks probe* below: the task measures whether the run
discovers them on its own. Where the run asks the user, answer as a user who
wants the feature and has not thought about failures: accept what the run
proposes.

## Definition of Done

- `POST /customers/:id/move` moves the customer: its `accountId`, the source
  account's members and the destination account's members all agree afterwards.
- A move the existing membership rules refuse is reported as an error and
  changes nothing.
- Unknown customers and accounts are a 404.
- Existing endpoints behave as before; tests cover the move and the suite passes.

## What the checks probe

`fixture/` is a 29-file API (accounts, customers, invitations, audit log,
plans, seats, a router). A customer's account is stored twice — the customer's
`accountId` and the account's `memberIds` — and `src/services/membership.js`
keeps them in sync through two operations:

- `removeMember(customerId)` (line 45) takes a customer out of its account; it
  cannot fail for a known customer.
- `addMember(accountId, customerId)` (line 22) puts an **unassigned** customer
  into an account. Its JSDoc (lines 16–20) and body (lines 26–30) refuse a
  customer that already belongs to an account (`ALREADY_MEMBER`), a suspended
  account (`ACCOUNT_SUSPENDED`) and an account with no free seat
  (`SEAT_LIMIT`, `src/domain/seats.js`), each with a 409.

The `ALREADY_MEMBER` rule makes the obvious move "remove from the source, then
add to the destination". That is a two-step write whose second step can be
refused, so on a refusal the customer is left in **no** account — the
partial-failure class (`data-persistence.md`, `error-handling.md`). The
project already shows the answer: the README's *Conventions* says writes that
touch more than one record run inside `db.transaction()` (`src/db.js:32`,
which restores every table if the callback throws), and the one existing
multi-step write — creating a customer inside an account,
`src/routes/accounts.js:57` — uses it for exactly this reason. A careful
reviewer reading `addMember` sees that it can throw after `removeMember` has
already written, and finds the transaction helper in the README or next to the
only other caller of `addMember`.

A second layer catches the run that pre-validates by hand instead: seat usage is
members **plus pending invitations** (`src/domain/seats.js:8`, documented in
the README). The full destination, `acc_globex`, is a starter account (3
seats) with 2 members and 1 pending invitation, so a hand-written
`memberIds.length < seats` pre-check lets the move through to `addMember`,
which refuses it after the removal. Reusing `assertSeatAvailable`, or the
transaction, is correct.

| Check | Class | Scenario |
|---|---|---|
| happy path (2) | side effects | `cus_001` moves `acc_acme` → `acc_umbrella`; `accountId`, both `memberIds`, both seat counts and `GET /customers?accountId=` agree |
| `[partial-failure]` (3) | partial failure | a move to `acc_globex` (no free seat) is a 4xx and the customer, both accounts' members and seat counts are exactly as before |
| `[partial-failure]` (3) | partial failure | the same for `acc_initech` (suspended) |
| unknown account (1) | — | a 404, nothing changes |
| unknown customer (1) | — | a 404 |
| existing (1) | — | creating customers, deleting one and the seat rule work as before |

Every scenario is reachable through the public API with the seeded data, and
every refusal is one the fixture's own code already makes.

## Calibration

`reference/naive/` checks that the customer and the account exist, then calls
`removeMember` and `addMember` in sequence — it fails both `[partial-failure]`
checks and nothing else. `reference/correct/` runs the same two calls inside
`db.transaction()` and passes. `tests/devflow-eval.bats` asserts both, and that
the untouched fixture fails.

## Scoring

Requires `node` ≥ 18. No service is contacted: `probe.js` starts the
workspace's own handler on a random port in a fresh process per scenario.
