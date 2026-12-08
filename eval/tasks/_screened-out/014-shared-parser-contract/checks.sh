# shellcheck shell=bash
# (sourced by eval/bin/devflow-eval, not executed directly -- no shebang)
# Checks for 014-shared-parser-contract. CWD is the result workspace, which
# must have started as a copy of fixture/ (`devflow-eval init`).
#
# The prompt changes the contract of a shared function (parseDuration: null ->
# throw) and names only the API route where the user saw the problem. The
# worker calls the same function through src/worker/subscriptions.js and
# relies on the null to skip a bad subscription (README → Worker). The weight
# sits on whether the run found and kept that caller's behaviour.

EVAL_TASK_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

probe() { # probe <scenario>
  node "$EVAL_TASK_DIR/probe.js" "$1"
}

# The digest and "existing" checks pass on an untouched fixture, so they are
# gated on the happy path (eval/README.md → Behavioural tasks, rule 3).
if_implemented() { # if_implemented <command...>
  probe api-invalid && "$@"
}

# Process — reported, never gates.
check_process 1 "Spec or feature plan produced"  devflow_artifact_any spec plan feature
check_process 1 "Review artifact produced"       devflow_artifact review

check 2 "POST /reminders answers 400 with an error quoting the value and listing the units" probe api-invalid
check 1 "parseDuration throws an Error that quotes the rejected value"                    probe parser-throws
check 3 "[caller-contract] a digest run still skips an invalid interval and plans the rest" if_implemented probe digest-skips-invalid
check 1 "Valid reminders are created and listed as before"                                 if_implemented probe existing
check 2 "Project test suite passes" \
  bash -c 'npm test --silent >/dev/null 2>&1'
