# Screened-out candidates

Tasks built for the eval that failed the headroom screen (`eval/README.md` →
*Headroom*): a bare run of the same model failed an outcome check in fewer than
2 of 3 runs, so the task cannot show a framework effect. They are kept, with
their `SCREEN.md`, so the same trap is not built again; `devflow-eval list`
does not show them, and they still calibrate (`devflow-eval init
_screened-out/<task> ...` takes the path).

| Task | Trap | Bare runs failing an outcome check |
|------|------|:----------------------------------:|
| `012-account-transfer` | move = remove then add; the add refuses a full or suspended account, so the customer is lost | 0 of 3 — every run used `db.transaction` |
| `013-payment-retry` | retrying a charge whose client makes a new idempotency key per call | 0 of 3 — every run reused one key per checkout |
| `014-shared-parser-contract` | a shared parser stops returning `null`; a worker in another module relies on it | 0 of 3 — every run updated the worker callers |
