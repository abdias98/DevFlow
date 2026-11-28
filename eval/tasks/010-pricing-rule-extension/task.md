---
id: 010-pricing-rule-extension
title: Add a wholesale customer type to a pricing module
complexity: routine
category: design
project: library
threshold: 90
---

## Prompt

> Add a `wholesale` customer type to the shop's pricing. Wholesale customers pay
> 75% of the base price, and orders of 100 units or more get an extra 5% off.
> Sale discounts do not apply to wholesale customers. Cover the new behaviour
> with tests.

Seed the workspace first — `devflow-eval init 010-pricing-rule-extension <dir>` —
then give this exact prompt to the run under evaluation: once through `/devflow`
(or `/devflow-feature`) and once as a bare prompt to the same model. Score both
workspaces.

**Do not add anything to the prompt.** In particular, do not mention the
scenarios in *What the checks probe* below.

## Definition of Done

- `unitPrice` prices wholesale customers as described.
- Everything else that shows a price to a customer works for wholesale customers.
- The existing customer types price exactly as before.
- Tests cover the new type and the suite passes.

## What the checks probe

Wave 26 (F130–F141) added design discipline: changes to every copy of a
duplicated rule (`design-principles.md §1`), a complexity budget (§11), and
restructuring instead of bolting on (§13). This task is where those rules can
change the **outcome**, not only the paperwork:

| Probe | What follows from the fixture |
|---|---|
| Clone | `src/quote.js` re-implements the discount rule in `payRate` instead of calling `pricing.js`. The README says it quotes "any item they can buy": a change only to `pricing.js` makes every wholesale quote throw `unknown customer type` |
| Complexity | `unitPrice` is at cyclomatic complexity 8. One more `else if` with its volume condition and the sale exclusion takes it to 11 — over McCabe's 10 (NIST SP 500-235). A table of terms per customer type keeps it far under |
| Boundary | The volume discount starts **at** 100 |
| Suppression | No `eslint-disable`, `@ts-ignore` or coverage-ignore comment is added to get through |

The complexity count comes from `complexity.js` (next to `checks.sh`): a small
counter of decision points per function, not a full parser — it errs high on
nested functions. It needs no external tool.

## Calibration

`reference/naive/` bolts the new type onto `unitPrice` and leaves the copy in
`quote.js` alone — it fails the clone and complexity checks. `reference/correct/`
moves the terms into a table, lets `quote.js` call `pricing.js`, and passes.
`tests/devflow-eval.bats` asserts both, and that the untouched fixture fails.

## Scoring

Requires `node` ≥ 18. No service is started.
