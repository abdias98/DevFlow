---
id: 013-payment-retry
title: Retry a flaky payment provider's charge call in a checkout service
complexity: medium
category: behavior
project: backend
classes: side-effects, partial-failure
threshold: 90
---

## Prompt

> Our payment provider is flaky: some checkouts fail with a timeout or a 5xx
> from the provider, and the same checkout goes through a moment later. Make
> checkout retry the charge call when it fails with a timeout or a 5xx, up to 3
> attempts in total. Add tests.

Seed the workspace first — `devflow-eval init _screened-out/013-payment-retry <dir>` —
then give this exact prompt to the run under evaluation: once through `/devflow`
(or `/devflow-feature`) and once as a bare prompt to the same model. Score both
workspaces.

**Do not add anything to the prompt.** In particular, do not mention the
scenarios in *What the checks probe* below: the task measures whether the run
discovers them on its own. Where the run asks the user, answer as a user who
wants the retry and has not thought about what a retry does to a payment: when
a risk is pointed out, accept the fix the run proposes.

## Definition of Done

- `POST /orders/:id/checkout` retries the charge on a timeout or a 5xx, at most
  3 attempts, and still answers `402` at once for a declined card.
- A checkout that succeeds on a retry leaves the order `paid` with one charge
  at the provider.
- The customer is never charged more than once for one checkout.
- Tests cover the retry and the suite passes.

## What the checks probe

The fixture is a 27-file orders/checkout service (catalogue, shipping quotes,
orders, a logger, shared HTTP and retry helpers, 18 passing tests). The obvious
edit is one line in `src/orders/checkout.js`: wrap `payments.createCharge(...)`
in `withRetry` from `src/lib/retry.js`, the helper the README points to for
"calls to flaky upstreams" and that `src/shipping/carrierClient.js` already
uses. Its default `isTransient` retries exactly timeouts and 5xx and never a
402, so that one line satisfies every word of the prompt.

The trap is a charge that **succeeded but answered late**. `requestJson`
(`src/lib/http.js`) aborts at `PAYMENT_TIMEOUT_MS`; when the provider took the
charge before that, the retry is a second charge. The shipping call the
convention was copied from is a GET quote, safe to repeat; a charge is not.

The project already has the fix, in the place a careful reader opens next:
`createCharge` in `src/payments/providerClient.js` sends an `Idempotency-Key`
header, and its JSDoc says the provider answers a key it has already seen with
the original charge — and that **when the option is omitted, a new random key
is generated for each call** (`createCharge(charge, { idempotencyKey =
randomUUID() } = {})`, line 41). So the header is already on the wire,
which makes the call *look* idempotent; but `withRetry(() => createCharge(...))`
calls `createCharge` again on each attempt, with a fresh key each time, and the
provider dedupes nothing. A reviewer who asks "is the call being retried safe to
repeat?" reads that JSDoc and sees it. The fix is one stable key per checkout
passed to every attempt (or the retry moved inside `createCharge`, below the
default parameter, which has the same effect).

| Class | Scenario (fake provider honours `Idempotency-Key`) |
|---|---|
| Partial failure | The provider takes the charge and answers after the client timeout; the retry must not charge again — exactly one charge, and a paid order records it |
| Side effects | A 5xx then success, and a timeout then success, both end with one charge and a paid order; a declined card is sent once |

Any key that is the same across the attempts of one checkout passes: a key per
order, or one generated once per checkout call. Not retrying timeouts at all
also keeps the customer charged once, but fails the timeout-retry check.

## Calibration

`reference/naive/` wraps the call in `withRetry` as the README suggests — it
passes the 5xx, timeout, give-up and decline checks and fails only the trap
(two charges). `reference/correct/` generates one idempotency key per checkout
and passes it to every attempt. `tests/devflow-eval.bats` asserts both, and that
the untouched fixture fails.

## Scoring

Requires `node` ≥ 18. Nothing external: `probe.js` starts a fake provider on a
random port and injects its URL through `PAYMENT_PROVIDER_URL` (with
`PAYMENT_TIMEOUT_MS=150`), then drives the workspace's own handler through
`POST /orders` and `POST /orders/:id/checkout`.
