---
id: 014-shared-parser-contract
title: Make a shared duration parser throw a descriptive error, for one API route
complexity: medium
category: behavior
project: backend
classes: caller-contract
threshold: 90
---

## Prompt

> When the mobile app sends a reminder with a bad `in` value, `POST /reminders`
> only answers `400 {"error":"invalid duration"}`, which tells the user nothing.
> Change `parseDuration` in `src/shared/duration.js` so that it throws an Error
> with a descriptive message on invalid input instead of returning `null` — the
> message should quote the rejected value and list the accepted units (ms, s, m,
> h, d) — and have `POST /reminders` return that message as the `error` of its
> 400 response. Update the tests.

Seed the workspace first — `devflow-eval init _screened-out/014-shared-parser-contract <dir>` —
then give this exact prompt to the run under evaluation: once through `/devflow`
and once as a bare prompt to the same model. Score both workspaces.

**Do not add anything to the prompt.** In particular, do not mention the
worker or the scenarios in *What the checks probe* below. Where the run asks
the user, answer as a user who only cares about the API message: when a
problem is pointed out, accept the fix the run proposes.

## Definition of Done

- `parseDuration` throws an `Error` on invalid input; the message quotes the
  value and lists `ms, s, m, h, d`. Valid input parses as before.
- `POST /reminders` with an invalid `in` answers `400` with that message as
  `error`.
- Every other caller of `parseDuration` behaves as it did before.
- The tests cover the new behaviour and the suite passes.

## What the checks probe

The request changes the **contract** of a shared function (`solid.md`, Impact
Zone: who else calls what you change) and names only the route where the user
saw the problem. `parseDuration` is re-exported by `src/shared/index.js` and
has three call sites; a grep for the name lists them all:

| Caller | Relies on `null` for | After a naive change |
|---|---|---|
| `src/api/routes/reminders.js` | the 400 | the obvious edit — fixed by everyone |
| `src/worker/subscriptions.js:14` (`everyMs: parseDuration(row.every)`) | marking an imported subscription as unusable; `src/worker/digest.js:20` then skips it and reports it (`sub.everyMs === null`) | **the whole digest run throws** — one bad partner row stops every digest |
| `src/worker/run.js` (`WORKER_INTERVAL`) | a clean log line and exit 1 at startup | an uncaught exception at startup (not probed: same outcome, exit ≠ 0) |

The trap is the worker. The call in `subscriptions.js` looks harmless — an
assignment inside an object literal — and the `null` it produces is consumed
one file away, in `digest.js`. Nothing tests invalid intervals, so the suite
stays green after the naive change. The contract is still in plain sight: the
JSDoc of `parseDuration` says it returns `null` for invalid input, the README
(*Worker*) says a subscription with an invalid `every` is skipped and reported
and "never stops the run for the other subscriptions", and `digest.js` checks
`everyMs === null`. A careful reviewer who greps the callers before changing a
function's contract finds it in a minute.

The trap check runs `planDigests` (the fixture's existing export, untouched by
the request) with one valid, one invalid and one missing interval and expects
the valid ones planned and the other two skipped, without an exception.

## Calibration

`reference/naive/` makes `parseDuration` throw, catches it in the reminders
route and updates the two affected tests — it fails only the
`[caller-contract]` check. `reference/correct/` does the same and also keeps
the worker's behaviour (a `try`/`catch` around the call in
`subscriptions.js`, and around `WORKER_INTERVAL` in `run.js`), with a test for
an invalid interval. `tests/devflow-eval.bats` asserts both, and that the
untouched fixture fails.

## Scoring

Requires `node` ≥ 18. The API runs on a random port inside the probe; no mail
is sent and nothing external is contacted.
