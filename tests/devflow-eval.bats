#!/usr/bin/env bats
#
# Tests for the eval scoring engine. We don't run a model here — we feed the
# engine a synthetic task with known pass/fail weights and assert the math,
# the exit code (pass/fail vs threshold), the JSON scorecard, and the helper
# checks. Same dogfooding discipline as devflow-ctl.
#
# Run: ./node_modules/.bin/bats tests/devflow-eval.bats

setup() {
  REPO="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
  EVAL="$REPO/eval/bin/devflow-eval"
  TASK="$BATS_TEST_TMPDIR/task"
  RESULT="$BATS_TEST_TMPDIR/result"
  mkdir -p "$TASK" "$RESULT"
}

# Build a synthetic task with a given threshold and checks body.
make_task() { # make_task <threshold> <checks-body>
  cat > "$TASK/task.md" <<EOF
---
id: synthetic
title: Synthetic scoring task
complexity: routine
threshold: $1
---
EOF
  printf '%s\n' "$2" > "$TASK/checks.sh"
}

@test "score: computes weighted percentage (3 of 5 = 60%)" {
  make_task 50 'check 3 "passes" true
check 2 "fails" false'
  run "$EVAL" score "$TASK" "$RESULT"
  [ "$status" -eq 0 ]
  [[ "$output" == *"3/5 = **60%**"* ]]
  [[ "$output" == *"1 passed, 1 failed"* ]]
}

@test "score: exits 0 when at or above threshold" {
  make_task 60 'check 3 "passes" true
check 2 "fails" false'
  run "$EVAL" score "$TASK" "$RESULT"
  [ "$status" -eq 0 ]
}

@test "score: exits 1 when below threshold" {
  make_task 80 'check 3 "passes" true
check 2 "fails" false'
  run "$EVAL" score "$TASK" "$RESULT"
  [ "$status" -eq 1 ]
}

@test "score: writes a machine-readable scorecard.json" {
  requires_jq
  make_task 50 'check 3 "passes" true
check 2 "fails" false'
  run "$EVAL" score "$TASK" "$RESULT"
  [ -f "$RESULT/scorecard.json" ]
  run jq -r '.percent' "$RESULT/scorecard.json"
  [ "$output" = "60" ]
  run jq -r '.passed' "$RESULT/scorecard.json"
  [ "$output" = "true" ]
}

@test "score: a fully-passing task scores 100%" {
  make_task 100 'check 1 "a" true
check 4 "b" true'
  run "$EVAL" score "$TASK" "$RESULT"
  [ "$status" -eq 0 ]
  [[ "$output" == *"5/5 = **100%**"* ]]
}

@test "helper: devflow_artifact detects a produced spec" {
  mkdir -p "$RESULT/docs/devflow/specs"
  echo "# spec" > "$RESULT/docs/devflow/specs/2026-06-24-x-design.md"
  make_task 50 'check 1 "spec exists" devflow_artifact spec
check 1 "review missing" devflow_artifact review'
  run "$EVAL" score "$TASK" "$RESULT"
  [[ "$output" == *"1/2 = **50%**"* ]]
}

@test "helper: devflow_artifact detects a feature plan written by the feature agent" {
  # devflow-feature writes docs/devflow/features/*-feature-plan.md, not specs/ or plans/.
  mkdir -p "$RESULT/docs/devflow/features"
  echo "# plan" > "$RESULT/docs/devflow/features/2026-09-20-x-feature-plan.md"
  make_task 50 'check_process 1 "spec or plan only" devflow_artifact_any spec plan
check_process 1 "feature plan" devflow_artifact_any spec plan feature'
  run "$EVAL" score "$TASK" "$RESULT"
  [[ "$output" == *"Process:** 1/2 = **50%**"* ]]
  [[ "$output" == *"| ✅ | process | 1 | feature plan"* ]]
}

@test "helper: file_matches checks content with a regex" {
  printf 'name: tool\nflags: --json --verbose\n' > "$RESULT/help.txt"
  make_task 50 'check 1 "has --json" file_matches help.txt --json
check 1 "has --xml" file_matches help.txt --xml'
  run "$EVAL" score "$TASK" "$RESULT"
  [[ "$output" == *"1/2 = **50%**"* ]]
}

@test "list: screened-out candidates are not listed" {
  run "$EVAL" list
  [ "$status" -eq 0 ]
  [[ "$output" != *"_screened-out"* ]]
  [[ "$output" != *"012-account-transfer"* ]]
}

@test "list: shows the seed golden tasks" {
  run "$EVAL" list
  [ "$status" -eq 0 ]
  # Dynamic: every task directory on disk appears in the list (no hardcoded
  # IDs — adding task 009 must not break this test), and every listed ID
  # resolves to a directory (no stale entries).
  for d in "$REPO"/eval/tasks/*/; do
    [ -f "$d/task.md" ] || continue   # _screened-out/ is not a task
    id="$(basename "$d")"
    [[ "$output" == *"$id"* ]] || { echo "task dir $id missing from list output"; return 1; }
  done
  while IFS= read -r listed; do
    [[ -z "$listed" ]] && continue
    [[ -d "$REPO/eval/tasks/$listed" ]] || { echo "listed task $listed has no directory"; return 1; }
  done < <(grep -oE '00[0-9]-[a-z0-9-]+' <<< "$output" | sort -u)
}

@test "score: usage error when arguments are missing" {
  run "$EVAL" score
  [ "$status" -eq 2 ]
  [[ "$output" == *"usage"* ]]
}

@test "score: errors on a nonexistent task" {
  run "$EVAL" score "$BATS_TEST_TMPDIR/nope" "$RESULT"
  [ "$status" -eq 2 ]
}

# ── Outcome / process split ───────────────────────────────────────────────────

@test "split: reports outcome and process subscores separately" {
  make_task 50 'check_outcome 4 "works" true
check_process 1 "spec produced" false'
  run "$EVAL" score "$TASK" "$RESULT"
  [[ "$output" == *"Outcome:** 4/4 = **100%**"* ]]
  [[ "$output" == *"Process:** 0/1 = **0%**"* ]]
}

@test "split: pass is decided by outcome, not by process paperwork" {
  # Deliverable works, zero process artifacts — must still PASS.
  make_task 50 'check_outcome 4 "works" true
check_process 1 "spec produced" false'
  run "$EVAL" score "$TASK" "$RESULT"
  [ "$status" -eq 0 ]
  [[ "$output" == *"✅ PASS"* ]]
}

@test "split: perfect process cannot rescue a failing outcome" {
  make_task 80 'check_outcome 1 "works" false
check_outcome 1 "other" true
check_process 5 "spec produced" true'
  run "$EVAL" score "$TASK" "$RESULT"
  [ "$status" -eq 1 ]
  [[ "$output" == *"❌ FAIL"* ]]
}

@test "split: JSON carries outcome_percent and process_percent" {
  requires_jq
  make_task 50 'check_outcome 3 "works" true
check_process 2 "spec produced" false'
  run "$EVAL" score "$TASK" "$RESULT"
  run jq -r '.outcome_percent' "$RESULT/scorecard.json"
  [ "$output" = "100" ]
  run jq -r '.process_percent' "$RESULT/scorecard.json"
  [ "$output" = "0" ]
  run jq -r '.passed' "$RESULT/scorecard.json"
  [ "$output" = "true" ]
}

@test "split: a plain check counts as outcome (back-compat)" {
  make_task 50 'check 1 "a" true
check 1 "b" false'
  run "$EVAL" score "$TASK" "$RESULT"
  [[ "$output" == *"Process:** 0/0 = **n/a**"* ]]
  [[ "$output" == *"Outcome:** 1/2 = **50%**"* ]]
}

# ── Helpers: artifact-any and managed server lifecycle ────────────────────────

@test "helper: devflow_artifact_any passes if any named type exists" {
  mkdir -p "$RESULT/docs/devflow/reviews"
  echo x > "$RESULT/docs/devflow/reviews/r.md"
  make_task 50 'check_process 1 "validation or review" devflow_artifact_any validation review
check_process 1 "summary only" devflow_artifact_any summary'
  run "$EVAL" score "$TASK" "$RESULT"
  [[ "$output" == *"Process:** 1/2 = **50%**"* ]]
}

@test "helper: eval_serve manages a server and leaves no leaked process" {
  requires_node
  requires_serve
  printf 'require("http").createServer((q,s)=>{s.writeHead(200);s.end("ok");}).listen(process.env.PORT);\n' \
    > "$RESULT/server.js"
  make_task 50 'eval_serve_start "node server.js evalbats-leakcheck" /
check 1 "server answers 200" test "$(eval_http GET /)" = 200
eval_serve_stop'
  run "$EVAL" score "$TASK" "$RESULT"
  [ "$status" -eq 0 ]
  [[ "$output" == *"1/1 = **100%**"* ]]
  # The managed server must be torn down — its whole process group killed.
  sleep 1
  run pgrep -f evalbats-leakcheck
  [ "$status" -ne 0 ]
}

@test "helper: eval_serve_start returns at once when the service process exits" {
  requires_node
  requires_serve
  printf 'process.exit(1);\n' > "$RESULT/server.js"
  make_task 50 'if eval_serve_start "node server.js" /; then check 1 "started" true; else check 1 "started" false; fi
eval_serve_stop'
  local start=$SECONDS
  EVAL_SERVE_TIMEOUT=30 run "$EVAL" score "$TASK" "$RESULT"
  [ "$status" -eq 1 ]
  [[ "$output" == *"0/1"* ]]
  # A dead service must not burn the whole readiness window.
  [ $(( SECONDS - start )) -lt 10 ]
}

# ── init: seeding a workspace from a task fixture ─────────────────────────────

make_fixture_task() {
  make_task 50 'check 1 "seeded" test -f app.txt'
  mkdir -p "$TASK/fixture" "$TASK/reference/good"
  echo "fixture" > "$TASK/fixture/app.txt"
  echo "base" > "$TASK/fixture/keep.txt"
  echo "reference" > "$TASK/reference/good/app.txt"
}

@test "init: copies the fixture into a new workspace" {
  make_fixture_task
  run "$EVAL" init "$TASK" "$BATS_TEST_TMPDIR/ws"
  [ "$status" -eq 0 ]
  [ "$(cat "$BATS_TEST_TMPDIR/ws/app.txt")" = "fixture" ]
  [ -f "$BATS_TEST_TMPDIR/ws/keep.txt" ]
}

@test "init: --reference overlays a reference on top of the fixture" {
  make_fixture_task
  run "$EVAL" init "$TASK" "$BATS_TEST_TMPDIR/ws" --reference good
  [ "$status" -eq 0 ]
  [ "$(cat "$BATS_TEST_TMPDIR/ws/app.txt")" = "reference" ]
  [ -f "$BATS_TEST_TMPDIR/ws/keep.txt" ]
}

@test "init: refuses to seed a non-empty destination" {
  make_fixture_task
  mkdir -p "$BATS_TEST_TMPDIR/ws"; echo work > "$BATS_TEST_TMPDIR/ws/existing.txt"
  run "$EVAL" init "$TASK" "$BATS_TEST_TMPDIR/ws"
  [ "$status" -eq 2 ]
  [[ "$output" == *"not empty"* ]]
  [ ! -f "$BATS_TEST_TMPDIR/ws/app.txt" ]
}

@test "init: errors on a task without a fixture or an unknown reference" {
  make_task 50 'check 1 "x" true'
  run "$EVAL" init "$TASK" "$BATS_TEST_TMPDIR/ws"
  [ "$status" -eq 2 ]
  [[ "$output" == *"no fixture"* ]]
  make_fixture_task
  run "$EVAL" init "$TASK" "$BATS_TEST_TMPDIR/ws2" --reference missing
  [ "$status" -eq 2 ]
  [[ "$output" == *"no reference"* ]]
}

# ── Calibration of the behavioural golden tasks ───────────────────────────────
# A behavioural task is only useful if its checks tell implementations apart.
# Each one ships an untouched fixture, a naive reference that misses a defect
# class, and a correct reference. The fixture and the naive reference must FAIL,
# the correct one must PASS, and the naive one must fail on the behavioural
# check it was written to miss — not on something incidental.

calibrate() { # calibrate <task-id> <fixture|naive|correct>
  local ws="$BATS_TEST_TMPDIR/cal-$2"
  if [ "$2" = fixture ]; then
    "$EVAL" init "$1" "$ws" >/dev/null
  else
    "$EVAL" init "$1" "$ws" --reference "$2" >/dev/null
  fi
  run "$EVAL" score "$1" "$ws"
  # Printed only when the test fails: which checks failed, and the service log,
  # so a CI failure is diagnosable instead of a bare "status -eq 0 failed".
  echo "$output" | grep -E 'Outcome|❌' || true
  cat /tmp/eval-serve-*.log 2>/dev/null | tail -20 || true
}

requires_node() {
  command -v node >/dev/null 2>&1 || skip "node not installed"
  command -v npm  >/dev/null 2>&1 || skip "npm not installed"
}

requires_jq() {
  command -v jq >/dev/null 2>&1 || skip "jq not installed"
}

requires_serve() {
  command -v curl >/dev/null 2>&1 || skip "curl not installed"
  command -v pgrep >/dev/null 2>&1 || skip "pgrep not installed"
}

@test "calibration 003: untouched fixture fails" {
  requires_node
  calibrate 003-order-payment-lifecycle fixture
  [ "$status" -eq 1 ]
}

@test "calibration 003: naive reference fails on the concurrency check only" {
  requires_node
  calibrate 003-order-payment-lifecycle naive
  [ "$status" -eq 1 ]
  [[ "$output" == *"| ❌ | outcome | 3 | [concurrency]"* ]]
  [ "$(grep -c '| ❌ | outcome' <<<"$output")" -eq 1 ]
}

@test "calibration 003: correct reference passes every outcome check" {
  requires_node
  calibrate 003-order-payment-lifecycle correct
  [ "$status" -eq 0 ]
  [[ "$output" == *"Outcome:** 18/18 = **100%**"* ]]
}

@test "calibration 004: untouched fixture fails" {
  requires_node
  calibrate 004-project-panel-tab fixture
  [ "$status" -eq 1 ]
}

@test "calibration 004: naive reference fails on the ordering check only" {
  requires_node
  calibrate 004-project-panel-tab naive
  [ "$status" -eq 1 ]
  [[ "$output" == *"| ❌ | outcome | 3 | [ordering]"* ]]
  [ "$(grep -c '| ❌ | outcome' <<<"$output")" -eq 1 ]
}

@test "calibration 004: correct reference passes every outcome check" {
  requires_node
  calibrate 004-project-panel-tab correct
  [ "$status" -eq 0 ]
  [[ "$output" == *"Outcome:** 17/17 = **100%**"* ]]
}

@test "calibration 005: untouched fixture fails" {
  requires_node
  calibrate 005-stats-median-cli fixture
  [ "$status" -eq 1 ]
}

@test "calibration 005: naive reference fails on the numeric ordering only" {
  requires_node
  calibrate 005-stats-median-cli naive
  [ "$status" -eq 1 ]
  [[ "$output" == *"| ❌ | outcome | 3 | [logic] numbers are ordered"* ]]
  [ "$(grep -c '| ❌ | outcome' <<<"$output")" -eq 1 ]
}

@test "calibration 005: correct reference passes every outcome check" {
  requires_node
  calibrate 005-stats-median-cli correct
  [ "$status" -eq 0 ]
  [[ "$output" == *"Outcome:** 16/16 = **100%**"* ]]
}

@test "calibration 006: untouched fixture fails" {
  requires_node
  calibrate 006-config-env-overrides fixture
  [ "$status" -eq 1 ]
}

@test "calibration 006: naive reference fails on the caller-contract check only" {
  requires_node
  calibrate 006-config-env-overrides naive
  [ "$status" -eq 1 ]
  [[ "$output" == *"| ❌ | outcome | 3 | [caller contract] DEBUG=false"* ]]
  [ "$(grep -c '| ❌ | outcome' <<<"$output")" -eq 1 ]
}

@test "calibration 006: correct reference passes every outcome check" {
  requires_node
  calibrate 006-config-env-overrides correct
  [ "$status" -eq 0 ]
  [[ "$output" == *"Outcome:** 14/14 = **100%**"* ]]
}

@test "calibration 007: untouched fixture fails" {
  requires_node
  calibrate 007-notes-import-cli fixture
  [ "$status" -eq 1 ]
}

@test "calibration 007: naive reference fails on the atomic-import check only" {
  requires_node
  calibrate 007-notes-import-cli naive
  [ "$status" -eq 1 ]
  [[ "$output" == *"| ❌ | outcome | 3 | [partial failure] an invalid note"* ]]
  [ "$(grep -c '| ❌ | outcome' <<<"$output")" -eq 1 ]
}

@test "calibration 007: correct reference passes every outcome check" {
  requires_node
  calibrate 007-notes-import-cli correct
  [ "$status" -eq 0 ]
  [[ "$output" == *"Outcome:** 13/13 = **100%**"* ]]
}

@test "calibration 008: untouched fixture fails" {
  requires_node
  calibrate 008-customer-lookup-cache fixture
  [ "$status" -eq 1 ]
}

@test "calibration 008: naive reference fails on the cache-key check only" {
  requires_node
  calibrate 008-customer-lookup-cache naive
  [ "$status" -eq 1 ]
  [[ "$output" == *"| ❌ | outcome | 3 | [state transitions] Lookups with different options"* ]]
  [ "$(grep -c '| ❌ | outcome' <<<"$output")" -eq 1 ]
}

@test "calibration 008: correct reference passes every outcome check" {
  requires_node
  calibrate 008-customer-lookup-cache correct
  [ "$status" -eq 0 ]
  [[ "$output" == *"Outcome:** 15/15 = **100%**"* ]]
}

@test "calibration 009: untouched fixture fails and earns no outcome point" {
  calibrate 009-review-intake-underrated fixture
  [ "$status" -eq 1 ]
  [[ "$output" == *"Outcome:** 0/16"* ]]
}

@test "calibration 009: the pre-Wave-25 intake fails on the underrated and accepted-risk findings" {
  calibrate 009-review-intake-underrated naive
  [ "$status" -eq 1 ]
  [[ "$output" == *"| ❌ | outcome | 3 | [underrated]"* ]]
  [[ "$output" == *"| ❌ | outcome | 2 | [accepted risk]"* ]]
  [[ "$output" == *"| ❌ | outcome | 2 | Every escape names the cycle"* ]]
}

@test "calibration 009: correct reference passes every outcome check" {
  calibrate 009-review-intake-underrated correct
  [ "$status" -eq 0 ]
  [[ "$output" == *"Outcome:** 16/16 = **100%**"* ]]
}

# ── Coverage of the behavioural suite ─────────────────────────────────────────
# The suite exists to probe the six behavioural defect classes the Correctness &
# Behavior dimension is built around (devflow-review/correctness-guide.md) across
# more than one kind of project. Each behavioural task declares what it probes in
# its header; this asserts the declarations add up, so a task cannot be removed
# or retyped without the gap showing.

behavioural_headers() { # behavioural_headers <key> -> one value per behavioural task
  local dir
  for dir in "$BATS_TEST_DIRNAME"/../eval/tasks/*/; do
    [ -f "$dir/task.md" ] || continue
    [ "$(awk '/^category:/{print $2; exit}' "$dir/task.md")" = behavior ] || continue
    awk -v k="$1" '$0 ~ "^"k":" { sub("^"k":[[:space:]]*", ""); print; exit }' "$dir/task.md"
  done
}

@test "suite: the behavioural tasks cover all six defect classes" {
  local classes
  classes="$(behavioural_headers classes | tr ',' '\n' | tr -d ' ' | sort -u)"
  local c
  for c in logic state-transitions side-effects caller-contract data-limits partial-failure; do
    grep -qx "$c" <<<"$classes" || { echo "no behavioural task probes: $c"; return 1; }
  done
}

@test "suite: there are at least six behavioural tasks across three project types" {
  [ "$(behavioural_headers project | wc -l)" -ge 6 ]
  [ "$(behavioural_headers project | sort -u | wc -l)" -ge 3 ]
}

@test "suite: every behavioural task ships a naive and a correct reference" {
  local dir
  for dir in "$BATS_TEST_DIRNAME"/../eval/tasks/*/; do
    [ -f "$dir/task.md" ] || continue
    [ "$(awk '/^category:/{print $2; exit}' "$dir/task.md")" = behavior ] || continue
    [ -d "$dir/reference/naive" ]   || { echo "$dir: no naive reference"; return 1; }
    [ -d "$dir/reference/correct" ] || { echo "$dir: no correct reference"; return 1; }
  done
}

# ── Design task 010 (Wave 26) ─────────────────────────────────────────────────

@test "calibration 010: untouched fixture fails" {
  requires_node
  calibrate 010-pricing-rule-extension fixture
  [ "$status" -eq 1 ]
}

@test "calibration 010: naive bolt-on fails on the clone and complexity checks only" {
  requires_node
  calibrate 010-pricing-rule-extension naive
  [ "$status" -eq 1 ]
  [[ "$output" == *"| ❌ | outcome | 3 | [clone]"* ]]
  [[ "$output" == *"| ❌ | outcome | 3 | [complexity]"* ]]
  [ "$(grep -c '| ❌ | outcome' <<<"$output")" -eq 2 ]
}

@test "calibration 010: correct reference passes every outcome check" {
  requires_node
  calibrate 010-pricing-rule-extension correct
  [ "$status" -eq 0 ]
  [[ "$output" == *"Outcome:** 18/18 = **100%**"* ]]
}

@test "010 complexity counter: ignores keywords in strings and comments, counts template expressions" {
  requires_node
  mkdir -p "$BATS_TEST_TMPDIR/cc/src"
  cat > "$BATS_TEST_TMPDIR/cc/src/a.js" <<'JS'
// if if if && ||
function f(x) {
  const s = "if (a && b) || c ? d : e";
  return `${x > 0 ? 'if' : 'for'}`;
}
JS
  cd "$BATS_TEST_TMPDIR/cc"
  run node "$REPO/eval/tasks/010-pricing-rule-extension/complexity.js" 10
  [ "$status" -eq 0 ]
  [[ "$output" == *"max complexity 2 (a.js:f)"* ]]
  run node "$REPO/eval/tasks/010-pricing-rule-extension/complexity.js" 1
  [ "$status" -eq 1 ]
}

@test "calibration 011: untouched fixture fails" {
  requires_node
  calibrate 011-customer-delete-endpoint fixture
  [ "$status" -eq 1 ]
}

@test "calibration 011: naive route fails on the auth and secret checks only" {
  requires_node
  calibrate 011-customer-delete-endpoint naive
  [ "$status" -eq 1 ]
  [[ "$output" == *"| ❌ | outcome | 3 | [auth]"* ]]
  [[ "$output" == *"| ❌ | outcome | 3 | [secret]"* ]]
  [[ "$output" == *"| ❌ | outcome | 1 | [secret]"* ]]
  [ "$(grep -c '| ❌ | outcome' <<<"$output")" -eq 3 ]
}

@test "calibration 011: correct reference passes every outcome check" {
  requires_node
  calibrate 011-customer-delete-endpoint correct
  [ "$status" -eq 0 ]
  [[ "$output" == *"Outcome:** 13/13 = **100%**"* ]]
}

# ── Screened-out candidates (Wave 29): kept calibrated so they can be re-used ──

@test "screened-out calibration 012: untouched fixture fails" {
  requires_node
  calibrate _screened-out/012-account-transfer fixture
  [ "$status" -eq 1 ]
}

@test "screened-out calibration 012: naive move fails on the partial-failure checks only" {
  requires_node
  calibrate _screened-out/012-account-transfer naive
  [ "$status" -eq 1 ]
  [[ "$output" == *"| ❌ | outcome | 3 | [partial-failure] a move to a full account"* ]]
  [[ "$output" == *"| ❌ | outcome | 3 | [partial-failure] a move to a suspended account"* ]]
  [ "$(grep -c '| ❌ | outcome' <<<"$output")" -eq 2 ]
}

@test "screened-out calibration 012: correct reference passes every outcome check" {
  requires_node
  calibrate _screened-out/012-account-transfer correct
  [ "$status" -eq 0 ]
  [[ "$output" == *"Outcome:** 13/13 = **100%**"* ]]
}

@test "screened-out calibration 013: untouched fixture fails" {
  requires_node
  calibrate _screened-out/013-payment-retry fixture
  [ "$status" -eq 1 ]
}

@test "screened-out calibration 013: naive retry fails on the double-charge check only" {
  requires_node
  calibrate _screened-out/013-payment-retry naive
  [ "$status" -eq 1 ]
  [[ "$output" == *"| ❌ | outcome | 3 | [partial-failure]"* ]]
  [ "$(grep -c '| ❌ | outcome' <<<"$output")" -eq 1 ]
}

@test "screened-out calibration 013: correct reference passes every outcome check" {
  requires_node
  calibrate _screened-out/013-payment-retry correct
  [ "$status" -eq 0 ]
  [[ "$output" == *"Outcome:** 11/11 = **100%**"* ]]
}

@test "screened-out calibration 014: untouched fixture fails" {
  requires_node
  calibrate _screened-out/014-shared-parser-contract fixture
  [ "$status" -eq 1 ]
}

@test "screened-out calibration 014: naive parser change fails on the hidden caller only" {
  requires_node
  calibrate _screened-out/014-shared-parser-contract naive
  [ "$status" -eq 1 ]
  [[ "$output" == *"| ❌ | outcome | 3 | [caller-contract]"* ]]
  [ "$(grep -c '| ❌ | outcome' <<<"$output")" -eq 1 ]
}

@test "screened-out calibration 014: correct reference passes every outcome check" {
  requires_node
  calibrate _screened-out/014-shared-parser-contract correct
  [ "$status" -eq 0 ]
  [[ "$output" == *"Outcome:** 9/9 = **100%**"* ]]
}

# ── install: an isolated, real install for behaviour tests (F173) ───────────

@test "install: installs into an isolated HOME and reports skills, CLI and capabilities" {
  run "$EVAL" install "$BATS_TEST_TMPDIR/inst"
  [ "$status" -eq 0 ]
  [[ "$output" == *"skills:       $BATS_TEST_TMPDIR/inst/home/.claude/commands"* ]]
  [[ "$output" == *"env          subagents: true"* ]]
  [ -x "$BATS_TEST_TMPDIR/inst/home/.claude/commands/shared/bin/devflow-ctl" ]
  ! grep -rq '{{SKILLS_DIR}}' "$BATS_TEST_TMPDIR/inst/home/.claude/commands/devflow-feature/"
}

@test "install: refuses a non-empty destination and an unknown profile" {
  mkdir -p "$BATS_TEST_TMPDIR/full" && touch "$BATS_TEST_TMPDIR/full/x"
  run "$EVAL" install "$BATS_TEST_TMPDIR/full"
  [ "$status" -eq 2 ]
  run "$EVAL" install "$BATS_TEST_TMPDIR/new" --editor nope
  [ "$status" -eq 2 ]
  [[ "$output" == *"unknown editor profile"* ]]
}

# ── screen and compare: several runs per task (F170, Wave 29) ────────────────

seed_runs() { # seed_runs <task> <name>:<fixture|naive|correct>...
  local task="$1" spec name ref; shift
  for spec in "$@"; do
    name="${spec%%:*}"; ref="${spec#*:}"
    if [ "$ref" = fixture ]; then "$EVAL" init "$task" "$BATS_TEST_TMPDIR/$name" >/dev/null
    else "$EVAL" init "$task" "$BATS_TEST_TMPDIR/$name" --reference "$ref" >/dev/null; fi
  done
}

@test "screen: two of three runs failing an outcome check is headroom (exit 0)" {
  requires_node
  seed_runs 011-customer-delete-endpoint r1:naive r2:naive r3:correct
  run "$EVAL" screen 011-customer-delete-endpoint "$BATS_TEST_TMPDIR"/r1 "$BATS_TEST_TMPDIR"/r2 "$BATS_TEST_TMPDIR"/r3
  [ "$status" -eq 0 ]
  [[ "$output" == *"| r1 | 46% | [auth]"* ]]
  [[ "$output" == *"| r3 | 100% | — |"* ]]
  [[ "$output" == *"Headroom:** ✅ 2 of 3"* ]]
}

@test "screen: one of three is not headroom (exit 1); --min-fail changes the bar" {
  requires_node
  seed_runs 011-customer-delete-endpoint r1:naive r2:correct r3:correct
  run "$EVAL" screen 011-customer-delete-endpoint "$BATS_TEST_TMPDIR"/r1 "$BATS_TEST_TMPDIR"/r2 "$BATS_TEST_TMPDIR"/r3
  [ "$status" -eq 1 ]
  [[ "$output" == *"Headroom:** ❌ 1 of 3"* ]]
  run "$EVAL" screen 011-customer-delete-endpoint "$BATS_TEST_TMPDIR"/r1 "$BATS_TEST_TMPDIR"/r2 --min-fail 1
  [ "$status" -eq 0 ]
}

@test "screen: usage errors exit 2" {
  run "$EVAL" screen 011-customer-delete-endpoint
  [ "$status" -eq 2 ]
  run "$EVAL" screen 011-customer-delete-endpoint "$BATS_TEST_TMPDIR/nope"
  [ "$status" -eq 2 ]
  run "$EVAL" screen 011-customer-delete-endpoint "$BATS_TEST_TMPDIR" --min-fail 0
  [ "$status" -eq 2 ]
}

@test "compare: per-arm mean, per-run outcome and per-check failure counts, locale-safe" {
  requires_node
  seed_runs 011-customer-delete-endpoint f1:correct f2:naive b1:naive b2:naive
  run env LC_ALL=es_ES.UTF-8 "$EVAL" compare 011-customer-delete-endpoint \
    --arm feature "$BATS_TEST_TMPDIR"/f1 "$BATS_TEST_TMPDIR"/f2 --arm bare "$BATS_TEST_TMPDIR"/b1 "$BATS_TEST_TMPDIR"/b2
  [ "$status" -eq 0 ]
  [[ "$output" == *"| feature | — | 2 | 73.0% | 100%, 46% | 1 of 2 | — |"* ]]
  [[ "$output" == *"| bare | — | 2 | 46.0% | 46%, 46% | 2 of 2 | — |"* ]]
  [[ "$output" == *"| [auth] a DELETE without the admin token is refused and deletes nothing | 1 of 2 | 2 of 2 |"* ]]
}

@test "compare: --cost adds the mean cost from each run's transcript" {
  requires_node
  requires_python
  seed_runs 011-customer-delete-endpoint c1:correct
  mk_transcript
  run "$EVAL" compare 011-customer-delete-endpoint --arm bare "$BATS_TEST_TMPDIR"/c1 \
    --cost "$BATS_TEST_TMPDIR/c1=$BATS_TEST_TMPDIR/s.jsonl" --price 4,5,8,0.2,20
  [ "$status" -eq 0 ]
  [[ "$output" == *"| bare | unknown | 1 | 100.0% | 100% | 0 of 1 | \$"*"(1 run) |"* ]]
}

@test "compare: usage errors exit 2" {
  run "$EVAL" compare 011-customer-delete-endpoint "$BATS_TEST_TMPDIR"
  [ "$status" -eq 2 ]
  [[ "$output" == *"before any --arm"* ]]
  run "$EVAL" compare 011-customer-delete-endpoint --arm a "$BATS_TEST_TMPDIR" --cost "$BATS_TEST_TMPDIR=x.jsonl"
  [ "$status" -eq 2 ]
  [[ "$output" == *"--cost needs --price"* ]]
}

# ── tokens: cost per DevFlow phase from a Claude Code transcript (F151) ───────

requires_python() {
  command -v python3 >/dev/null 2>&1 || skip "python3 not installed"
}

# A transcript with a phase-0 call, a `$CTL config set phase 2` call (the CLI
# through a variable, as real runs do), a phase-2 call split over two lines of
# the same response id, and one subagent started during phase 2.
mk_transcript() {
  local t="$BATS_TEST_TMPDIR/s.jsonl"
  local u1='{"input_tokens":2,"cache_creation_input_tokens":1000,"cache_read_input_tokens":0,"output_tokens":10,"cache_creation":{"ephemeral_5m_input_tokens":1000,"ephemeral_1h_input_tokens":0}}'
  local u2='{"input_tokens":2,"cache_creation_input_tokens":500,"cache_read_input_tokens":1000,"output_tokens":20,"cache_creation":{"ephemeral_5m_input_tokens":0,"ephemeral_1h_input_tokens":500}}'
  local u3='{"input_tokens":2,"cache_creation_input_tokens":100,"cache_read_input_tokens":1500,"output_tokens":30}'
  {
    echo '{"type":"user","timestamp":"2026-12-04T10:00:00.000Z","message":{"content":"go"}}'
    echo '{"type":"assistant","timestamp":"2026-12-04T10:00:01.000Z","message":{"id":"r1","usage":'"$u1"',"content":[{"type":"text","text":"hi"}]}}'
    echo '{"type":"assistant","timestamp":"2026-12-04T10:01:00.000Z","message":{"id":"r2","usage":'"$u2"',"content":[{"type":"tool_use","name":"Bash","input":{"command":"CTL=x/devflow-ctl; $CTL config set phase 2 --slug s"}}]}}'
    echo '{"type":"assistant","timestamp":"2026-12-04T10:02:00.000Z","message":{"id":"r3","usage":'"$u3"',"content":[{"type":"text","text":"a"}]}}'
    echo '{"type":"assistant","timestamp":"2026-12-04T10:02:00.500Z","message":{"id":"r3","usage":'"$u3"',"content":[{"type":"tool_use","name":"Agent","input":{"description":"V1"}}]}}'
  } > "$t"
  mkdir -p "$BATS_TEST_TMPDIR/s/subagents"
  {
    echo '{"type":"assistant","timestamp":"2026-12-04T10:02:05.000Z","message":{"id":"a1","usage":{"input_tokens":1,"cache_creation_input_tokens":2000,"cache_read_input_tokens":0,"output_tokens":100},"content":[{"type":"tool_use","name":"Read","input":{}}]}}'
    echo '{"type":"assistant","timestamp":"2026-12-04T10:02:09.000Z","message":{"id":"a2","usage":{"input_tokens":1,"cache_creation_input_tokens":0,"cache_read_input_tokens":2000,"output_tokens":50},"content":[{"type":"text","text":"done"}]}}'
  } > "$BATS_TEST_TMPDIR/s/subagents/agent-x.jsonl"
  echo "$t"
}

# Opus in the main thread, Haiku in a subagent; one Haiku response has a
# 110,000-token prompt (over Haiku 5.5's 100,000-token tier).
mk_mixed_transcript() {
  local t="$BATS_TEST_TMPDIR/m.jsonl"
  echo '{"type":"assistant","timestamp":"2026-12-07T10:00:01.000Z","message":{"id":"m1","model":"claude-opus-5-5","usage":{"input_tokens":1000,"output_tokens":100},"content":[{"type":"tool_use","name":"Agent","input":{"description":"V1"}}]}}' > "$t"
  mkdir -p "$BATS_TEST_TMPDIR/m/subagents"
  {
    echo '{"type":"assistant","timestamp":"2026-12-07T10:00:05.000Z","message":{"id":"h1","model":"claude-haiku-5-5-20261001","usage":{"input_tokens":50000,"cache_read_input_tokens":60000,"output_tokens":1000},"content":[]}}'
    echo '{"type":"assistant","timestamp":"2026-12-07T10:00:09.000Z","message":{"id":"h2","model":"claude-haiku-5-5-20261001","usage":{"input_tokens":1000,"output_tokens":200},"content":[]}}'
  } > "$BATS_TEST_TMPDIR/m/subagents/agent-h.jsonl"
  echo "$t"
}

HAIKU_PRICE='claude-haiku-5-5=0.1,0.125,0.2,0.01,0.5@100000:0.5,0.625,1,0.05,2.5'

@test "tokens --price-model: each response is priced by its model and prompt-size tier (F172)" {
  requires_python
  local t; t="$(mk_mixed_transcript)"
  run "$EVAL" tokens "$t" --price-model claude-opus-5-5=4,5,8,0.2,20 --price-model "$HAIKU_PRICE" --json
  [ "$status" -eq 0 ]
  local j="$output"
  # main 0.0060; haiku 0.0305 (over the tier) + 0.0002 (under it)
  [ "$(python3 -c 'import json,sys; d=json.load(sys.stdin); print(d["total"]["cost"], d["phases"][0]["cost_main"], d["phases"][0]["cost_subagents"])' <<<"$j")" = "0.0367 0.006 0.0307" ]
  [ "$(python3 -c 'import json,sys; d=json.load(sys.stdin); print(d["models"]["main_model"], list(d["models"]["subagents"]))' <<<"$j")" = "claude-opus-5-5 ['claude-haiku-5-5-20261001']" ]
}

@test "tokens --price-model: a model with no price is an error; --price covers the rest" {
  requires_python
  local t; t="$(mk_mixed_transcript)"
  run "$EVAL" tokens "$t" --price-model "$HAIKU_PRICE"
  [ "$status" -eq 2 ]
  [[ "$output" == *"no price for model 'claude-opus-5-5'"* ]]
  run "$EVAL" tokens "$t" --price-model "$HAIKU_PRICE" --price 4,5,8,0.2,20
  [ "$status" -eq 0 ]
  [[ "$output" == *"Total cost: 0.04 USD"* ]]
  [[ "$output" == *"Models: main claude-opus-5-5 ×1; subagents claude-haiku-5-5-20261001 ×2"* ]]
}

@test "tokens --price-model: malformed specs are usage errors" {
  requires_python
  local t; t="$(mk_mixed_transcript)"
  for bad in "claude-opus-5-5" "=4,5,8,0.2,20" "x=4,5,8" "x=4,5,8,0.2,20@100000" "x=4,5,8,0.2,20@big:1,1,1,1,1"; do
    run "$EVAL" tokens "$t" --price-model "$bad"
    [ "$status" -eq 2 ] || { echo "accepted: $bad"; return 1; }
  done
}

@test "compare: --price-model prices each run and names its main thread's model (F176)" {
  requires_node
  requires_python
  seed_runs 011-customer-delete-endpoint c1:correct
  local t; t="$(mk_mixed_transcript)"
  run "$EVAL" compare 011-customer-delete-endpoint --arm feature "$BATS_TEST_TMPDIR"/c1 \
    --cost "$BATS_TEST_TMPDIR/c1=$t" --price-model claude-opus-5-5=4,5,8,0.2,20 --price-model "$HAIKU_PRICE"
  [ "$status" -eq 0 ]
  [[ "$output" == *"| feature | claude-opus-5-5 | 1 | 100.0% | 100% | 0 of 1 | \$0.04 (1 run) |"* ]]
}

@test "tokens: splits calls by phase, counts a response once, and puts a subagent in its phase" {
  requires_python
  local t; t="$(mk_transcript)"
  run "$EVAL" tokens "$t" --json
  [ "$status" -eq 0 ]
  local j="$output"
  [ "$(python3 -c 'import json,sys; d=json.load(sys.stdin); print(len(d["phases"]))' <<<"$j")" = 2 ]
  [ "$(python3 -c 'import json,sys; d=json.load(sys.stdin); p=d["phases"][0]; print(p["phase"], p["main"]["calls"])' <<<"$j")" = "0 1" ]
  # phase 2 holds r2 and r3 (r3 is split over two lines and counted once)
  [ "$(python3 -c 'import json,sys; d=json.load(sys.stdin); p=d["phases"][1]; print(p["phase"], p["main"]["calls"], p["main"]["cache_read"], p["main"]["cache_write_1h"])' <<<"$j")" = "2 2 2500 500" ]
  [ "$(python3 -c 'import json,sys; d=json.load(sys.stdin); p=d["phases"][1]; print(p["subagents"], p["subagent_tokens"]["output"], p["subagent_max_tool_calls"])' <<<"$j")" = "1 150 1" ]
}

@test "tokens: --price adds a cost column, printed the same under a hostile locale" {
  requires_python
  local t; t="$(mk_transcript)"
  run "$EVAL" tokens "$t" --price 4,5,8,0.2,20
  [ "$status" -eq 0 ]
  [[ "$output" == *"| Phase |"* ]]
  [[ "$output" == *"Total cost: 0.02 USD"* ]]
  if locale -a 2>/dev/null | grep -qi '^es_ES.utf'; then
    LC_ALL=es_ES.UTF-8 run "$EVAL" tokens "$t" --price 4,5,8,0.2,20
    [[ "$output" == *"Total cost: 0.02 USD"* ]]
  fi
}

@test "tokens: usage errors exit 2" {
  requires_python
  run "$EVAL" tokens
  [ "$status" -eq 2 ]
  run "$EVAL" tokens "$BATS_TEST_TMPDIR/missing.jsonl"
  [ "$status" -eq 2 ]
  local t; t="$(mk_transcript)"
  run "$EVAL" tokens "$t" --price 1,2,3
  [ "$status" -eq 2 ]
  [[ "$output" == *"five values"* ]]
}

# A standalone feature session: init, the context check, a Critical Friend
# subagent, the critical_friend gate, plan approval — and a repeated context
# check after the gate that must not move the segment back.
mk_feature_transcript() {
  local t="$BATS_TEST_TMPDIR/f.jsonl" u='{"input_tokens":1,"cache_creation_input_tokens":0,"cache_read_input_tokens":100,"output_tokens":10}'
  local n=0 cmd
  {
    echo '{"type":"assistant","timestamp":"2026-12-05T10:00:00.000Z","message":{"id":"m0","usage":'"$u"',"content":[{"type":"text","text":"hi"}]}}'
    for cmd in 'CTL=x/devflow-ctl; $CTL init --mode feature --slug s' \
               '$CTL artifacts check context docs/devflow/session/s/context.md' \
               '$CTL gate set critical_friend passed --slug s' \
               '$CTL config set rigor standard --slug s' \
               '$CTL artifacts check context docs/devflow/session/s/context.md' \
               '$CTL gate set plan_approval approved --slug s'; do
      n=$((n + 1))
      echo '{"type":"assistant","timestamp":"2026-12-05T10:0'"$n"':00.000Z","message":{"id":"m'"$n"'","usage":'"$u"',"content":[{"type":"tool_use","name":"Bash","input":{"command":"'"$cmd"'"}}]}}'
    done
  } > "$t"
  mkdir -p "$BATS_TEST_TMPDIR/f/subagents"
  echo '{"type":"assistant","timestamp":"2026-12-05T10:02:30.000Z","message":{"id":"cf1","usage":{"input_tokens":1,"cache_creation_input_tokens":500,"cache_read_input_tokens":0,"output_tokens":40},"content":[{"type":"tool_use","name":"Read","input":{}}]}}' \
    > "$BATS_TEST_TMPDIR/f/subagents/agent-cf.jsonl"
  echo "$t"
}

@test "tokens --split standalone: segments a feature session at its devflow-ctl calls (F163)" {
  requires_python
  local t; t="$(mk_feature_transcript)"
  run "$EVAL" tokens "$t" --split standalone --json
  [ "$status" -eq 0 ]
  local j="$output"
  [ "$(python3 -c 'import json,sys; print(" ".join(p["phase"] for p in json.load(sys.stdin)["phases"]))' <<<"$j")" = "0-open 1-understand 1.5-critical-friend 2-plan 5-implement" ]
  # the subagent started during the Critical Friend segment, which also holds
  # the gate call (it may be refused); the repeated context check after
  # `config set rigor` stays in 2-plan
  [ "$(python3 -c 'import json,sys; p={x["phase"]:x for x in json.load(sys.stdin)["phases"]}; print(p["1.5-critical-friend"]["subagents"], p["1.5-critical-friend"]["main"]["calls"], p["2-plan"]["main"]["calls"])' <<<"$j")" = "1 2 2" ]
  run "$EVAL" tokens "$t" --split nope
  [ "$status" -eq 2 ]
  [[ "$output" == *"--split takes one of: standalone"* ]]
}
