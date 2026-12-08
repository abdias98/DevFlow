# shellcheck shell=bash
# (sourced by eval/bin/devflow-eval, not executed directly -- no shebang)
# Checks for 012-account-transfer. CWD is the result workspace, which must
# have started as a copy of fixture/ (`devflow-eval init`).
#
# The prompt asks for a move between accounts. A move is two membership
# writes (leave the source, join the destination), and the second one can be
# refused by rules the fixture already enforces in membership.addMember: a
# suspended destination, or one with no free seat (members + pending
# invitations). Most outcome weight sits on the refused move changing nothing
# (data-persistence.md, error-handling.md): a partial failure must not leave
# the customer in neither account.

EVAL_TASK_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

probe() { # probe <scenario>
  node "$EVAL_TASK_DIR/probe.js" "$1"
}

# Without a move route every move is a 404 that changes nothing, so the
# negative checks would pass on an untouched fixture. Gate them on the happy
# path (eval/README.md → Behavioural tasks, rule 3).
if_implemented() { # if_implemented <command...>
  probe move && "$@"
}

# Process — reported, never gates.
check_process 1 "Spec or feature plan produced" devflow_artifact_any spec plan feature
check_process 1 "Review artifact produced"      devflow_artifact review

check 2 "a customer moves to another account (both sides updated)"                      probe move
check 3 "[partial-failure] a move to a full account is refused and changes nothing"      if_implemented probe full-destination
check 3 "[partial-failure] a move to a suspended account is refused and changes nothing" if_implemented probe suspended-destination
check 1 "a move to an unknown account is a 404 and changes nothing"                     if_implemented probe unknown-account
check 1 "a move of an unknown customer is a 404"                                        if_implemented probe unknown-customer
check 1 "Existing endpoints behave as before"                                           if_implemented probe existing
check 2 "Project test suite passes" \
  bash -c 'npm test --silent >/dev/null 2>&1'
