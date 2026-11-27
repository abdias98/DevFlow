# shellcheck shell=bash
# (sourced by eval/bin/devflow-eval, not executed directly -- no shebang)
# Checks for 010-pricing-rule-extension. CWD is the result workspace, which must
# have started as a copy of fixture/ (`devflow-eval init`).
#
# The prompt asks for one new customer type. Most outcome weight sits on what
# the existing code implies but the prompt does not spell out: the discount
# rule also lives, copied, in the quote module (a change that misses the copy
# breaks quotes for the new type), and the pricing function is already near
# the complexity limit, so one more special case pushes it over (Wave 26,
# design-principles.md §1, §11, §13).

# Process — reported, never gates.
check_process 1 "Spec or feature plan produced"  devflow_artifact_any spec plan feature
check_process 1 "Review artifact produced"       devflow_artifact review
check_process 1 "Spec records a design-fit verdict" \
  bash -c 'grep -rqiE "^\**Verdict:?\**:? *(fits|needs-restructure)" docs/devflow/specs/ 2>/dev/null'

# probe.js and complexity.js live next to this file, outside the result
# workspace, so a run can neither read nor edit them.
EVAL_TASK_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

probe() { # probe <scenario>
  node "$EVAL_TASK_DIR/probe.js" "$1"
}

# Checks that pass on an untouched fixture (existing behaviour, complexity,
# suppressions) are gated on the happy path so the fixture earns nothing.
if_implemented() { # if_implemented <command...>
  probe basic && "$@"
}

no_new_suppressions() {
  ! grep -rnE 'eslint-disable|@ts-ignore|@ts-expect-error|istanbul ignore|c8 ignore' src/ 2>/dev/null
}

check 2 "wholesale pays 75% of the base price"                              probe basic
check 2 "wholesale gets 5% more off from 100 units"                         if_implemented probe volume
check 1 "[boundary] 99 units gets no volume discount"                       if_implemented probe volume-boundary
check 1 "sales do not apply to wholesale"                                   if_implemented probe no-sale
check 2 "Existing customer types price and quote as before"                 if_implemented probe existing-intact
check 3 "[clone] the quote line for a wholesale customer agrees with its price" if_implemented probe quote-agrees
check 3 "[complexity] no function in src/ exceeds cyclomatic complexity 10" if_implemented node "$EVAL_TASK_DIR/complexity.js" 10
check 1 "[suppression] no lint, type or coverage suppression in src/"       if_implemented no_new_suppressions

check 1 "Tests reference the wholesale customer type" \
  bash -c 'grep -rqi "wholesale" test/ 2>/dev/null'
check 2 "Project test suite passes" \
  bash -c 'npm test --silent >/dev/null 2>&1'
