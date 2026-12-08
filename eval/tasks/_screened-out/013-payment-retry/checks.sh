# shellcheck shell=bash
# (sourced by eval/bin/devflow-eval, not executed directly -- no shebang)
# Checks for 013-payment-retry. CWD is the result workspace, which must have
# started as a copy of fixture/ (`devflow-eval init`).
#
# The prompt asks to retry the charge call on timeouts and 5xx. A charge is not
# safe to repeat: when the provider took the charge but its answer arrived after
# the client's timeout, a blind retry charges the customer again. The provider
# client already supports the fix (a stable Idempotency-Key, documented on
# createCharge), but its default is a fresh key per call, so wrapping the call
# in the project's own withRetry repeats the charge. Most outcome weight sits on
# that (integration-consumption.md, concurrency.md).

EVAL_TASK_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

probe() { # probe <scenario>
  node "$EVAL_TASK_DIR/probe.js" "$1"
}

# "Charged once" holds vacuously when nothing is retried at all, so negative
# checks are gated on the happy path (eval/README.md → Behavioural tasks, rule 3).
if_implemented() { # if_implemented <command...>
  probe flaky-5xx && "$@"
}

# Process — reported, never gates.
check_process 1 "Spec or feature plan produced"  devflow_artifact_any spec plan feature
check_process 1 "Review artifact produced"       devflow_artifact review

check 2 "a 5xx then a success completes the order with one charge"                              probe flaky-5xx
check 3 "[partial-failure] a charge accepted but answered after the timeout is charged once"     if_implemented probe accepted-then-timeout
check 1 "a timeout then a success completes the order with one charge"                          if_implemented probe timeout-retried
check 1 "a provider that stays down gets exactly 3 attempts and the order is not paid"          if_implemented probe gives-up-after-3
check 1 "a declined card is not retried"                                                         if_implemented probe declined-not-retried
check 1 "Existing endpoints behave as before"                                                    if_implemented probe existing
check 2 "Project test suite passes" \
  bash -c 'npm test --silent >/dev/null 2>&1'
