#!/usr/bin/env bats
#
# Behavioral test suite for devflow-ctl — the deterministic enforcement engine.
# Covers the state machine and the input boundary, not just file structure.
#
# Run: npm test   (or: ./node_modules/.bin/bats tests/devflow-ctl.bats)
#
# Each test gets a unique $BATS_TEST_TMPDIR, so sessions are fully isolated
# via DEVFLOW_SESSION_ROOT and never touch the repo's docs/devflow/.

setup() {
  REPO="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
  CTL="$REPO/.agents/skills/shared/bin/devflow-ctl"
  export DEVFLOW_SESSION_ROOT="$BATS_TEST_TMPDIR/session"
  # Framework memory (friction log, escape counts) must never reach the real home.
  export DEVFLOW_HOME="$BATS_TEST_TMPDIR/devflow-home"
  export DEVFLOW_KNOWLEDGE_FILE="$BATS_TEST_TMPDIR/learnings.md"
  export DEVFLOW_MEMORY_VIEW="$BATS_TEST_TMPDIR/framework-memory-view.md"
}

# ── Slug validation (input boundary / path-traversal defense) ─────────────────

@test "slug: rejects path traversal (..)" {
  run "$CTL" init --mode lifecycle --slug "../evil"
  [ "$status" -eq 2 ]
  [[ "$output" == *"path traversal"* ]]
}

@test "slug: rejects path separator (/)" {
  run "$CTL" init --mode lifecycle --slug "a/b"
  [ "$status" -eq 2 ]
  [[ "$output" == *"path traversal"* ]]
}

@test "slug: rejects shell metacharacters" {
  run "$CTL" init --mode lifecycle --slug 'x;rm -rf y'
  [ "$status" -eq 2 ]
  [[ "$output" == *"invalid slug"* ]]
}

@test "slug: rejects leading dot" {
  run "$CTL" init --mode lifecycle --slug ".hidden"
  [ "$status" -eq 2 ]
  [[ "$output" == *"invalid slug"* ]]
}

@test "slug: accepts a clean kebab slug" {
  run "$CTL" init --mode lifecycle --slug valid-feature-123
  [ "$status" -eq 0 ]
}

# ── init ──────────────────────────────────────────────────────────────────────

@test "init: creates phase-state.md with frontmatter and gates" {
  run "$CTL" init --mode lifecycle --slug demo
  [ "$status" -eq 0 ]
  [[ "$output" == *"initialized"* ]]
  [ -f "$DEVFLOW_SESSION_ROOT/demo/phase-state.md" ]
  run head -1 "$DEVFLOW_SESSION_ROOT/demo/phase-state.md"
  [ "$output" = "---" ]
}

@test "init: a lifecycle session starts with the unticked Completed Phases list (F161)" {
  "$CTL" init --mode lifecycle --slug demo >/dev/null
  local f="$DEVFLOW_SESSION_ROOT/demo/phase-state.md"
  grep -q '^## Completed Phases$' "$f"
  [ "$(grep -c '^- \[ \] Phase [1-8]: ' "$f")" -eq 8 ]
  "$CTL" init --mode feature --slug feat >/dev/null
  ! grep -q '^## Completed Phases$' "$DEVFLOW_SESSION_ROOT/feat/phase-state.md"
}

@test "init: refuses to overwrite an existing session" {
  "$CTL" init --mode lifecycle --slug dup >/dev/null
  run "$CTL" init --mode lifecycle --slug dup
  [ "$status" -eq 2 ]
  [[ "$output" == *"already exists"* ]]
}

@test "init: requires --mode" {
  run "$CTL" init --slug nomode
  [ "$status" -eq 2 ]
  [[ "$output" == *"--mode is required"* ]]
}

# ── Gate state machine ────────────────────────────────────────────────────────

@test "gate: validation starts CLOSED" {
  "$CTL" init --mode lifecycle --slug g >/dev/null
  run "$CTL" gate check validation --slug g
  [ "$status" -eq 1 ]
  [[ "$output" == *"CLOSED"* ]]
}

@test "gate: validation opens once passed" {
  "$CTL" init --mode lifecycle --slug g >/dev/null
  validation_report g "**Verdict:** CLEAR"
  "$CTL" gate set validation passed --slug g
  run "$CTL" gate check validation --slug g
  [ "$status" -eq 0 ]
  [[ "$output" == *"open"* ]]
}

@test "gate: accepted-risks is rejected from pending" {
  "$CTL" init --mode lifecycle --slug g >/dev/null
  run "$CTL" gate set validation accepted-risks --slug g
  [ "$status" -eq 2 ]
  [[ "$output" == *"from 'blocked'"* ]]
}

@test "gate: accepted-risks is allowed from blocked" {
  "$CTL" init --mode lifecycle --slug g >/dev/null
  "$CTL" gate set validation blocked --slug g
  run "$CTL" gate set validation accepted-risks --slug g
  [ "$status" -eq 0 ]
}

@test "gate: ✏️ Revise sends a blocked validation gate back to pending (F159)" {
  "$CTL" init --mode lifecycle --slug g >/dev/null
  "$CTL" gate set validation blocked --slug g >/dev/null
  run "$CTL" gate set validation pending --slug g
  [ "$status" -eq 0 ]
  [[ "$output" == *"blocked → pending"* ]]
}

@test "gate: a resolved validation gate cannot return to pending (F159)" {
  "$CTL" init --mode lifecycle --slug g >/dev/null
  "$CTL" gate set validation blocked --slug g >/dev/null
  "$CTL" gate set validation accepted-risks --slug g >/dev/null
  run "$CTL" gate set validation pending --slug g
  [ "$status" -eq 2 ]
  [[ "$output" == *"only return to 'pending' from 'blocked'"* ]]
  "$CTL" init --mode lifecycle --slug g2 >/dev/null
  validation_report g2 '**Verdict:** CLEAR — 0 BLOCK'
  "$CTL" gate set validation passed --slug g2 >/dev/null
  run "$CTL" gate set validation pending --slug g2
  [ "$status" -eq 2 ]
}

@test "gate: confirmation cannot be approved while validation unresolved" {
  "$CTL" init --mode lifecycle --slug g >/dev/null
  run "$CTL" gate set confirmation approved --slug g
  [ "$status" -eq 2 ]
  [[ "$output" == *"Validation Gate"* ]]
}

@test "gate: confirmation approves after validation passes" {
  "$CTL" init --mode lifecycle --slug g >/dev/null
  validation_report g "**Verdict:** WARNINGS — 2 WARN"
  "$CTL" gate set validation passed --slug g
  run "$CTL" gate set confirmation approved --slug g
  [ "$status" -eq 0 ]
}

# ── Validation Gate: 'passed' must be backed by the report (F143) ─────────────

validation_report() { # validation_report <slug> <verdict line...> — a complete report
  local d="$DEVFLOW_SESSION_ROOT/$1"; shift
  mkdir -p "$d"
  {
    echo "# Validation Report"; echo
    printf '%s\n' "$@"; echo
    echo "## Assumptions Challenged"; echo "- No fragile assumptions — justification: CRUD on an existing model"
    echo "## Standards Scan"; echo "- security.md §1 → none"
    echo "## Contradictions"; echo "- None"
    echo "## Security Risks"; echo "- None"
    echo "## Architecture Risks"; echo "- None"
    echo "## Alternatives Proposed"; echo "- No better alternative identified — justification: smallest change"
    echo "## Coverage"; echo "- V1 Security & Safety: ran — security.md, error-handling.md"; echo "- V2 Architecture & Design: ran — design-principles.md, solid.md"
    echo "- V3 Requirements Consistency: ran — no standards"; echo "- V4: none triggered"; echo "- devflow-ctl scan all: ran, clean"; echo "- Mode: parallel"
  } > "$d/validation-report.md"
}

@test "gate: validation 'passed' is refused without a report" {
  "$CTL" init --mode lifecycle --slug g >/dev/null
  run "$CTL" gate set validation passed --slug g
  [ "$status" -eq 1 ]
  [[ "$output" == *"no validation report"* ]]
  run "$CTL" gate check validation --slug g
  [ "$status" -eq 1 ]
}

@test "gate: validation 'passed' is refused when the verdict is BLOCKED" {
  "$CTL" init --mode lifecycle --slug g >/dev/null
  validation_report g "**Verdict:** 🔴 BLOCKED (1 BLOCK) · 4 WARN"
  run "$CTL" gate set validation passed --slug g
  [ "$status" -eq 1 ]
  [[ "$output" == *"verdict is BLOCKED"* ]]
  run "$CTL" gate set validation blocked --slug g
  [ "$status" -eq 0 ]
}

@test "gate: validation 'passed' is refused with no verdict line, or two" {
  "$CTL" init --mode lifecycle --slug g >/dev/null
  validation_report g "Looks fine to me."
  run "$CTL" gate set validation passed --slug g
  [ "$status" -eq 1 ]
  [[ "$output" == *"no single verdict line"* ]]
  validation_report g "**Verdict:** CLEAR" "**Verdict:** BLOCKED"
  run "$CTL" gate set validation passed --slug g
  [ "$status" -eq 1 ]
}

@test "gate: a CLEAR verdict that mentions BLOCK in its own words still passes" {
  "$CTL" init --mode lifecycle --slug g >/dev/null
  validation_report g "## Verdict" "" "✅ **CLEAR** — no 🔴 BLOCK findings. 5 WARN, 2 INFO."
  printf '\n| S1 | No test file | testing.md §4 → BLOCK by default; waived | 🟡 WARN |\n' >> "$DEVFLOW_SESSION_ROOT/g/validation-report.md"
  run "$CTL" gate set validation passed --slug g
  [ "$status" -eq 0 ]
}

@test "gate: a refused 'passed' is logged as friction" {
  "$CTL" init --mode lifecycle --slug g >/dev/null
  validation_report g "**Verdict:** BLOCKED"
  run "$CTL" gate set validation passed --slug g
  [ "$status" -eq 1 ]
  grep -q $'gate-refused\tvalidation:passed:blocked' "$DEVFLOW_HOME/memory/friction.log"
}

@test "gate: the verdict is read under a hostile locale" {
  locale -a 2>/dev/null | grep -qi '^es_ES.utf' || skip "es_ES.UTF-8 not installed"
  "$CTL" init --mode lifecycle --slug g >/dev/null
  validation_report g "**Verdict:** ⚠️ WARNINGS — 3 WARN"
  LC_ALL=es_ES.UTF-8 run "$CTL" gate set validation passed --slug g
  [ "$status" -eq 0 ]
}

@test "artifacts check validation: a complete report passes" {
  validation_report v "**Verdict:** CLEAR"
  run "$CTL" artifacts check validation "$DEVFLOW_SESSION_ROOT/v/validation-report.md"
  [ "$status" -eq 0 ]
}

@test "artifacts check validation: Coverage must name standards, the scan and the three dimensions (F145, F146)" {
  validation_report v "**Verdict:** CLEAR"
  local f="$DEVFLOW_SESSION_ROOT/v/validation-report.md"
  sed -i '/^## Coverage/,$d' "$f"; printf '## Coverage\n\n' >> "$f"
  run "$CTL" artifacts check validation "$f"
  [ "$status" -eq 1 ]
  [[ "$output" == *"Coverage is empty"* ]]
  sed -i '/^## Coverage/,$d' "$f"; printf '## Coverage\n- Quick Card only\n- scan all: skipped, no terminal\n' >> "$f"
  run "$CTL" artifacts check validation "$f"
  [ "$status" -eq 1 ]
  [[ "$output" == *"names no standard"* ]]
  sed -i '/^## Coverage/,$d' "$f"; printf '## Coverage\n- Standards loaded: security.md\n' >> "$f"
  run "$CTL" artifacts check validation "$f"
  [ "$status" -eq 1 ]
  [[ "$output" == *"scan all"* ]]
  sed -i '/^## Coverage/,$d' "$f"; printf '## Coverage\n- V1 Security: security.md\n- V2 Architecture: solid.md\n- scan all: ran, clean\n' >> "$f"
  run "$CTL" artifacts check validation "$f"
  [ "$status" -eq 1 ]
  [[ "$output" == *"Requirements dimension"* ]]
  sed -i '/^## Coverage/,$d' "$f"; printf '## Coverage\n- V1 Security: carried from pass 1\n- V2 Architecture: carried from pass 1\n- V3 Requirements: ran\n- standards: security.md (pass 1)\n- scan all: ran, clean\n' >> "$f"
  run "$CTL" artifacts check validation "$f"
  [ "$status" -eq 0 ]
}

@test "artifacts check validation: a sequential gate must say it had no fresh context" {
  validation_report v "**Verdict:** CLEAR"
  local f="$DEVFLOW_SESSION_ROOT/v/validation-report.md"
  sed -i 's/- Mode: parallel/- Mode: sequential/' "$f"
  run "$CTL" artifacts check validation "$f"
  [ "$status" -eq 1 ]
  [[ "$output" == *"no fresh context"* ]]
  sed -i 's/- Mode: sequential/- Mode: sequential — no fresh context/' "$f"
  run "$CTL" artifacts check validation "$f"
  [ "$status" -eq 0 ]
}

@test "artifacts check validation: a report without a verdict line fails" {
  validation_report v "No verdict here."
  run "$CTL" artifacts check validation "$DEVFLOW_SESSION_ROOT/v/validation-report.md"
  [ "$status" -eq 1 ]
  [[ "$output" == *"no single verdict line"* ]]
}

@test "gate: rejects an invalid value" {
  "$CTL" init --mode lifecycle --slug g >/dev/null
  run "$CTL" gate set validation bogus --slug g
  [ "$status" -eq 2 ]
  [[ "$output" == *"invalid value"* ]]
}

# ── Scope enforcement ─────────────────────────────────────────────────────────

@test "scope: DevFlow artifacts are always in scope" {
  "$CTL" init --mode feature --slug s --scope 'src/**' >/dev/null
  run "$CTL" scope check docs/devflow/specs/x.md --slug s
  [ "$status" -eq 0 ]
}

@test "scope: a file outside the declared globs is rejected" {
  "$CTL" init --mode feature --slug s --scope 'src/**' >/dev/null
  run "$CTL" scope check lib/util.js --slug s
  [ "$status" -eq 1 ]
  [[ "$output" == *"OUTSIDE"* ]]
}

@test "scope: a file inside the declared globs passes" {
  "$CTL" init --mode feature --slug s --scope 'src/**' >/dev/null
  run "$CTL" scope check src/app/main.js --slug s
  [ "$status" -eq 0 ]
}

@test "scope: 'src/*' accepts a file directly inside the segment" {
  "$CTL" init --mode feature --slug s --scope 'src/*' >/dev/null
  run "$CTL" scope check src/a.ts --slug s
  [ "$status" -eq 0 ]
}

@test "scope: 'src/*' rejects a file in a nested subdirectory (no crossing '/')" {
  "$CTL" init --mode feature --slug s --scope 'src/*' >/dev/null
  run "$CTL" scope check src/a/b.ts --slug s
  [ "$status" -eq 1 ]
  [[ "$output" == *"OUTSIDE"* ]]
}

@test "scope: 'src/**' accepts both a direct file and a nested one" {
  "$CTL" init --mode feature --slug s --scope 'src/**' >/dev/null
  run "$CTL" scope check src/a.ts --slug s
  [ "$status" -eq 0 ]
  run "$CTL" scope check src/a/b.ts --slug s
  [ "$status" -eq 0 ]
}

# ── Iteration limits ──────────────────────────────────────────────────────────

@test "iterate: fails once the limit is exceeded" {
  "$CTL" init --mode lifecycle --slug it >/dev/null
  run "$CTL" iterate plan_revision --max 1 --slug it
  [ "$status" -eq 0 ]
  [[ "$output" == *"iteration 1 of 1"* ]]
  run "$CTL" iterate plan_revision --max 1 --slug it
  [ "$status" -eq 1 ]
  [[ "$output" == *"exceeded its limit"* ]]
}

@test "iterate check: reads the counter without consuming an attempt" {
  "$CTL" init --mode lifecycle --slug itc >/dev/null
  run "$CTL" iterate check implement_debug --slug itc
  [ "$status" -eq 0 ]
  [[ "$output" == *"0 of 3 used"* ]]
  "$CTL" iterate implement_debug --slug itc >/dev/null
  "$CTL" iterate implement_debug --slug itc >/dev/null
  "$CTL" iterate implement_debug --slug itc >/dev/null
  run "$CTL" iterate check implement_debug --slug itc
  [ "$status" -eq 1 ]
  [[ "$output" == *"no attempts remaining"* ]]
}

# ── Lock check (F02: "no session" is success, not exit 2) ─────────────────────

@test "lock check: empty repo (no sessions) exits 0, not 2" {
  run "$CTL" lock check
  [ "$status" -eq 0 ]
  [[ "$output" == *"no active session"* ]]
}

@test "lock check: own session with no holder exits 0" {
  "$CTL" init --mode feature --slug mine >/dev/null
  "$CTL" lock release --slug mine >/dev/null
  run "$CTL" lock check --slug mine
  [ "$status" -eq 0 ]
  [[ "$output" == *"no active lock"* ]]
}

@test "lock check: session held by another agent (not stale) exits 1" {
  "$CTL" init --mode feature --slug theirs >/dev/null
  run "$CTL" lock check --slug theirs
  [ "$status" -eq 1 ]
  [[ "$output" == *"locked by Feature Agent"* ]]
}

@test "lock check: stale lock is a WARN, not a failure" {
  "$CTL" init --mode feature --slug stale >/dev/null
  local state="$DEVFLOW_SESSION_ROOT/stale/phase-state.md"
  sed -i 's/^locked_since:.*/locked_since: 2020-01-01T00:00:00Z/' "$state"
  run "$CTL" lock check --slug stale
  [ "$status" -eq 0 ]
  [[ "$output" == *"STALE"* ]]
}

# ── Deferred backlog (F43, F44, F45) ────────────────────────────────────────────

setup_backlog() { export DEVFLOW_BACKLOG_FILE="$BATS_TEST_TMPDIR/deferred.md"; }

@test "backlog add: creates the file with a header and one row" {
  setup_backlog
  run "$CTL" backlog add src/foo.ts "needs a coherence fix" --severity incomplete --slug demo
  [ "$status" -eq 0 ]
  [[ "$output" == *"D1"* ]]
  [ -f "$DEVFLOW_BACKLOG_FILE" ]
  grep -q "🟠 INCOMPLETE" "$DEVFLOW_BACKLOG_FILE"
  grep -q "demo" "$DEVFLOW_BACKLOG_FILE"
}

@test "backlog add: IDs increment across entries" {
  setup_backlog
  "$CTL" backlog add a.ts "r1" --severity info
  "$CTL" backlog add b.ts "r2" --severity block
  run "$CTL" backlog add c.ts "r3" --severity incomplete
  [[ "$output" == *"D3"* ]]
}

@test "backlog add: rejects an invalid severity" {
  setup_backlog
  run "$CTL" backlog add a.ts "r" --severity bogus
  [ "$status" -eq 2 ]
  [[ "$output" == *"must be 'block', 'incomplete', or 'info'"* ]]
}

@test "backlog list --area: filters by a glob against the File column" {
  setup_backlog
  "$CTL" backlog add src/auth/session.ts "r1" --severity incomplete
  "$CTL" backlog add src/db/pool.ts "r2" --severity block
  run "$CTL" backlog list --area 'src/auth/*'
  [ "$status" -eq 0 ]
  [[ "$output" == *"session.ts"* ]]
  [[ "$output" != *"pool.ts"* ]]
}

@test "backlog list: with no backlog file, reports none found instead of erroring" {
  setup_backlog
  run "$CTL" backlog list
  [ "$status" -eq 0 ]
  [[ "$output" == *"No deferred backlog found"* ]]
}

# ── Scope impact / justify / audit — three-zone model (F39) ───────────────────

setup_impact_repo() {
  IMPACTDIR="$BATS_TEST_TMPDIR/repo"
  mkdir -p "$IMPACTDIR/src"
  printf 'export function formatDate(d) { return d.toISOString(); }\n' > "$IMPACTDIR/src/formatDate.ts"
  printf "import { formatDate } from './formatDate';\nexport function render(d) { return formatDate(d); }\n" > "$IMPACTDIR/src/userCard.ts"
  printf 'export const x = 1;\n' > "$IMPACTDIR/src/unrelated.ts"
}

@test "scope impact: finds a dependent by basename in import statements" {
  setup_impact_repo
  "$CTL" init --mode feature --slug im --scope 'src/formatDate.ts'
  run bash -c "cd '$IMPACTDIR' && '$CTL' scope impact src/formatDate.ts --slug im"
  [ "$status" -eq 0 ]
  [[ "$output" == *"src/userCard.ts"$'\t'"dependent"* ]]
  [[ "$output" != *"unrelated.ts"* ]]
}

@test "scope check: distinguishes Core, Impact Zone, and Outside" {
  setup_impact_repo
  "$CTL" init --mode feature --slug im --scope 'src/formatDate.ts'
  bash -c "cd '$IMPACTDIR' && '$CTL' scope impact src/formatDate.ts --record --slug im" >/dev/null

  run "$CTL" scope check src/formatDate.ts --slug im
  [ "$status" -eq 0 ]
  [[ "$output" == *"(Core)"* ]]

  run "$CTL" scope check src/userCard.ts --slug im
  [ "$status" -eq 0 ]
  [[ "$output" == *"Impact Zone"* ]]

  run "$CTL" scope check src/unrelated.ts --slug im
  [ "$status" -eq 1 ]
  [[ "$output" == *"OUTSIDE"* ]]
}

@test "scope impact --record (no file): scans every file already in the declared scope" {
  setup_impact_repo
  "$CTL" init --mode feature --slug im --scope 'src/formatDate.ts'
  run bash -c "cd '$IMPACTDIR' && '$CTL' scope impact --record --slug im"
  [ "$status" -eq 0 ]
  run "$CTL" scope check src/userCard.ts --slug im
  [ "$status" -eq 0 ]
  [[ "$output" == *"Impact Zone"* ]]
}

@test "scope justify: a file outside the Impact Zone is a usage error" {
  setup_impact_repo
  "$CTL" init --mode feature --slug im --scope 'src/formatDate.ts'
  run "$CTL" scope justify src/unrelated.ts "reason" --slug im
  [ "$status" -eq 2 ]
  [[ "$output" == *"not in the recorded Impact Zone"* ]]
}

@test "scope audit: fails on a modified, unjustified Impact Zone file; passes once justified" {
  setup_impact_repo
  "$CTL" init --mode feature --slug im --scope 'src/formatDate.ts'
  bash -c "cd '$IMPACTDIR' && '$CTL' scope impact --record --slug im" >/dev/null

  run "$CTL" scope audit src/userCard.ts --slug im
  [ "$status" -eq 1 ]
  [[ "$output" == *"src/userCard.ts"* ]]

  "$CTL" scope justify src/userCard.ts "updated caller after signature change" --slug im
  run "$CTL" scope audit src/userCard.ts --slug im
  [ "$status" -eq 0 ]
}

# ── Context of Use in a feature's Understanding Summary (F174) ─────────────────

mk_feature_context() { # mk_feature_context <slug> <with-context-of-use: yes|no> [mode]
  "$CTL" init --mode "${3:-feature}" --slug "$1" >/dev/null
  local f="$DEVFLOW_SESSION_ROOT/$1/context.md"
  { echo "## ⚡ Feature Understanding"; echo "### Definition of Done"
    echo "- Order is created → verify: test — POST /orders returns 201"
    [ "$2" = yes ] && { echo "### Context of Use"; echo "- N/A — no user-facing interface"; }
    echo "### Constraints & Risks"; echo "- none"; } > "$f"
  echo "$f"
}

@test "artifacts check context: a feature session needs a Context of Use section (F174)" {
  local f; f="$(mk_feature_context cu1 no)"
  run "$CTL" artifacts check context "$f"
  [ "$status" -eq 1 ]
  [[ "$output" == *"Context of Use"* ]]
  f="$(mk_feature_context cu2 yes)"
  run "$CTL" artifacts check context "$f"
  [ "$status" -eq 0 ]
}

@test "artifacts check context: other modes and loose files are not asked for a Context of Use" {
  local f; f="$(mk_feature_context cu3 no bug-fix)"
  run "$CTL" artifacts check context "$f"
  [ "$status" -eq 0 ]
  printf '## Definition of Done\n- Order is created → verify: test — POST /orders returns 201\n' > "$BATS_TEST_TMPDIR/loose.md"
  run "$CTL" artifacts check context "$BATS_TEST_TMPDIR/loose.md"
  [ "$status" -eq 0 ]
}

# ── scope justify --doc: Impact Zone reason 6 (F167) ──────────────────────────

setup_doc_repo() {
  setup_impact_repo
  printf '# Dates\n\nCall `formatDate(d)` to render a date.\n' > "$IMPACTDIR/README.md"
  printf '# Other\n\nNothing about dates here.\n' > "$IMPACTDIR/OTHER.md"
  mkdir -p "$IMPACTDIR/docs"
  printf 'See src/userCard.ts for the card.\n' > "$IMPACTDIR/docs/card.txt"
}

@test "scope justify --doc: a README documenting a touched symbol joins the Impact Zone and passes audit" {
  setup_doc_repo
  "$CTL" init --mode feature --slug jd --scope 'src/formatDate.ts' >/dev/null
  run bash -c "cd '$IMPACTDIR' && '$CTL' scope justify README.md 'documents \`formatDate\`, whose output changed' --doc --slug jd"
  [ "$status" -eq 0 ]
  [[ "$output" == *"documents \`formatDate\` from 'src/formatDate.ts'"* ]]
  run "$CTL" scope check README.md --slug jd
  [ "$status" -eq 0 ]
  [[ "$output" == *"Impact Zone"* ]]
  run bash -c "cd '$IMPACTDIR' && '$CTL' scope audit README.md --slug jd"
  [ "$status" -eq 0 ]
}

@test "scope justify --doc: a doc that names a Core or Impact Zone file path is accepted" {
  setup_doc_repo
  "$CTL" init --mode feature --slug jd --scope 'src/formatDate.ts' >/dev/null
  bash -c "cd '$IMPACTDIR' && '$CTL' scope impact --record --slug jd" >/dev/null
  run bash -c "cd '$IMPACTDIR' && '$CTL' scope justify docs/card.txt 'card docs' --doc --slug jd"
  [ "$status" -eq 0 ]
  [[ "$output" == *"names 'src/userCard.ts'"* ]]
}

@test "scope justify --doc: a doc that names nothing the session touches fails" {
  setup_doc_repo
  "$CTL" init --mode feature --slug jd --scope 'src/formatDate.ts' >/dev/null
  run bash -c "cd '$IMPACTDIR' && '$CTL' scope justify OTHER.md 'documents \`formatDate\`' --doc --slug jd"
  [ "$status" -eq 1 ]
  [[ "$output" == *"names no Core or Impact Zone file"* ]]
  run "$CTL" scope check OTHER.md --slug jd
  [ "$status" -eq 1 ]
}

@test "scope justify --doc: a non-documentation file is a usage error" {
  setup_doc_repo
  "$CTL" init --mode feature --slug jd --scope 'src/formatDate.ts' >/dev/null
  run bash -c "cd '$IMPACTDIR' && '$CTL' scope justify src/unrelated.ts 'documents \`formatDate\`' --doc --slug jd"
  [ "$status" -eq 2 ]
  [[ "$output" == *"is not documentation"* ]]
}

@test "scope justify: without --doc a README is still refused, with a hint" {
  setup_doc_repo
  "$CTL" init --mode feature --slug jd --scope 'src/formatDate.ts' >/dev/null
  run bash -c "cd '$IMPACTDIR' && '$CTL' scope justify README.md 'docs' --slug jd"
  [ "$status" -eq 2 ]
  [[ "$output" == *"add --doc"* ]]
}

@test "init: the lock names the agent that owns the mode (F168)" {
  "$CTL" init --mode feature --slug lk1 >/dev/null
  "$CTL" init --mode refactor --slug lk2 >/dev/null
  "$CTL" init --mode lifecycle --slug lk3 >/dev/null
  grep -q '^locked_by: Feature Agent$' "$DEVFLOW_SESSION_ROOT/lk1/phase-state.md"
  grep -q '^locked_by: Refactorer$' "$DEVFLOW_SESSION_ROOT/lk2/phase-state.md"
  grep -q '^locked_by: Orchestrator$' "$DEVFLOW_SESSION_ROOT/lk3/phase-state.md"
}

# ── Scope impact regressions found by the Wave 26 behaviour test ──────────────

STATE() { echo "$DEVFLOW_SESSION_ROOT/$1/phase-state.md"; }
frontmatter() { awk 'NR==1 && /^---$/ {f=1; next} f && /^---$/ {exit} f' "$(STATE "$1")"; }

setup_pricing_repo() { # a file whose imports name a file, among several that do not
  IMPACTDIR="$BATS_TEST_TMPDIR/pricing"
  mkdir -p "$IMPACTDIR/src" "$IMPACTDIR/test"
  printf "'use strict';\nfunction round2(n) { return Math.round(n * 100) / 100; }\nmodule.exports = { round2 };\n" > "$IMPACTDIR/src/money.js"
  printf "'use strict';\nconst { round2 } = require('./money');\nfunction unitPrice(c, i) { return round2(i.basePrice); }\nmodule.exports = { unitPrice };\n" > "$IMPACTDIR/src/pricing.js"
  printf "'use strict';\nconst { round2 } = require('./money');\nmodule.exports = { quoteLine: () => round2(1) };\n" > "$IMPACTDIR/src/quote.js"
  printf "const { unitPrice } = require('../src/pricing');\n" > "$IMPACTDIR/test/pricing.test.js"
  printf '# shop\n' > "$IMPACTDIR/README.md"
  printf '{ "name": "shop" }\n' > "$IMPACTDIR/package.json"
}

@test "scope impact: a file whose last import token matches nothing still reports, exit 0" {
  setup_pricing_repo
  "$CTL" init --mode feature --slug pr --scope 'src/pricing.js' >/dev/null
  run bash -c "cd '$IMPACTDIR' && '$CTL' scope impact src/pricing.js --slug pr"
  [ "$status" -eq 0 ]
  [[ "$output" == *"src/money.js"$'\t'"dependency"* ]]
  [[ "$output" == *"test/pricing.test.js"$'\t'"dependent"* ]]
}

@test "scope add: a second item under the last frontmatter list stays one key" {
  "$CTL" init --mode feature --slug dup >/dev/null
  "$CTL" scope add 'src/**' --slug dup >/dev/null
  "$CTL" scope add 'test/**' --slug dup >/dev/null
  [ "$(frontmatter dup | grep -c '^scope:')" -eq 1 ]
  run "$CTL" scope list --slug dup
  [[ "$output" == *"src/**"* && "$output" == *"test/**"* ]]
}

@test "scope impact --record: Core files and the framework store are not Impact Zone" {
  setup_pricing_repo
  export DEVFLOW_HOME="$IMPACTDIR/.devflow-home"
  mkdir -p "$DEVFLOW_HOME/registry"
  printf 'pricing\tcycle\n' > "$DEVFLOW_HOME/registry/cycles.tsv"
  "$CTL" init --mode feature --slug pr --scope 'src/**' >/dev/null
  run bash -c "cd '$IMPACTDIR' && '$CTL' scope impact --record --slug pr"
  [ "$status" -eq 0 ]
  local impact; impact="$(frontmatter pr | awk '/^impact:/ {f=1; next} /^[a-z_]+:/ {f=0} f')"
  [[ "$impact" == *"test/pricing.test.js"* ]]
  [[ "$impact" != *"src/"* ]]
  [[ "$impact" != *".devflow-home"* ]]
  [ "$(frontmatter pr | grep -c '^impact:')" -eq 1 ]
}

@test "scope audit (no files): audits everything changed since the implementation checkpoint, committed or not" {
  setup_impact_repo
  ( cd "$IMPACTDIR" && git init -q && git config user.email t@e && git config user.name t && git add -A && git commit -qm init )
  "$CTL" init --mode feature --slug im --scope 'src/formatDate.ts' >/dev/null
  bash -c "cd '$IMPACTDIR' && '$CTL' scope impact --record --slug im" >/dev/null
  "$CTL" checkpoint set pre-phase-5 "$(git -C "$IMPACTDIR" rev-parse HEAD)" --slug im >/dev/null
  ( cd "$IMPACTDIR" && echo "// caller updated" >> src/userCard.ts && git commit -qam "touch caller" )
  run bash -c "cd '$IMPACTDIR' && '$CTL' scope audit --slug im"
  [ "$status" -eq 1 ]
  [[ "$output" == *"src/userCard.ts"* ]]
}

@test "scope audit (no files): a new untracked Impact Zone file is audited too" {
  setup_impact_repo
  ( cd "$IMPACTDIR" && git init -q && git config user.email t@e && git config user.name t && git add src/formatDate.ts src/unrelated.ts && git commit -qm init )
  "$CTL" init --mode feature --slug im --scope 'src/formatDate.ts' >/dev/null
  bash -c "cd '$IMPACTDIR' && '$CTL' scope impact --record --slug im" >/dev/null
  run bash -c "cd '$IMPACTDIR' && '$CTL' scope audit --slug im"
  [ "$status" -eq 1 ]
  [[ "$output" == *"src/userCard.ts"* ]]
}

# ── Multi-session resolution (F03) ─────────────────────────────────────────────

@test "resolve_session: 2 sessions, exactly one with an active lock, resolves without --slug" {
  "$CTL" init --mode feature --slug locked >/dev/null
  "$CTL" init --mode lifecycle --slug abandoned >/dev/null
  "$CTL" lock release --slug abandoned >/dev/null
  run "$CTL" gate check plan_approval
  [ "$status" -eq 1 ]
  [[ "$output" == *"resolved to 'locked'"* ]]
  [[ "$output" == *"gate 'plan_approval' is CLOSED"* ]]
}

@test "resolve_session: 2 sessions both actively locked still requires --slug" {
  "$CTL" init --mode feature --slug a >/dev/null
  "$CTL" init --mode feature --slug b >/dev/null
  run "$CTL" gate check plan_approval
  [ "$status" -eq 2 ]
  [[ "$output" == *"disambiguate with --slug"* ]]
}

@test "resolve_session: 2 sessions, only stale locks, still requires --slug" {
  "$CTL" init --mode feature --slug old1 >/dev/null
  "$CTL" init --mode feature --slug old2 >/dev/null
  sed -i 's/^locked_since:.*/locked_since: 2020-01-01T00:00:00Z/' "$DEVFLOW_SESSION_ROOT/old1/phase-state.md"
  sed -i 's/^locked_since:.*/locked_since: 2020-01-01T00:00:00Z/' "$DEVFLOW_SESSION_ROOT/old2/phase-state.md"
  run "$CTL" gate check plan_approval
  [ "$status" -eq 2 ]
  [[ "$output" == *"disambiguate with --slug"* ]]
}

# ── Capabilities (regression for the marker-parse double-space fix) ───────────

@test "capabilities: defaults to unknown with no marker" {
  run "$CTL" capabilities
  [ "$status" -eq 0 ]
  [[ "$output" == *"subagents: unknown"* ]]
  [[ "$output" == *"runtime: unknown"* ]]
}

@test "capabilities get: returns a single value for runtime from the marker" {
  mkdir -p "$BATS_TEST_TMPDIR/bin"
  cp "$CTL" "$BATS_TEST_TMPDIR/bin/devflow-ctl"
  printf 'profile: claude-code\nsubagents: true\nruntime: true\n' \
    > "$BATS_TEST_TMPDIR/.devflow-environment"
  run "$BATS_TEST_TMPDIR/bin/devflow-ctl" capabilities get runtime
  [ "$status" -eq 0 ]
  [ "$output" = "true" ]
}

@test "capabilities: prints a single space when reading a marker" {
  mkdir -p "$BATS_TEST_TMPDIR/bin"
  cp "$CTL" "$BATS_TEST_TMPDIR/bin/devflow-ctl"
  printf 'profile: claude-code\nsubagents: true\nvision: true\n' \
    > "$BATS_TEST_TMPDIR/.devflow-environment"
  run "$BATS_TEST_TMPDIR/bin/devflow-ctl" capabilities
  [ "$status" -eq 0 ]
  [[ "$output" == *"subagents: true"* ]]
  # The bug this guards against rendered "subagents:  true" (two spaces).
  [[ "$output" != *"subagents:  true"* ]]
}

@test "capabilities get: returns a single value from the marker" {
  mkdir -p "$BATS_TEST_TMPDIR/bin"
  cp "$CTL" "$BATS_TEST_TMPDIR/bin/devflow-ctl"
  printf 'profile: claude-code\nsubagents: true\n' \
    > "$BATS_TEST_TMPDIR/.devflow-environment"
  run "$BATS_TEST_TMPDIR/bin/devflow-ctl" capabilities get subagents
  [ "$status" -eq 0 ]
  [ "$output" = "true" ]
}

# ── Deterministic security scan ───────────────────────────────────────────────

setup_scan() { SCANDIR="$BATS_TEST_TMPDIR/scan"; mkdir -p "$SCANDIR"; }

@test "scan secrets: detects a hardcoded AWS access key" {
  setup_scan
  printf 'const k = "AKIAIOSFODNN7EXAMPLE";\n' > "$SCANDIR/config.js"
  run bash -c "cd '$SCANDIR' && '$CTL' scan secrets"
  [ "$status" -eq 1 ]
  [[ "$output" == *"AWS access key"* ]]
  [[ "$output" == *"config.js:1"* ]]
}

@test "scan secrets: detects a private key block" {
  setup_scan
  printf -- '-----BEGIN RSA PRIVATE KEY-----\nMIIabc\n-----END RSA PRIVATE KEY-----\n' > "$SCANDIR/id_rsa"
  run bash -c "cd '$SCANDIR' && '$CTL' scan secrets"
  [ "$status" -eq 1 ]
  [[ "$output" == *"Private key block"* ]]
}

@test "scan secrets: clean tree passes" {
  setup_scan
  printf 'export const greet = () => "hello world";\n' > "$SCANDIR/app.js"
  run bash -c "cd '$SCANDIR' && '$CTL' scan secrets"
  [ "$status" -eq 0 ]
  [[ "$output" == *"clean"* ]]
}

@test "scan sca: skips gracefully without a manifest" {
  setup_scan
  printf 'just text\n' > "$SCANDIR/notes.txt"
  run bash -c "cd '$SCANDIR' && '$CTL' scan sca"
  [ "$status" -eq 0 ]
  [[ "$output" == *"skipped"* ]]
  [[ "$output" == *"Node, Python, Rust, Ruby, Go, PHP, .NET, Java"* ]]
}

@test "scan sca: Python manifest skips honestly when pip-audit is absent" {
  setup_scan
  printf 'requests==2.0.0\n' > "$SCANDIR/requirements.txt"
  PATH="/usr/bin:/bin" run bash -c "cd '$SCANDIR' && '$CTL' scan sca"
  [ "$status" -eq 0 ]
  [[ "$output" == *"pip-audit not installed"* ]]
}

@test "scan sca: Rust manifest skips honestly when cargo-audit is absent" {
  setup_scan
  printf '[package]\nname = "x"\n' > "$SCANDIR/Cargo.toml"
  PATH="/usr/bin:/bin" run bash -c "cd '$SCANDIR' && '$CTL' scan sca"
  [ "$status" -eq 0 ]
  [[ "$output" == *"cargo-audit not installed"* ]]
}

@test "scan sca: Ruby manifest skips honestly when bundle-audit is absent" {
  setup_scan
  printf 'source "https://rubygems.org"\n' > "$SCANDIR/Gemfile"
  PATH="/usr/bin:/bin" run bash -c "cd '$SCANDIR' && '$CTL' scan sca"
  [ "$status" -eq 0 ]
  [[ "$output" == *"bundle-audit not installed"* ]]
}

@test "scan sca: Go manifest skips honestly when govulncheck is absent" {
  setup_scan
  printf 'module example.com/x\n\ngo 1.21\n' > "$SCANDIR/go.mod"
  PATH="/usr/bin:/bin" run bash -c "cd '$SCANDIR' && '$CTL' scan sca"
  [ "$status" -eq 0 ]
  [[ "$output" == *"govulncheck not installed"* ]]
}

@test "scan sca: Java manifest reports the zero-config-tool limitation honestly" {
  setup_scan
  printf '<project></project>\n' > "$SCANDIR/pom.xml"
  run bash -c "cd '$SCANDIR' && '$CTL' scan sca"
  [ "$status" -eq 0 ]
  [[ "$output" == *"no zero-config CLI auditor available"* ]]
}

@test "scan sca: a monorepo with 2 manifests audits both, not just the first" {
  setup_scan
  printf '{"name":"x","version":"1.0.0"}' > "$SCANDIR/package.json"
  printf 'requests==2.0.0\n' > "$SCANDIR/requirements.txt"
  PATH="/usr/bin:/bin:$(dirname "$(command -v npm)")" run bash -c "cd '$SCANDIR' && '$CTL' scan sca"
  [ "$status" -eq 0 ]
  [[ "$output" == *"pip-audit not installed"* ]]
}

@test "scan all: clean tree with no manifest passes" {
  setup_scan
  printf 'ok\n' > "$SCANDIR/readme.md"
  run bash -c "cd '$SCANDIR' && '$CTL' scan all"
  [ "$status" -eq 0 ]
  [[ "$output" == *"scan: clean"* ]]
}

@test "scan: unknown kind is a usage error" {
  run "$CTL" scan bogus
  [ "$status" -eq 2 ]
  [[ "$output" == *"usage"* ]]
}

@test "scan: re-scan is a clean oracle for the remediation loop" {
  setup_scan
  # Red: a committed secret -> scan FAILS (exit 1).
  printf 'const k = "AKIAIOSFODNN7EXAMPLE";\n' > "$SCANDIR/config.js"
  run bash -c "cd '$SCANDIR' && '$CTL' scan secrets"
  [ "$status" -eq 1 ]
  # Fix: move the secret to env. Re-scan -> clean (exit 0). BLOCK is cleared.
  printf 'const k = process.env.AWS_KEY;\n' > "$SCANDIR/config.js"
  run bash -c "cd '$SCANDIR' && '$CTL' scan secrets"
  [ "$status" -eq 0 ]
}

@test "scan sast: skips gracefully when semgrep is absent" {
  if command -v semgrep >/dev/null 2>&1; then skip "semgrep is installed"; fi
  setup_scan
  printf 'const x = 1;\n' > "$SCANDIR/app.js"
  run bash -c "cd '$SCANDIR' && '$CTL' scan sast"
  [ "$status" -eq 0 ]
  [[ "$output" == *"semgrep not installed"* ]]
}

@test "scan all: includes the SAST dimension" {
  setup_scan
  printf 'ok\n' > "$SCANDIR/readme.md"
  run bash -c "cd '$SCANDIR' && '$CTL' scan all"
  [[ "$output" == *"code patterns (SAST)"* ]]
}

# ── Artifacts check — standalone types (F28) ───────────────────────────────────

@test "artifacts check: feature — a complete report passes" {
  local f="$BATS_TEST_TMPDIR/r.md"
  printf '## Summary\n## Definition of Done\n| # | Criterion | Verify | Met? | Evidence |\n|---|-----------|--------|:----:|----------|\n| 1 | Order is created | test — POST /orders returns 201 with {id} | ✅ | orders.test.ts |\n## Files Changed\n## Tasks Completed\n## Tests\n## Self-Review\n## Critical Friend\n- **Mode:** parallel — 1 subagent(s)\n- **Standards loaded:** security.md (always), design-principles.md (always)\n- **Findings:** none\n' > "$f"
  run "$CTL" artifacts check feature "$f"
  [ "$status" -eq 0 ]
}

@test "artifacts check: feature — a missing section fails" {
  local f="$BATS_TEST_TMPDIR/r.md"
  printf '## Summary\n' > "$f"
  run "$CTL" artifacts check feature "$f"
  [ "$status" -eq 1 ]
  [[ "$output" == *"missing required section"* ]]
}

@test "artifacts check: bugfix — a complete report passes" {
  local f="$BATS_TEST_TMPDIR/r.md"
  printf '## Bug Report\n## Root Cause\n## Reproduction Test\n## Fix Applied\n## Verification\n## Definition of Done\n| # | Criterion | Verify | Met? | Evidence |\n|---|-----------|--------|:----:|----------|\n| 1 | Order is created | test — POST /orders returns 201 with {id} | ✅ | orders.test.ts |\n## Critical Friend\n- **Standards loaded:** security.md (always), design-principles.md (always)\n- **Findings:** none\n' > "$f"
  run "$CTL" artifacts check bugfix "$f"
  [ "$status" -eq 0 ]
}

@test "artifacts check: refactor — a complete report passes" {
  local f="$BATS_TEST_TMPDIR/r.md"
  printf '## Scope\n## Changes Applied\n## Regression Guard\n## Definition of Done\n| # | Criterion | Verify | Met? | Evidence |\n|---|-----------|--------|:----:|----------|\n| 1 | Order is created | test — POST /orders returns 201 with {id} | ✅ | orders.test.ts |\n## Critical Friend\n- **Standards loaded:** security.md (always), design-principles.md (always)\n- **Findings:** none\n' > "$f"
  run "$CTL" artifacts check refactor "$f"
  [ "$status" -eq 0 ]
}

# ── Definition of Done — every criterion names how it is verified (F108) ──────

ctx() { # ctx <dod bullet lines...> — a context.md with a DoD section, then another section
  { echo "# Context"; echo ""; echo "## Definition of Done"; printf '%s\n' "$@"; echo ""; echo "## Constraints"; echo "- none"; } > "$BATS_TEST_TMPDIR/context.md"
}

@test "artifacts check context: criteria with a verify method pass (test, command, manual)" {
  ctx "- POST /orders creates the order → verify: test — responds 201 with {id, status:\"pending\"}" \
      "- [ ] p95 does not regress → verify: command — npm run bench stays under the README baseline" \
      "- Prints on the kiosk -> verify: manual - needs the physical printer: the receipt prints"
  run "$CTL" artifacts check context "$BATS_TEST_TMPDIR/context.md"
  [ "$status" -eq 0 ]
  [[ "$output" != *"WARN"* ]]
}

@test "artifacts check context: a criterion without verify fails and is named" {
  ctx "- POST /orders creates the order → verify: test — responds 201" "- The feature is done"
  run "$CTL" artifacts check context "$BATS_TEST_TMPDIR/context.md"
  [ "$status" -eq 1 ]
  [[ "$output" == *"without a verification method (The feature is done)"* ]]
}

@test "artifacts check context: an unknown verify type or an empty observable fails" {
  ctx "- Order created → verify: vibes — looks right"
  run "$CTL" artifacts check context "$BATS_TEST_TMPDIR/context.md"
  [ "$status" -eq 1 ]
  ctx "- Order created → verify: test —   "
  run "$CTL" artifacts check context "$BATS_TEST_TMPDIR/context.md"
  [ "$status" -eq 1 ]
  ctx "- Kiosk prints → verify: manual"
  run "$CTL" artifacts check context "$BATS_TEST_TMPDIR/context.md"
  [ "$status" -eq 1 ]
}

@test "artifacts check context: a vague observable passes with a warning, never fails" {
  ctx "- Login → verify: test — it works correctly"
  run "$CTL" artifacts check context "$BATS_TEST_TMPDIR/context.md"
  [ "$status" -eq 0 ]
  [[ "$output" == *"WARN: DoD criterion with a vague observable"* ]]
}

@test "artifacts check context: no criteria, or no DoD section, fails" {
  ctx ""
  run "$CTL" artifacts check context "$BATS_TEST_TMPDIR/context.md"
  [ "$status" -eq 1 ]
  [[ "$output" == *"has no criteria"* ]]
  printf '# Context\n## Constraints\n- none\n' > "$BATS_TEST_TMPDIR/context.md"
  run "$CTL" artifacts check context "$BATS_TEST_TMPDIR/context.md"
  [ "$status" -eq 1 ]
  [[ "$output" == *"missing required section"* ]]
}

@test "artifacts check context: bullets outside the DoD section are not criteria" {
  ctx "- Order created → verify: test — 201"
  printf '\n## Edge Cases\n- empty cart\n' >> "$BATS_TEST_TMPDIR/context.md"
  run "$CTL" artifacts check context "$BATS_TEST_TMPDIR/context.md"
  [ "$status" -eq 0 ]
}

@test "artifacts check context: works under a hostile locale" {
  locale -a 2>/dev/null | grep -qi '^es_ES.utf' || skip "es_ES.UTF-8 not installed"
  ctx "- Pedido creado → verify: test — responde 201" "- Sin método"
  LC_ALL=es_ES.UTF-8 run "$CTL" artifacts check context "$BATS_TEST_TMPDIR/context.md"
  [ "$status" -eq 1 ]
  [[ "$output" == *"(Sin método)"* ]]
}

@test "artifacts check feature: the DoD table needs a Verify column, filled on every row" {
  local f="$BATS_TEST_TMPDIR/r.md"
  printf '## Summary\n## Definition of Done\n| # | Criterion | Met? | Evidence |\n|---|---|---|---|\n| 1 | Order created | ✅ | t |\n## Files Changed\n## Tasks Completed\n## Tests\n## Self-Review\n## Critical Friend\n- **Mode:** parallel — 1 subagent(s)\n- **Standards loaded:** security.md (always), design-principles.md (always)\n- **Findings:** none\n' > "$f"
  run "$CTL" artifacts check feature "$f"
  [ "$status" -eq 1 ]
  [[ "$output" == *"has no 'Verify' column"* ]]
  printf '## Summary\n## Definition of Done\n| # | Criterion | Verify | Met? | Evidence |\n|---|---|---|---|---|\n| 1 | Order created | test — 201 | ✅ | t |\n| 2 | Fast enough |  | ✅ | t |\n## Files Changed\n## Tasks Completed\n## Tests\n## Self-Review\n## Critical Friend\n- **Mode:** parallel — 1 subagent(s)\n- **Standards loaded:** security.md (always), design-principles.md (always)\n- **Findings:** none\n' > "$f"
  run "$CTL" artifacts check feature "$f"
  [ "$status" -eq 1 ]
  [[ "$output" == *"(Fast enough)"* ]]
}

@test "artifacts check bugfix: an empty DoD table fails" {
  local f="$BATS_TEST_TMPDIR/r.md"
  printf '## Bug Report\n## Root Cause\n## Reproduction Test\n## Fix Applied\n## Verification\n## Definition of Done\n| # | Criterion | Verify | Met? | Evidence |\n|---|---|---|---|---|\n## Critical Friend\n- **Standards loaded:** security.md (always), design-principles.md (always)\n- **Findings:** none\n' > "$f"
  run "$CTL" artifacts check bugfix "$f"
  [ "$status" -eq 1 ]
  [[ "$output" == *"has no criteria"* ]]
}

@test "artifacts check feature: Critical Friend must list the standards loaded (F152)" {
  local f="$BATS_TEST_TMPDIR/r.md" head='## Summary\n## Definition of Done\n| # | Criterion | Verify | Met? | Evidence |\n|---|---|---|---|---|\n| 1 | Order created | test — 201 | ✅ | t |\n## Files Changed\n## Tasks Completed\n## Tests\n## Self-Review\n'
  printf "$head"'## Critical Friend\n- **Findings:** none\n' > "$f"
  run "$CTL" artifacts check feature "$f"
  [ "$status" -eq 1 ]
  [[ "$output" == *"Standards loaded"* ]]
  printf "$head"'## Critical Friend\n- **Standards loaded:** security.md, solid.md\n' > "$f"
  run "$CTL" artifacts check feature "$f"
  [ "$status" -eq 1 ]
  [[ "$output" == *"design-principles.md"* ]]
  printf "$head"'## Critical Friend\n- **Mode:** parallel — 1 subagent(s)\n- **Standards loaded:** security.md, design-principles.md, rest-api.md\n' > "$f"
  run "$CTL" artifacts check feature "$f"
  [ "$status" -eq 0 ]
}

@test "artifacts check feature: Critical Friend must say how it ran; sequential says no fresh context (F155, F156)" {
  local f="$BATS_TEST_TMPDIR/r.md" head='## Summary\n## Definition of Done\n| # | Criterion | Verify | Met? | Evidence |\n|---|---|---|---|---|\n| 1 | Order created | test — 201 | ✅ | t |\n## Files Changed\n## Tasks Completed\n## Tests\n## Self-Review\n'
  printf "$head"'## Critical Friend\n- **Standards loaded:** security.md, design-principles.md\n' > "$f"
  run "$CTL" artifacts check feature "$f"
  [ "$status" -eq 1 ]
  [[ "$output" == *"'**Mode:** parallel|sequential'"* ]]
  printf "$head"'## Critical Friend\n- **Mode:** sequential\n- **Standards loaded:** security.md, design-principles.md\n' > "$f"
  run "$CTL" artifacts check feature "$f"
  [ "$status" -eq 1 ]
  [[ "$output" == *"no fresh context"* ]]
  printf "$head"'## Critical Friend\n- **Mode:** sequential — no fresh context\n- **Standards loaded:** security.md, design-principles.md\n' > "$f"
  run "$CTL" artifacts check feature "$f"
  [ "$status" -eq 0 ]
  # bug-fix and refactor do not dispatch their Critical Friend: no Mode line needed
  printf '## Bug Report\n## Root Cause\n## Reproduction Test\n## Fix Applied\n## Verification\n## Definition of Done\n| # | Criterion | Verify | Met? | Evidence |\n|---|---|---|---|---|\n| 1 | Order created | test — 201 | ✅ | t |\n## Critical Friend\n- **Standards loaded:** security.md, design-principles.md\n' > "$f"
  run "$CTL" artifacts check bugfix "$f"
  [ "$status" -eq 0 ]
}

cf_findings() { # cf_findings <slug> <n> <count line> — one Critical Friend findings file
  local d="$DEVFLOW_SESSION_ROOT/$1/critical-friend"
  mkdir -p "$d"
  printf '%s\n- WARN — Security Risks — x → security.md §2\n' "$3" > "$d/$2.md"
}

@test "gate: a feature session declares critical_friend; a lifecycle session does not (F162)" {
  "$CTL" init --mode feature --slug f >/dev/null
  run "$CTL" gate check critical_friend --slug f
  [ "$status" -eq 1 ]
  [[ "$output" == *"CLOSED (state: pending)"* ]]
  run "$CTL" status --slug f
  [[ "$output" == *"critical_friend: pending"* ]]
  "$CTL" init --mode lifecycle --slug l >/dev/null
  run "$CTL" gate check critical_friend --slug l
  [[ "$output" == *"not declared"* ]]
}

@test "gate: critical_friend passed needs findings files with no BLOCK, read from one count line (F162)" {
  "$CTL" init --mode feature --slug f >/dev/null
  run "$CTL" gate set critical_friend passed --slug f
  [ "$status" -eq 1 ]
  [[ "$output" == *"no findings files"* ]]
  cf_findings f 1 '**Count:** 1 BLOCK, 0 WARN, 0 INFO'
  run "$CTL" gate set critical_friend passed --slug f
  [ "$status" -eq 1 ]
  [[ "$output" == *"reports 1 BLOCK"* ]]
  grep -q 'gate-refused' "$DEVFLOW_HOME/memory/friction.log"
  cf_findings f 1 'no count line here — 0 BLOCK'
  run "$CTL" gate set critical_friend passed --slug f
  [ "$status" -eq 1 ]
  [[ "$output" == *"0 count lines"* ]]
  cf_findings f 1 '**Count:** 0 BLOCK, 1 WARN, 0 INFO'
  cf_findings f 2 '**Count:** 0 BLOCK, 0 WARN, 2 INFO'
  run "$CTL" gate set critical_friend passed --slug f
  [ "$status" -eq 0 ]
  # a file archived from an earlier pass does not count
  cf_findings f 1-pass1 '**Count:** 3 BLOCK, 0 WARN, 0 INFO'
  "$CTL" gate set critical_friend blocked --slug f >/dev/null
  "$CTL" gate set critical_friend pending --slug f >/dev/null
  run "$CTL" gate set critical_friend passed --slug f
  [ "$status" -eq 0 ]
}

@test "gate: plan_approval waits for the critical_friend gate (F162)" {
  "$CTL" init --mode feature --slug f >/dev/null
  run "$CTL" gate set plan_approval approved --slug f
  [ "$status" -eq 1 ]
  [[ "$output" == *"critical_friend gate is 'pending'"* ]]
  "$CTL" gate set critical_friend blocked --slug f >/dev/null
  run "$CTL" gate set plan_approval approved --slug f
  [ "$status" -eq 1 ]
  run "$CTL" gate set critical_friend pending --slug f
  [ "$status" -eq 0 ]
  "$CTL" gate set critical_friend blocked --slug f >/dev/null
  "$CTL" gate set critical_friend accepted-risks --slug f >/dev/null
  run "$CTL" gate set plan_approval approved --slug f
  [ "$status" -eq 0 ]
  run "$CTL" gate set critical_friend pending --slug f
  [ "$status" -eq 2 ]
  # sessions without the gate approve as before
  "$CTL" init --mode refactor --slug r >/dev/null
  run "$CTL" gate set plan_approval approved --slug r
  [ "$status" -eq 0 ]
}

@test "artifacts check bugfix/refactor: a report without Critical Friend fails" {
  local f="$BATS_TEST_TMPDIR/r.md"
  printf '## Scope\n## Changes Applied\n## Regression Guard\n## Definition of Done\n| # | Criterion | Verify | Met? | Evidence |\n|---|---|---|---|---|\n| 1 | Same output | test — snapshot unchanged | ✅ | t |\n' > "$f"
  run "$CTL" artifacts check refactor "$f"
  [ "$status" -eq 1 ]
  [[ "$output" == *"Critical Friend"* ]]
}

@test "escape: validation:<dimension> is a framework layer (F144)" {
  setup_escape
  run "$CTL" escape add --class standard-design --layer validation:security --ref "PR#1" --note "secret in the request not flagged"
  [ "$status" -eq 0 ]
  [[ "$output" == *"'validation:security' is a framework layer"* ]]
  run "$CTL" escape add --class standard-design --layer validation: --ref "PR#1" --note "x"
  [ "$status" -eq 2 ]
}

@test "artifacts check: perf — a complete report passes" {
  local f="$BATS_TEST_TMPDIR/r.md"
  printf '## Summary\n## Static Analysis Findings\n## Benchmark Results\n## Recommendations\n' > "$f"
  run "$CTL" artifacts check perf "$f"
  [ "$status" -eq 0 ]
}

@test "artifacts check: migration — a complete report passes" {
  local f="$BATS_TEST_TMPDIR/r.md"
  printf '## Schema Changes\n## Migration Files Generated\n## Compatibility Analysis\n## Rollback Plan\n' > "$f"
  run "$CTL" artifacts check migration "$f"
  [ "$status" -eq 0 ]
}

@test "artifacts check: contract — a complete report passes" {
  local f="$BATS_TEST_TMPDIR/r.md"
  printf '## Endpoints Validated\n## Contract Definition\n## Discrepancies\n## Coverage Summary\n' > "$f"
  run "$CTL" artifacts check contract "$f"
  [ "$status" -eq 0 ]
}

@test "artifacts check: docs — a complete report passes" {
  local f="$BATS_TEST_TMPDIR/r.md"
  printf '## Documentation Generated\n## Artifact Sources Used\n' > "$f"
  run "$CTL" artifacts check docs "$f"
  [ "$status" -eq 0 ]
}

@test "artifacts check: reverse — a complete report passes" {
  local f="$BATS_TEST_TMPDIR/r.md"
  printf '## Project Overview\n## Generated Artifacts\n## Stack Profile\n## Known Unknowns\n' > "$f"
  run "$CTL" artifacts check reverse "$f"
  [ "$status" -eq 0 ]
}

# ── Artifacts check — review Coverage (F95) ────────────────────────────────────

@test "artifacts check: review — Coverage accounting for Correctness & Behavior passes" {
  local f="$BATS_TEST_TMPDIR/review.md"
  printf '## Summary\nok\n## Findings\nnone\n## Verdict\nAPPROVED\n## Coverage\n| 4 — Correctness & Behavior | ✅ | — | consumers read: a.ts |\n' > "$f"
  run "$CTL" artifacts check review "$f"
  [ "$status" -eq 0 ]
}

@test "artifacts check: review — a review without Coverage fails" {
  local f="$BATS_TEST_TMPDIR/review.md"
  printf '## Summary\nok\n## Findings\nnone\n## Verdict\nAPPROVED\n' > "$f"
  run "$CTL" artifacts check review "$f"
  [ "$status" -eq 1 ]
  [[ "$output" == *"missing required section(s): Coverage"* ]]
}

@test "artifacts check: review — an empty Coverage section fails" {
  local f="$BATS_TEST_TMPDIR/review.md"
  printf '## Summary\nok\n## Findings\nnone\n## Coverage\n\n## Verdict\nAPPROVED\n' > "$f"
  run "$CTL" artifacts check review "$f"
  [ "$status" -eq 1 ]
  [[ "$output" == *"## Coverage is empty"* ]]
}

@test "artifacts check: review — Coverage that omits Correctness & Behavior fails" {
  local f="$BATS_TEST_TMPDIR/review.md"
  printf '## Summary\nok\n## Findings\nnone\n## Verdict\nAPPROVED\n## Coverage\n| 1 — Security & Safety | ✅ | security.md | |\n' > "$f"
  run "$CTL" artifacts check review "$f"
  [ "$status" -eq 1 ]
  [[ "$output" == *"does not account for the Correctness & Behavior dimension"* ]]
}

@test "artifacts check: unknown type is a usage error" {
  local f="$BATS_TEST_TMPDIR/r.md"
  printf '## Anything\n' > "$f"
  run "$CTL" artifacts check bogus "$f"
  [ "$status" -eq 2 ]
  [[ "$output" == *"unknown artifact type"* ]]
}

# ── Clean safety (F27) ──────────────────────────────────────────────────────────

@test "clean: a freshly-released session survives (grace period, not stale yet)" {
  "$CTL" init --mode feature --slug fresh >/dev/null
  "$CTL" lock release --slug fresh >/dev/null
  run "$CTL" clean
  [ "$status" -eq 0 ]
  [[ "$output" == *"no stale sessions"* ]]
  [ -d "$DEVFLOW_SESSION_ROOT/fresh" ]
}

@test "clean: an unlocked session past the stale window is removed" {
  "$CTL" init --mode feature --slug old >/dev/null
  "$CTL" lock release --slug old >/dev/null
  sed -i 's/^locked_since:.*/locked_since: 2020-01-01T00:00:00Z/' "$DEVFLOW_SESSION_ROOT/old/phase-state.md"
  run "$CTL" clean
  [ "$status" -eq 0 ]
  [[ "$output" == *"removed: old"* ]]
  [ ! -d "$DEVFLOW_SESSION_ROOT/old" ]
}

@test "clean: a session marked cancelled is never removed, even if stale" {
  "$CTL" init --mode feature --slug cancelled >/dev/null
  "$CTL" config set status cancelled --slug cancelled >/dev/null
  "$CTL" lock release --slug cancelled >/dev/null
  sed -i 's/^locked_since:.*/locked_since: 2020-01-01T00:00:00Z/' "$DEVFLOW_SESSION_ROOT/cancelled/phase-state.md"
  run "$CTL" clean
  [ "$status" -eq 0 ]
  [ -d "$DEVFLOW_SESSION_ROOT/cancelled" ]
}

@test "clean --force: removes everything, including a cancelled session" {
  "$CTL" init --mode feature --slug cancelled >/dev/null
  "$CTL" config set status cancelled --slug cancelled >/dev/null
  run "$CTL" clean --force
  [ "$status" -eq 0 ]
  [ ! -d "$DEVFLOW_SESSION_ROOT/cancelled" ]
}

@test "config: status only accepts active or cancelled" {
  "$CTL" init --mode feature --slug s >/dev/null
  run "$CTL" config set status bogus --slug s
  [ "$status" -eq 2 ]
  [[ "$output" == *"must be 'active' or 'cancelled'"* ]]
}

# ── Doctor (install / session diagnostics) ────────────────────────────────────

@test "doctor: clean environment reports no failures" {
  run "$CTL" doctor
  [ "$status" -eq 0 ]
  [[ "$output" == *"Summary: 0 failure(s)"* ]]
}

@test "doctor: a healthy session is reported healthy" {
  "$CTL" init --mode feature --slug ok >/dev/null
  run "$CTL" doctor
  [ "$status" -eq 0 ]
  [[ "$output" == *"session 'ok': healthy"* ]]
}

@test "doctor: a phase-state with no frontmatter is a FAIL" {
  mkdir -p "$DEVFLOW_SESSION_ROOT/bad"
  printf 'garbage, no frontmatter\n' > "$DEVFLOW_SESSION_ROOT/bad/phase-state.md"
  run "$CTL" doctor
  [ "$status" -eq 1 ]
  [[ "$output" == *"[FAIL]"* ]]
  [[ "$output" == *"no YAML frontmatter"* ]]
}

@test "doctor: a session missing required keys is a FAIL" {
  mkdir -p "$DEVFLOW_SESSION_ROOT/incomplete"
  printf -- '---\ndevflow: 1\nslug: incomplete\n---\n' > "$DEVFLOW_SESSION_ROOT/incomplete/phase-state.md"
  run "$CTL" doctor
  [ "$status" -eq 1 ]
  [[ "$output" == *"missing frontmatter key"* ]]
}

@test "doctor: a stale lock is a warning, not a failure" {
  mkdir -p "$DEVFLOW_SESSION_ROOT/stuck"
  printf -- '---\ndevflow: 1\nslug: stuck\nmode: feature\nphase: 3\nlocked_by: Architect\nlocked_since: 2020-01-01T00:00:00Z\n---\n' \
    > "$DEVFLOW_SESSION_ROOT/stuck/phase-state.md"
  run "$CTL" doctor
  [ "$status" -eq 0 ]
  [[ "$output" == *"STALE lock"* ]]
}

# ── Lock: acquire / release / --force / stale (F22) ─────────────────────────────

@test "lock acquire: acquires an unlocked session for the named agent" {
  "$CTL" init --mode feature --slug la1 >/dev/null
  "$CTL" lock release --slug la1 >/dev/null
  run "$CTL" lock acquire Implementer --slug la1
  [ "$status" -eq 0 ]
  [[ "$output" == *"lock acquired by Implementer"* ]]
  run "$CTL" config get branch --slug la1
  [ "$status" -eq 0 ]
}

@test "lock acquire: fails when held by a different, non-stale agent without --force" {
  "$CTL" init --mode feature --slug la2 >/dev/null
  run "$CTL" lock acquire Implementer --slug la2
  [ "$status" -eq 1 ]
  [[ "$output" == *"lock held by Feature Agent"* ]]
  [[ "$output" == *"--force"* ]]
}

@test "lock acquire: --force breaks a non-stale lock held by another agent" {
  "$CTL" init --mode feature --slug la3 >/dev/null
  run "$CTL" lock acquire Implementer --force --slug la3
  [ "$status" -eq 0 ]
  [[ "$output" == *"lock acquired by Implementer"* ]]
}

@test "lock acquire: a stale lock is acquirable without --force" {
  "$CTL" init --mode feature --slug la4 >/dev/null
  local state="$DEVFLOW_SESSION_ROOT/la4/phase-state.md"
  sed -i 's/^locked_since:.*/locked_since: 2020-01-01T00:00:00Z/' "$state"
  run "$CTL" lock acquire Implementer --slug la4
  [ "$status" -eq 0 ]
  [[ "$output" == *"lock acquired by Implementer"* ]]
}

@test "lock acquire: requires an agent name" {
  "$CTL" init --mode feature --slug la5 >/dev/null
  run "$CTL" lock acquire --slug la5
  [ "$status" -eq 2 ]
  [[ "$output" == *"usage: devflow-ctl lock acquire"* ]]
}

@test "lock release: sets locked_by to none and stamps locked_since" {
  "$CTL" init --mode feature --slug lr1 >/dev/null
  run "$CTL" lock release --slug lr1
  [ "$status" -eq 0 ]
  [[ "$output" == *"lock released"* ]]
  grep -q "^locked_by: none" "$DEVFLOW_SESSION_ROOT/lr1/phase-state.md"
  ! grep -q "^locked_since: —" "$DEVFLOW_SESSION_ROOT/lr1/phase-state.md"
}

@test "lock: unknown action is a usage error" {
  "$CTL" init --mode feature --slug lu1 >/dev/null
  run "$CTL" lock bogus --slug lu1
  [ "$status" -eq 2 ]
  [[ "$output" == *"usage: devflow-ctl lock"* ]]
}

# ── Config: pair_mode / rigor validation (F22) ──────────────────────────────────

@test "config set: pair_mode accepts true and false" {
  "$CTL" init --mode feature --slug cfg1 >/dev/null
  run "$CTL" config set pair_mode true --slug cfg1
  [ "$status" -eq 0 ]
  run "$CTL" config get pair_mode --slug cfg1
  [ "$output" = "true" ]
  run "$CTL" config set pair_mode false --slug cfg1
  [ "$status" -eq 0 ]
  run "$CTL" config get pair_mode --slug cfg1
  [ "$output" = "false" ]
}

@test "config set: pair_mode rejects a non-boolean value" {
  "$CTL" init --mode feature --slug cfg2 >/dev/null
  run "$CTL" config set pair_mode maybe --slug cfg2
  [ "$status" -eq 2 ]
  [[ "$output" == *"pair_mode must be 'true' or 'false'"* ]]
}

@test "config set: rigor accepts each of the 4 valid levels" {
  "$CTL" init --mode feature --slug cfg3 >/dev/null
  for level in light standard deep maximum; do
    run "$CTL" config set rigor "$level" --slug cfg3
    [ "$status" -eq 0 ]
    run "$CTL" config get rigor --slug cfg3
    [ "$output" = "$level" ]
  done
}

@test "config set: rigor rejects an invalid level" {
  "$CTL" init --mode feature --slug cfg4 >/dev/null
  run "$CTL" config set rigor extreme --slug cfg4
  [ "$status" -eq 2 ]
  [[ "$output" == *"rigor must be 'light', 'standard', 'deep', or 'maximum'"* ]]
}

@test "config set: unknown key is a usage error" {
  "$CTL" init --mode feature --slug cfg5 >/dev/null
  run "$CTL" config set bogus_key x --slug cfg5
  [ "$status" -eq 2 ]
  [[ "$output" == *"key must be one of"* ]]
}

# ── Checkpoint: set / get / missing (F22) ───────────────────────────────────────

@test "checkpoint set/get: round-trips a named checkpoint SHA" {
  "$CTL" init --mode feature --slug cp1 >/dev/null
  run "$CTL" checkpoint set pre-impl abc1234 --slug cp1
  [ "$status" -eq 0 ]
  [[ "$output" == *"checkpoint 'pre-impl' = abc1234"* ]]
  run "$CTL" checkpoint get pre-impl --slug cp1
  [ "$status" -eq 0 ]
  [ "$output" = "abc1234" ]
}

@test "checkpoint get: a checkpoint that was never set fails clearly" {
  "$CTL" init --mode feature --slug cp2 >/dev/null
  run "$CTL" checkpoint get never-set --slug cp2
  [ "$status" -eq 2 ]
  [[ "$output" == *"not recorded"* ]]
}

@test "checkpoint set: requires both a name and a sha" {
  "$CTL" init --mode feature --slug cp3 >/dev/null
  run "$CTL" checkpoint set pre-impl --slug cp3
  [ "$status" -eq 2 ]
  [[ "$output" == *"usage: devflow-ctl checkpoint set"* ]]
}

# ── Knowledge base: list / add (F22) ────────────────────────────────────────────

setup_knowledge() {
  export DEVFLOW_KNOWLEDGE_FILE="$BATS_TEST_TMPDIR/learnings.md"
  export DEVFLOW_STANDARDS_PROFILE="$BATS_TEST_TMPDIR/standards-profile.md"
}

@test "knowledge list: reports 'not found' when the KB doesn't exist yet" {
  setup_knowledge
  run "$CTL" knowledge list
  [ "$status" -eq 0 ]
  [[ "$output" == *"Knowledge base not found"* ]]
}

@test "knowledge add: creates the KB with header + Cycle History when missing" {
  setup_knowledge
  echo "### demo-cycle — 2026-01-01" > "$BATS_TEST_TMPDIR/entry.md"
  run "$CTL" knowledge add "$BATS_TEST_TMPDIR/entry.md"
  [ "$status" -eq 0 ]
  [ -f "$DEVFLOW_KNOWLEDGE_FILE" ]
  grep -q "^## Cycle History" "$DEVFLOW_KNOWLEDGE_FILE"
  grep -q "demo-cycle" "$DEVFLOW_KNOWLEDGE_FILE"
}

@test "knowledge list: counts entries correctly with no double-zero bug" {
  setup_knowledge
  echo "# KB" > "$DEVFLOW_KNOWLEDGE_FILE"
  run "$CTL" knowledge list
  [ "$status" -eq 0 ]
  [[ "$output" == *"Entries: 0"* ]]
  [[ "$output" != *$'Entries: 0\n0'* ]]
}

write_topics_kb() {
  cat > "$DEVFLOW_KNOWLEDGE_FILE" << 'EOF'
# DevFlow Knowledge Base

## By Topic

### Testing
- Use a fake clock.
#### Fixtures
- Seed per test.

### Security
- Validate at the boundary.

## Cycle History

### testing-slug — 2026-01-01
- cycle noise
EOF
}

@test "knowledge query: prints one By Topic section (with its subsections), case-insensitive" {
  setup_knowledge
  write_topics_kb
  run "$CTL" knowledge query --topic testing
  [ "$status" -eq 0 ]
  [[ "$output" == *"Use a fake clock."* ]]
  [[ "$output" == *"Seed per test."* ]]
  [[ "$output" != *"Validate at the boundary"* ]]
  [[ "$output" != *"cycle noise"* ]]
}

@test "knowledge query: an unknown topic lists the topics that exist; bad usage exits 2" {
  setup_knowledge
  write_topics_kb
  run "$CTL" knowledge query --topic performance
  [ "$status" -eq 0 ]
  [[ "$output" == *"No 'performance' topic"* ]]
  [[ "$output" == *"  - Security"* ]]
  run "$CTL" knowledge query
  [ "$status" -eq 2 ]
}

@test "knowledge list: says how to create a missing standards profile" {
  setup_knowledge
  echo "# KB" > "$DEVFLOW_KNOWLEDGE_FILE"
  run "$CTL" knowledge list
  [ "$status" -eq 0 ]
  [[ "$output" == *"Standards profile: not found"* ]]
  [[ "$output" == *"/devflow-templates standards-profile"* ]]
}

@test "knowledge list: summarizes an existing standards profile (data rows and last update)" {
  setup_knowledge
  echo "# KB" > "$DEVFLOW_KNOWLEDGE_FILE"
  cat > "$DEVFLOW_STANDARDS_PROFILE" << 'EOF'
# Standards Profile — demo
**Generated:** 2026-09-01 · **Last updated:** 2026-09-16 (demo-cycle)

| Responsibility | Location | Example |
|---|---|---|
| Business rules | src/domain | `src/domain/order.ts` |
| Data access | src/repositories | `src/repositories/orders.ts` |

| Need | Use | Avoid | Example |
|---|---|---|---|
| Cancellation | AbortController | ignoring stale results | `src/api/client.ts` |
EOF
  run "$CTL" knowledge list
  [ "$status" -eq 0 ]
  [[ "$output" == *"Rows: 3 · Last updated: 2026-09-16"* ]]
}

@test "knowledge list: reports the profile even when learnings.md is missing" {
  setup_knowledge
  printf '| A | B |\n|---|---|\n| x | y |\n' > "$DEVFLOW_STANDARDS_PROFILE"
  run "$CTL" knowledge list
  [ "$status" -eq 0 ]
  [[ "$output" == *"Knowledge base not found"* ]]
  [[ "$output" == *"Rows: 1 · Last updated: unknown"* ]]
}

@test "knowledge add: fails when the entry file does not exist" {
  setup_knowledge
  run "$CTL" knowledge add "$BATS_TEST_TMPDIR/missing.md"
  [ "$status" -eq 2 ]
  [[ "$output" == *"file not found"* ]]
}

# ── Sessions listing (F22) ───────────────────────────────────────────────────────

@test "sessions: reports no sessions found on an empty root" {
  run "$CTL" sessions
  [ "$status" -eq 0 ]
  [[ "$output" == *"No sessions found"* ]] || [[ "$output" == *"No active sessions found"* ]]
}

@test "sessions: lists an active session with phase, mode, and lock state" {
  "$CTL" init --mode feature --slug se1 >/dev/null
  run "$CTL" sessions
  [ "$status" -eq 0 ]
  [[ "$output" == *"se1"* ]]
  [[ "$output" == *"locked by Feature Agent"* ]]
}

@test "sessions: an unlocked session is reported as unlocked" {
  "$CTL" init --mode feature --slug se2 >/dev/null
  "$CTL" lock release --slug se2 >/dev/null
  run "$CTL" sessions
  [ "$status" -eq 0 ]
  [[ "$output" == *"se2"* ]]
  [[ "$output" == *"unlocked"* ]]
}

@test "sessions: lists multiple concurrent sessions" {
  "$CTL" init --mode feature --slug se3 >/dev/null
  "$CTL" init --mode bugfix --slug se4 >/dev/null
  run "$CTL" sessions
  [ "$status" -eq 0 ]
  [[ "$output" == *"se3"* ]]
  [[ "$output" == *"se4"* ]]
}

# ── Multi-session disambiguation for more commands (F03) ────────────────────────

@test "config get: 2 sessions, exactly one actively locked, resolves without --slug" {
  "$CTL" init --mode feature --slug msa >/dev/null
  "$CTL" init --mode feature --slug msb >/dev/null
  "$CTL" lock release --slug msb >/dev/null
  run "$CTL" config get branch
  [ "$status" -eq 0 ]
}

@test "checkpoint set: 2 sessions both unlocked still requires --slug" {
  "$CTL" init --mode feature --slug msc >/dev/null
  "$CTL" init --mode feature --slug msd >/dev/null
  "$CTL" lock release --slug msc >/dev/null
  "$CTL" lock release --slug msd >/dev/null
  run "$CTL" checkpoint set pre-impl abc123
  [ "$status" -eq 2 ]
  [[ "$output" == *"--slug"* ]]
}

# ── Status and phase (F22, completes 17/17 subcommand coverage) ────────────────

@test "status: prints session summary with mode, phase, lock, and scope" {
  "$CTL" init --mode feature --slug st1 --scope "src/*" >/dev/null
  run "$CTL" status --slug st1
  [ "$status" -eq 0 ]
  [[ "$output" == *"Session:   st1"* ]]
  [[ "$output" == *"Mode:      feature"* ]]
  [[ "$output" == *"Lock:      Feature Agent"* ]]
  [[ "$output" == *"src/*"* ]]
}

@test "status: reports scope as not declared when none was set" {
  "$CTL" init --mode feature --slug st2 >/dev/null
  run "$CTL" status --slug st2
  [ "$status" -eq 0 ]
  [[ "$output" == *"Scope:     (not declared)"* ]]
}

@test "phase get/set: round-trips a numeric phase" {
  "$CTL" init --mode feature --slug ph1 >/dev/null
  run "$CTL" phase set 4 --slug ph1
  [ "$status" -eq 0 ]
  [[ "$output" == *"phase set to 4"* ]]
  run "$CTL" phase get --slug ph1
  [ "$output" = "4" ]
}

@test "phase set: rejects a non-numeric phase" {
  "$CTL" init --mode feature --slug ph2 >/dev/null
  run "$CTL" phase set implement --slug ph2
  [ "$status" -eq 2 ]
  [[ "$output" == *"numeric phase required"* ]]
}

# ── Metrics aggregation (F57) ────────────────────────────────────────────────

setup_metrics() { export DEVFLOW_AGGREGATE_FILE="$BATS_TEST_TMPDIR/_aggregate.md"; export DEVFLOW_ESCAPE_FILE="$BATS_TEST_TMPDIR/escapes.md"; }

write_full_metrics() {
  cat > "$BATS_TEST_TMPDIR/full-metrics.md" << 'EOF'
# DevFlow Metrics — demo-full

**Cycle started:** 2026-09-08T10:00:00Z
**Cycle completed:** 2026-09-08T11:30:00Z
**Feature:** demo-full
**Stack:** TypeScript · Express · Jest

## Timing

| Phase | Started | Completed | Duration (min) |
|-------|---------|-----------|:--------------:|
| Phase 1: Brainstormer | t | t | 5 |
| **TOTAL** | **t** | **t** | **90** |

## Iterations

| Loop | Phases | Count | Max |
|------|--------|:----:|:---:|
| Validation Gate → Brainstormer | 2 ↔ 1 | 0 | 2 |
| Implementer ↔ Reviewer | 5 ↔ 6 | 1 | 3 |

## Quality

| Metric | Value |
|--------|-------|
| BLOCK findings | 2 |
| Tests created | 12 |
| Tests passing (first run) | 11/12 (91%) |
EOF
}

write_standalone_metrics() {
  cat > "$BATS_TEST_TMPDIR/feat-metrics.md" << 'EOF'
# DevFlow Metrics — demo-feat (standalone: feature)

**Started:** 2026-09-08T12:00:00Z
**Completed:** 2026-09-08T12:20:00Z
**Agent:** Feature Agent
**Stack:** TypeScript · Express · Jest

## Quality

| Metric | Value |
|--------|-------|
| Files created | 2 |
| Tests created | 4 |
| BLOCK findings (Reviewer) | 0 |
| Reviewer iterations | 1 |
EOF
}

@test "metrics aggregate: creates _aggregate.md with header and first row" {
  setup_metrics
  write_full_metrics
  run "$CTL" metrics aggregate "$BATS_TEST_TMPDIR/full-metrics.md"
  [ "$status" -eq 0 ]
  [ -f "$DEVFLOW_AGGREGATE_FILE" ]
  grep -q "| 1 | 2026-09-08 | full | demo-full | 90 | 12 | 2 | 91% | 1 |" "$DEVFLOW_AGGREGATE_FILE"
}

@test "metrics aggregate: standalone format uses BLOCK findings (Reviewer) and Reviewer iterations" {
  setup_metrics
  write_standalone_metrics
  run "$CTL" metrics aggregate "$BATS_TEST_TMPDIR/feat-metrics.md"
  [ "$status" -eq 0 ]
  grep -q "| 1 | 2026-09-08 | feature | demo-feat | — | 4 | 0 | — | 1 |" "$DEVFLOW_AGGREGATE_FILE"
}

@test "metrics aggregate: a second run inserts a second row without splitting the table" {
  setup_metrics
  write_full_metrics
  write_standalone_metrics
  "$CTL" metrics aggregate "$BATS_TEST_TMPDIR/full-metrics.md" >/dev/null
  run "$CTL" metrics aggregate "$BATS_TEST_TMPDIR/feat-metrics.md"
  [ "$status" -eq 0 ]
  grep -q "| 1 | " "$DEVFLOW_AGGREGATE_FILE"
  grep -q "| 2 | " "$DEVFLOW_AGGREGATE_FILE"
  # The two data rows must be contiguous -- no blank line between them.
  local row1_line row2_line
  row1_line="$(grep -n '^| 1 |' "$DEVFLOW_AGGREGATE_FILE" | cut -d: -f1)"
  row2_line="$(grep -n '^| 2 |' "$DEVFLOW_AGGREGATE_FILE" | cut -d: -f1)"
  [ "$row2_line" -eq "$((row1_line + 1))" ]
}

@test "metrics aggregate: recomputes Avg. BLOCKs per cycle across all rows" {
  setup_metrics
  write_full_metrics
  write_standalone_metrics
  "$CTL" metrics aggregate "$BATS_TEST_TMPDIR/full-metrics.md" >/dev/null
  run "$CTL" metrics aggregate "$BATS_TEST_TMPDIR/feat-metrics.md"
  [ "$status" -eq 0 ]
  # -F, not -q alone: in a BRE the '.' is a wildcard, so "1.0" happily matches
  # "1,0" and the assertion silently stops testing the decimal separator. That
  # is how the locale bug (awk's %.1f emitting a comma under a non-C
  # LC_NUMERIC) reached main with this test green. Fixed-string matching is
  # what makes the CI locale matrix able to catch a regression here.
  grep -qF "Avg. BLOCKs per cycle | 1.0" "$DEVFLOW_AGGREGATE_FILE"
  grep -qF "Total cycles completed | 2" "$DEVFLOW_AGGREGATE_FILE"
}

@test "metrics aggregate: averages use a period decimal separator regardless of locale" {
  setup_metrics
  write_full_metrics
  write_standalone_metrics
  "$CTL" metrics aggregate "$BATS_TEST_TMPDIR/full-metrics.md" >/dev/null
  LC_ALL=es_ES.UTF-8 LC_NUMERIC=es_ES.UTF-8 run "$CTL" metrics aggregate "$BATS_TEST_TMPDIR/feat-metrics.md"
  [ "$status" -eq 0 ]
  # Explicitly hostile locale: mawk's printf "%.1f" writes "1,0" here unless the
  # call sites pin LC_NUMERIC=C. Asserting the absence of a comma states the
  # invariant directly instead of relying on a pattern that happens to match.
  ! grep -qE '^\| Avg\..*[0-9],[0-9]' "$DEVFLOW_AGGREGATE_FILE"
  grep -qF "Avg. BLOCKs per cycle | 1.0" "$DEVFLOW_AGGREGATE_FILE"
}

@test "metrics aggregate: preserves a manually-edited BLOCK category across recalculation" {
  setup_metrics
  write_full_metrics
  "$CTL" metrics aggregate "$BATS_TEST_TMPDIR/full-metrics.md" >/dev/null
  sed -i 's/Most frequent BLOCK category | .*/Most frequent BLOCK category | Missing validation |/' "$DEVFLOW_AGGREGATE_FILE"
  write_standalone_metrics
  run "$CTL" metrics aggregate "$BATS_TEST_TMPDIR/feat-metrics.md"
  [ "$status" -eq 0 ]
  grep -q "Most frequent BLOCK category | Missing validation" "$DEVFLOW_AGGREGATE_FILE"
}

@test "metrics aggregate: fails clearly when the metrics file is missing" {
  setup_metrics
  run "$CTL" metrics aggregate "$BATS_TEST_TMPDIR/nonexistent.md"
  [ "$status" -eq 2 ]
  [[ "$output" == *"file not found"* ]]
}

@test "metrics aggregate: requires a file argument" {
  setup_metrics
  run "$CTL" metrics aggregate
  [ "$status" -eq 2 ]
  [[ "$output" == *"usage: devflow-ctl metrics aggregate"* ]]
}

@test "metrics aggregate: escape rate is n/a with no escapes.md" {
  setup_metrics
  write_full_metrics
  run "$CTL" metrics aggregate "$BATS_TEST_TMPDIR/full-metrics.md"
  [ "$status" -eq 0 ]
  grep -qF "Escape rate (cycles with a post-approval defect) | n/a — no escapes recorded yet" "$DEVFLOW_AGGREGATE_FILE"
}

@test "metrics aggregate: escape rate counts only cycles with a matching slug" {
  setup_metrics
  write_full_metrics
  write_standalone_metrics
  "$CTL" escape add --class logic --layer implementer --ref r --note n --slug demo-full >/dev/null
  "$CTL" metrics aggregate "$BATS_TEST_TMPDIR/full-metrics.md"
  run "$CTL" metrics aggregate "$BATS_TEST_TMPDIR/feat-metrics.md"
  [ "$status" -eq 0 ]
  grep -qF "Escape rate (cycles with a post-approval defect) | 50% (1/2 cycles)" "$DEVFLOW_AGGREGATE_FILE"
}

@test "metrics aggregate: escape rate is stable under a hostile locale" {
  setup_metrics
  write_full_metrics
  "$CTL" escape add --class logic --layer implementer --ref r --note n --slug demo-full >/dev/null
  run bash -c "LC_ALL=es_ES.UTF-8 '$CTL' metrics aggregate '$BATS_TEST_TMPDIR/full-metrics.md'"
  [ "$status" -eq 0 ]
  grep -qF "Escape rate (cycles with a post-approval defect) | 100% (1/1 cycles)" "$DEVFLOW_AGGREGATE_FILE"
  ! grep -q "100," "$DEVFLOW_AGGREGATE_FILE"
}

# ── Traceability coverage (F58) ──────────────────────────────────────────────

write_traceability_partial() {
  cat > "$BATS_TEST_TMPDIR/trace-partial.md" << 'EOF'
## Requirement → Task → Test → Implementation

| # | Source | Requirement | Task | Test File | Test Scenario | Impl File | Status |
|---|--------|-------------|------|-----------|---------------|-----------|--------|
| R1 | DoD | Users can buy tickets | Task 1 | `t1.ts` | happy path | `s1.ts` | ✅ DONE |
| R2 | DoD | No overselling | Task 2 | `t2.ts` | race condition | `s2.ts` | ✅ DONE |
| R3 | Edge Case | Zero stock | Task 3 | `t3.ts` | zero stock | `s3.ts` | ⬜ PENDING |
| R4 | Risk | Payment failure | Task 4 | `t4.ts` | payment declined | `s4.ts` | 🟡 IN PROGRESS |
EOF
}

write_traceability_full() {
  cat > "$BATS_TEST_TMPDIR/trace-full.md" << 'EOF'
## Requirement → Task → Test → Implementation

| # | Source | Requirement | Task | Test File | Test Scenario | Impl File | Status |
|---|--------|-------------|------|-----------|---------------|-----------|--------|
| R1 | DoD | Users can buy tickets | Task 1 | `t1.ts` | happy path | `s1.ts` | ✅ DONE |
| R2 | Edge Case | Zero stock | Task 3 | `t3.ts` | zero stock | `s3.ts` | ✅ DONE |
EOF
}

@test "traceability check: exits 1 and lists uncovered requirements when <100%" {
  write_traceability_partial
  run "$CTL" traceability check "$BATS_TEST_TMPDIR/trace-partial.md"
  [ "$status" -eq 1 ]
  [[ "$output" == *"50%"* ]]
  [[ "$output" == *"R3 — Zero stock"* ]]
  [[ "$output" == *"R4 — Payment failure"* ]]
}

@test "traceability check: reports per-Source coverage breakdown" {
  write_traceability_partial
  run "$CTL" traceability check "$BATS_TEST_TMPDIR/trace-partial.md"
  [[ "$output" == *"DoD"*"100%"* ]]
  [[ "$output" == *"Edge Case"*"0%"* ]]
}

@test "traceability check: exits 0 at 100% coverage" {
  write_traceability_full
  run "$CTL" traceability check "$BATS_TEST_TMPDIR/trace-full.md"
  [ "$status" -eq 0 ]
  [[ "$output" == *"100%"* ]]
}

@test "traceability check: fails clearly when no requirement rows are found" {
  echo "# empty" > "$BATS_TEST_TMPDIR/trace-empty.md"
  run "$CTL" traceability check "$BATS_TEST_TMPDIR/trace-empty.md"
  [ "$status" -eq 1 ]
  [[ "$output" == *"no requirement rows found"* ]]
}

@test "traceability check: fails clearly when the file is missing" {
  run "$CTL" traceability check "$BATS_TEST_TMPDIR/nonexistent.md"
  [ "$status" -eq 2 ]
  [[ "$output" == *"file not found"* ]]
}

# ── Plan concurrency-task check (F59) ────────────────────────────────────────

write_valid_plan() {
  local file="$1" extra_task="${2:-}"
  cat > "$file" << EOF
## Digest
## File Map
## Feature-Level Scenarios
N/A — stateless (spec)
### Task 1: implement purchase
**Standards constraints:** `concurrency.md §2` — decrement stock with a conditional update
$extra_task
## Self-Review
EOF
}

write_spec_with_strategy() {
  cat > "$BATS_TEST_TMPDIR/spec-real.md" << 'EOF'
## Concurrency Strategy

Use a conditional UPDATE on the tickets table to decrement stock atomically.

## Test Architecture
EOF
}

write_spec_na() {
  cat > "$BATS_TEST_TMPDIR/spec-na.md" << 'EOF'
## Concurrency Strategy

N/A — no concurrency-sensitive invariant

## Test Architecture
EOF
}

@test "artifacts check plan --spec: fails when spec declares a strategy but plan has no concurrency test" {
  write_spec_with_strategy
  write_valid_plan "$BATS_TEST_TMPDIR/plan.md"
  run "$CTL" artifacts check plan "$BATS_TEST_TMPDIR/plan.md" --spec "$BATS_TEST_TMPDIR/spec-real.md"
  [ "$status" -eq 1 ]
  [[ "$output" == *"no task with concurrency-test vocabulary"* ]]
}

@test "artifacts check plan --spec: passes when the plan has a concurrency-test task" {
  write_spec_with_strategy
  write_valid_plan "$BATS_TEST_TMPDIR/plan.md" "### Task 2: concurrency test — simultaneous purchase requests
**Standards constraints:** \`testing.md §1\` — real concurrency test"
  run "$CTL" artifacts check plan "$BATS_TEST_TMPDIR/plan.md" --spec "$BATS_TEST_TMPDIR/spec-real.md"
  [ "$status" -eq 0 ]
}

@test "artifacts check plan --spec: N/A strategy requires nothing" {
  write_spec_na
  write_valid_plan "$BATS_TEST_TMPDIR/plan.md"
  run "$CTL" artifacts check plan "$BATS_TEST_TMPDIR/plan.md" --spec "$BATS_TEST_TMPDIR/spec-na.md"
  [ "$status" -eq 0 ]
}

@test "artifacts check plan: without --spec, behaves exactly as before (no concurrency check)" {
  write_valid_plan "$BATS_TEST_TMPDIR/plan.md"
  run "$CTL" artifacts check plan "$BATS_TEST_TMPDIR/plan.md"
  [ "$status" -eq 0 ]
}

# ── Artifacts check — behavior scenarios (F73, F91) ───────────────────────────

write_spec_sections() { # write_spec_sections <file> <matrix-body>
  cat > "$1" << EOF
## Spec Digest
## Context
## Design Fit
**Verdict:** fits
## Architecture
## Domain Glossary
N/A — no new domain terms
## Data Structures
## Reusability Decisions
### State & Interaction Matrix
$2
### Standards Applied
| Standard | Why it applies | Decisions | Where |
|---|---|---|---|
| design-principles.md | code changes | single owner per rule | Design Decisions |
### Test Architecture
## Risk Assessment
## Design Decisions
## Constraints
EOF
}

MATRIX_ROWS='| # | Unit | State (before) | Event | Expected result | Source |
|---|------|----------------|-------|-----------------|--------|
| M1 | panel | A loaded | select B while A loads | only B shown | DoD 1 |'

write_plan_scenarios() { # write_plan_scenarios <file> <scenarios-body>
  cat > "$1" << EOF
## Plan Digest
## File Map
## Feature-Level Scenarios
$2
### Task 1: panel
**Standards constraints:** `ui-design.md §6` — loading and error states
## Self-Review Checklist
EOF
}

SCENARIO_ROWS='| # | Given | When | Then | Matrix row | Task | Test file |
|---|-------|------|------|------------|------|-----------|
| S1 | A loaded | select B while A loads | only B shown | M1 | Task 1 | panel.test.js |'

@test "artifacts check spec: matrix with rows passes" {
  write_spec_sections "$BATS_TEST_TMPDIR/spec.md" "$MATRIX_ROWS"
  run "$CTL" artifacts check spec "$BATS_TEST_TMPDIR/spec.md"
  [ "$status" -eq 0 ]
}

@test "artifacts check spec: explicit N/A — stateless passes" {
  write_spec_sections "$BATS_TEST_TMPDIR/spec.md" "N/A — stateless: pure formatting helper"
  run "$CTL" artifacts check spec "$BATS_TEST_TMPDIR/spec.md"
  [ "$status" -eq 0 ]
}

@test "artifacts check spec: missing State & Interaction Matrix fails" {
  printf '## Spec Digest\n## Context\n## Architecture\n## Data Structures\n## Reusability\n## Test Architecture\n## Risk\n## Design Decisions\n## Constraints\n' > "$BATS_TEST_TMPDIR/spec.md"
  run "$CTL" artifacts check spec "$BATS_TEST_TMPDIR/spec.md"
  [ "$status" -eq 1 ]
  [[ "$output" == *"State & Interaction Matrix"* ]]
}

@test "artifacts check spec: a matrix heading with only the table header fails" {
  write_spec_sections "$BATS_TEST_TMPDIR/spec.md" '| # | Unit | State (before) | Event | Expected result | Source |
|---|------|----------------|-------|-----------------|--------|'
  run "$CTL" artifacts check spec "$BATS_TEST_TMPDIR/spec.md"
  [ "$status" -eq 1 ]
  [[ "$output" == *"neither table rows nor an explicit 'N/A — stateless'"* ]]
}

@test "artifacts check plan: missing Feature-Level Scenarios fails" {
  printf '## Plan Digest\n## File Map\n### Task 1: x\n## Self-Review\n' > "$BATS_TEST_TMPDIR/plan.md"
  run "$CTL" artifacts check plan "$BATS_TEST_TMPDIR/plan.md"
  [ "$status" -eq 1 ]
  [[ "$output" == *"Feature-Level Scenarios"* ]]
}

@test "artifacts check plan --spec: real matrix requires scenario rows" {
  write_spec_sections "$BATS_TEST_TMPDIR/spec.md" "$MATRIX_ROWS"
  write_plan_scenarios "$BATS_TEST_TMPDIR/plan.md" "N/A — stateless (spec)"
  run "$CTL" artifacts check plan "$BATS_TEST_TMPDIR/plan.md" --spec "$BATS_TEST_TMPDIR/spec.md"
  [ "$status" -eq 1 ]
  [[ "$output" == *"spec declares a State & Interaction Matrix but the plan has no Feature-Level Scenarios rows"* ]]
}

@test "artifacts check plan --spec: real matrix with scenario rows passes" {
  write_spec_sections "$BATS_TEST_TMPDIR/spec.md" "$MATRIX_ROWS"
  write_plan_scenarios "$BATS_TEST_TMPDIR/plan.md" "$SCENARIO_ROWS"
  run "$CTL" artifacts check plan "$BATS_TEST_TMPDIR/plan.md" --spec "$BATS_TEST_TMPDIR/spec.md"
  [ "$status" -eq 0 ]
}

@test "artifacts check plan --spec: N/A matrix accepts N/A scenarios" {
  write_spec_sections "$BATS_TEST_TMPDIR/spec.md" "N/A — stateless: no state"
  write_plan_scenarios "$BATS_TEST_TMPDIR/plan.md" "N/A — stateless (spec)"
  run "$CTL" artifacts check plan "$BATS_TEST_TMPDIR/plan.md" --spec "$BATS_TEST_TMPDIR/spec.md"
  [ "$status" -eq 0 ]
}

@test "artifacts check plan --spec: a spec that predates the matrix does not require scenario rows" {
  printf '## Concurrency Strategy\nN/A\n' > "$BATS_TEST_TMPDIR/old-spec.md"
  write_plan_scenarios "$BATS_TEST_TMPDIR/plan.md" "N/A — stateless (spec)"
  run "$CTL" artifacts check plan "$BATS_TEST_TMPDIR/plan.md" --spec "$BATS_TEST_TMPDIR/old-spec.md"
  [ "$status" -eq 0 ]
}

# ── Artifacts check — standards reach the plan (F80) ──────────────────────────

@test "artifacts check spec: Standards Applied without rows fails" {
  cat > "$BATS_TEST_TMPDIR/spec.md" << 'EOF'
## Spec Digest
## Context
## Design Fit
**Verdict:** fits
## Architecture
## Domain Glossary
N/A — no new domain terms
## Data Structures
## Reusability Decisions
### State & Interaction Matrix
N/A — stateless: helper
### Standards Applied
| Standard | Why it applies | Decisions | Where |
|---|---|---|---|
### Test Architecture
## Risk Assessment
## Design Decisions
## Constraints
EOF
  run "$CTL" artifacts check spec "$BATS_TEST_TMPDIR/spec.md"
  [ "$status" -eq 1 ]
  [[ "$output" == *"'Standards Applied' has no rows"* ]]
}

@test "artifacts check plan: a task without Standards constraints fails and is named" {
  cat > "$BATS_TEST_TMPDIR/plan.md" << 'EOF'
## Plan Digest
## File Map
## Feature-Level Scenarios
N/A — stateless (spec)
### Task 1: add endpoint
**Standards constraints:** `rest-api.md §3` — 404 for an unknown id
#### 🧪 Tests for this Task
### Task 2: wire client
**Goal:** call the endpoint
#### 🧪 Tests for this Task
## Self-Review Checklist
EOF
  run "$CTL" artifacts check plan "$BATS_TEST_TMPDIR/plan.md"
  [ "$status" -eq 1 ]
  [[ "$output" == *"Task 2: wire client"* ]]
  [[ "$output" != *"Task 1: add endpoint"* ]]
}

@test "artifacts check plan: an empty Standards constraints line fails" {
  cat > "$BATS_TEST_TMPDIR/plan.md" << 'EOF'
## Plan Digest
## File Map
## Feature-Level Scenarios
N/A — stateless (spec)
### Task 1: add endpoint
**Standards constraints:**
## Self-Review Checklist
EOF
  run "$CTL" artifacts check plan "$BATS_TEST_TMPDIR/plan.md"
  [ "$status" -eq 1 ]
  [[ "$output" == *"Task 1: add endpoint"* ]]
}

@test "artifacts check plan: N/A standards constraints for a non-code task passes" {
  cat > "$BATS_TEST_TMPDIR/plan.md" << 'EOF'
## Plan Digest
## File Map
## Feature-Level Scenarios
N/A — stateless (spec)
### Task 1: update README
**Standards constraints:** N/A — documentation only, no code or tests change
## Self-Review Checklist
EOF
  run "$CTL" artifacts check plan "$BATS_TEST_TMPDIR/plan.md"
  [ "$status" -eq 0 ]
}

# ── Escape analysis (F92) ─────────────────────────────────────────────────────

setup_escape() { export DEVFLOW_ESCAPE_FILE="$BATS_TEST_TMPDIR/escapes.md"; }

@test "escape add: creates the file with header + table and records a row" {
  setup_escape
  run "$CTL" escape add --class state-transitions --layer plan-tests --ref "PR#42" --note "Tab loaded stale data" --slug demo-cycle
  [ "$status" -eq 0 ]
  [ -f "$DEVFLOW_ESCAPE_FILE" ]
  grep -q "^# Escape Analysis" "$DEVFLOW_ESCAPE_FILE"
  grep -q "| E1 | state-transitions | plan-tests | PR#42 | Tab loaded stale data | demo-cycle |" "$DEVFLOW_ESCAPE_FILE"
}

@test "escape add: ids increment across calls" {
  setup_escape
  "$CTL" escape add --class logic --layer implementer --ref r1 --note n1 >/dev/null
  run "$CTL" escape add --class logic --layer implementer --ref r2 --note n2
  [ "$status" -eq 0 ]
  grep -q "^| E2 |" "$DEVFLOW_ESCAPE_FILE"
}

@test "escape add: --slug defaults to 'unknown' outside a session" {
  setup_escape
  run "$CTL" escape add --class logic --layer implementer --ref r --note n
  [ "$status" -eq 0 ]
  grep -q "| unknown |" "$DEVFLOW_ESCAPE_FILE"
}

@test "escape add: rejects an invalid class" {
  setup_escape
  run "$CTL" escape add --class bogus --layer implementer --ref r --note n
  [ "$status" -eq 2 ]
  [[ "$output" == *"--class must be one of"* ]]
}

@test "escape add: rejects an invalid layer" {
  setup_escape
  run "$CTL" escape add --class logic --layer bogus --ref r --note n
  [ "$status" -eq 2 ]
  [[ "$output" == *"--layer must be one of"* ]]
}

@test "escape add: accepts a reviewer:<dimension> layer" {
  setup_escape
  run "$CTL" escape add --class caller-contract --layer "reviewer:correctness-behavior" --ref r --note n
  [ "$status" -eq 0 ]
  grep -q "reviewer:correctness-behavior" "$DEVFLOW_ESCAPE_FILE"
}

@test "escape add: rejects a missing required option" {
  setup_escape
  run "$CTL" escape add --class logic --layer implementer --note n
  [ "$status" -eq 2 ]
  [[ "$output" == *"usage: devflow-ctl escape add"* ]]
}

@test "escape list: reports 'not found' when no escapes recorded yet" {
  setup_escape
  run "$CTL" escape list
  [ "$status" -eq 0 ]
  [[ "$output" == *"No escape analysis found"* ]]
}

@test "escape list: --layer filters to matching rows only" {
  setup_escape
  "$CTL" escape add --class logic --layer implementer --ref r1 --note n1 >/dev/null
  "$CTL" escape add --class logic --layer verifier --ref r2 --note n2 >/dev/null
  run "$CTL" escape list --layer verifier
  [ "$status" -eq 0 ]
  [[ "$output" == *"r2"* ]]
  [[ "$output" != *"r1"* ]]
}

@test "escape report: counts by layer and class, and matches under a hostile locale" {
  setup_escape
  "$CTL" escape add --class state-transitions --layer plan-tests --ref r1 --note n1 >/dev/null
  "$CTL" escape add --class side-effects --layer implementer --ref r2 --note n2 >/dev/null
  "$CTL" escape add --class standard-design --layer standard-missing --ref r3 --note n3 >/dev/null
  run "$CTL" escape report
  [ "$status" -eq 0 ]
  [[ "$output" == *"Total escapes: 3"* ]]
  [[ "$output" == *"plan-tests"*"1"* ]]
  # F63 precedent: LC_NUMERIC/LC_ALL must not introduce a locale-formatted number.
  run bash -c "LC_ALL=es_ES.UTF-8 '$CTL' escape report"
  [ "$status" -eq 0 ]
  [[ "$output" == *"Total escapes: 3"* ]]
  [[ "$output" != *","* ]]
}

@test "escape report: says 'not found' when there is nothing recorded" {
  setup_escape
  run "$CTL" escape report
  [ "$status" -eq 0 ]
  [[ "$output" == *"No escape analysis found"* ]]
}

# ── API contract before code (F110, F111) ────────────────────────────────────

write_api_spec() { # write_api_spec <file> <api-contract-body>
  cat > "$1" << EOF
## Spec Digest
## Context
## Design Fit
**Verdict:** fits
## Architecture
## Domain Glossary
N/A — no new domain terms
## Data Structures
## Reusability Decisions
### State & Interaction Matrix
N/A — stateless: request/response only
### Standards Applied
| Standard | Why it applies | Decisions | Where |
|---|---|---|---|
| rest-api.md | HTTP endpoints | status codes per outcome | API Contract |
### API Contract *(if backend/API feature)*
$2
### Test Architecture
## Risk Assessment
## Design Decisions
## Constraints
EOF
}

API_OK='#### POST /api/v1/orders
| Field | Value |
|-------|-------|
| Auth | Bearer (scope orders:write) |
| Request | {items: [{sku, qty}]} |
| Success | 201 → {id, status} |
| Errors | 400 malformed · 401 · 422 {error, fields[]} |

#### GET /api/v1/orders/{id}
| Field | Value |
|-------|-------|
| **Auth** | Bearer |
| **Success** | 200 → {id, status, items} |
| **Errors** | 404 not found |'

@test "artifacts check spec: a complete per-endpoint API Contract passes" {
  write_api_spec "$BATS_TEST_TMPDIR/spec.md" "$API_OK"
  run "$CTL" artifacts check spec "$BATS_TEST_TMPDIR/spec.md"
  [ "$status" -eq 0 ]
}

@test "artifacts check spec: an endpoint without Errors, Auth or a 2xx Success fails and is named" {
  write_api_spec "$BATS_TEST_TMPDIR/spec.md" '#### DELETE /api/v1/orders/{id}
| Field | Value |
|-------|-------|
| Success | 204 |

#### PATCH /api/v1/orders/{id}
| Field | Value |
|-------|-------|
| Auth | Bearer |
| Success | the updated order |
| Errors | 404 · 409 |'
  run "$CTL" artifacts check spec "$BATS_TEST_TMPDIR/spec.md"
  [ "$status" -eq 1 ]
  [[ "$output" == *"DELETE /api/v1/orders/{id}: Auth, Errors (with at least one 4xx status)"* ]]
  [[ "$output" == *"PATCH /api/v1/orders/{id}: Success (with a 2xx status)"* ]]
}

@test "artifacts check spec: a prose API Contract (older spec) is warned, not failed" {
  write_api_spec "$BATS_TEST_TMPDIR/spec.md" 'POST /orders creates an order; returns 201, or 422 on validation error.'
  run "$CTL" artifacts check spec "$BATS_TEST_TMPDIR/spec.md"
  [ "$status" -eq 0 ]
  [[ "$output" == *"WARN"*"prose format"* ]]
}

@test "artifacts check spec: an N/A or absent API Contract requires nothing" {
  write_api_spec "$BATS_TEST_TMPDIR/spec.md" "N/A — CLI only, no HTTP endpoints"
  run "$CTL" artifacts check spec "$BATS_TEST_TMPDIR/spec.md"
  [ "$status" -eq 0 ]
  [[ "$output" != *"WARN"* ]]
}

@test "artifacts check plan --spec: every contracted endpoint must be named by the plan, with its method" {
  write_api_spec "$BATS_TEST_TMPDIR/spec.md" "$API_OK"
  write_valid_plan "$BATS_TEST_TMPDIR/plan.md" "### Task 2: POST /api/v1/orders — contract tests first (rest-api.md §17)
**Standards constraints:** \`rest-api.md §3\` — 201 on create"
  run "$CTL" artifacts check plan "$BATS_TEST_TMPDIR/plan.md" --spec "$BATS_TEST_TMPDIR/spec.md"
  [ "$status" -eq 1 ]
  [[ "$output" == *"no task names: GET /api/v1/orders/{id}"* ]]
  write_valid_plan "$BATS_TEST_TMPDIR/plan.md" "### Task 2: POST /api/v1/orders and GET /api/v1/orders/{id} contract tests
**Standards constraints:** \`rest-api.md §3\` — 201 on create, 404 when missing"
  run "$CTL" artifacts check plan "$BATS_TEST_TMPDIR/plan.md" --spec "$BATS_TEST_TMPDIR/spec.md"
  [ "$status" -eq 0 ]
}

@test "artifacts check plan --spec: a path named with the wrong method does not count" {
  write_api_spec "$BATS_TEST_TMPDIR/spec.md" '#### PUT /api/v1/orders/{id}
| Field | Value |
|---|---|
| Auth | Bearer |
| Success | 200 |
| Errors | 404 |'
  write_valid_plan "$BATS_TEST_TMPDIR/plan.md" "### Task 2: GET /api/v1/orders/{id}
**Standards constraints:** \`rest-api.md §3\` — 200"
  run "$CTL" artifacts check plan "$BATS_TEST_TMPDIR/plan.md" --spec "$BATS_TEST_TMPDIR/spec.md"
  [ "$status" -eq 1 ]
}

# ── External review intake: recurrence becomes a rule candidate (F112) ────────

@test "escape report: a class / layer seen 3 times is listed as a project rule candidate" {
  setup_escape
  for i in 1 2 3; do "$CTL" escape add --class data-limits --layer reviewer:correctness --ref "PR#$i" --note "missing edge validation $i" >/dev/null; done
  "$CTL" escape add --class data-limits --layer implementer --ref r4 --note n4 >/dev/null
  "$CTL" escape add --class logic --layer implementer --ref r5 --note n5 >/dev/null
  run "$CTL" escape report
  [ "$status" -eq 0 ]
  [[ "$output" == *"Recurring in this project"* ]]
  [[ "$output" == *"data-limits / reviewer:correctness"*"3"* ]]
  [[ "$output" != *"data-limits / implementer"* ]]
  [[ "$output" != *"logic / implementer"* ]]
}

@test "escape report: below the threshold there is no recurring section; the threshold is configurable" {
  setup_escape
  for i in 1 2; do "$CTL" escape add --class logic --layer spec --ref "r$i" --note "n$i" >/dev/null; done
  run "$CTL" escape report
  [[ "$output" != *"Recurring in this project"* ]]
  DEVFLOW_ESCAPE_RULE_MIN=2 run "$CTL" escape report
  [[ "$output" == *"logic / spec"*"2"* ]]
  DEVFLOW_ESCAPE_RULE_MIN=x run "$CTL" escape report
  [ "$status" -eq 2 ]
}


# ── Learnings: classified lessons, local archive (F120) ──────────────────────

write_marked_kb() {
  cat > "$DEVFLOW_KNOWLEDGE_FILE" << 'EOF'
# KB

## By Topic

### Testing
- Assert every mapped field. → M0020

## Cycle History

### old-cycle — 2026-10-01
- An older lesson. (project)

### quote-pdf — 2026-10-20
- Print view clipped by the shell CSS. → M0022
- Dates follow the list's time zone. (project)
- Hot reload does not re-run startup. -> M0027
  - a sub-bullet needs no mark
#### 🔎 Found after review (PR #1)
- Sensitive field excused as deliberate. → E1 → M0024

## Notes
- unrelated
EOF
}

@test "artifacts check learnings: an entry whose every lesson is marked passes (→, ->, (project))" {
  setup_knowledge
  write_marked_kb
  run "$CTL" artifacts check learnings "$DEVFLOW_KNOWLEDGE_FILE" --slug quote-pdf
  [ "$status" -eq 0 ]
  [[ "$output" == *"every lesson is classified"* ]]
}

@test "artifacts check learnings: an unmarked lesson fails, is named, and logs friction" {
  setup_knowledge
  write_marked_kb
  sed -i 's/ (project)$//' "$DEVFLOW_KNOWLEDGE_FILE"
  run "$CTL" artifacts check learnings "$DEVFLOW_KNOWLEDGE_FILE" --slug quote-pdf
  [ "$status" -eq 1 ]
  [[ "$output" == *"Dates follow the list's time zone."* ]]
  [[ "$output" == *"1 lesson(s) in the 'quote-pdf' entry carry no mark"* ]]
  [[ "$output" != *"An older lesson"* ]]
  grep -q "artifact-incomplete" "$DEVFLOW_HOME/memory/friction.log"
}

@test "artifacts check learnings: missing By Topic, missing entry, or no --slug" {
  setup_knowledge
  write_marked_kb
  run "$CTL" artifacts check learnings "$DEVFLOW_KNOWLEDGE_FILE" --slug other
  [ "$status" -eq 1 ]
  [[ "$output" == *"no '### other"* ]]
  run "$CTL" artifacts check learnings "$DEVFLOW_KNOWLEDGE_FILE"
  [ "$status" -eq 2 ]
  sed -i 's/^## By Topic$/## Topics/' "$DEVFLOW_KNOWLEDGE_FILE"
  run "$CTL" artifacts check learnings "$DEVFLOW_KNOWLEDGE_FILE" --slug quote-pdf
  [ "$status" -eq 1 ]
  [[ "$output" == *"missing ## By Topic"* ]]
}

@test "artifacts check learnings: works under a hostile locale" {
  setup_knowledge
  write_marked_kb
  LC_ALL=es_ES.UTF-8 run "$CTL" artifacts check learnings "$DEVFLOW_KNOWLEDGE_FILE" --slug quote-pdf
  [ "$status" -eq 0 ]
}

@test "metrics aggregate: re-aggregating a cycle replaces its row instead of appending a duplicate" {
  setup_metrics
  write_full_metrics
  write_standalone_metrics
  run "$CTL" metrics aggregate "$BATS_TEST_TMPDIR/full-metrics.md"
  run "$CTL" metrics aggregate "$BATS_TEST_TMPDIR/feat-metrics.md"
  sed -i 's/| Tests created | 4 |/| Tests created | 6 |/' "$BATS_TEST_TMPDIR/feat-metrics.md"
  run "$CTL" metrics aggregate "$BATS_TEST_TMPDIR/feat-metrics.md"
  [ "$status" -eq 0 ]
  [[ "$output" == *"replaced row #2"* ]]
  [ "$(grep -c '| demo-feat |' "$DEVFLOW_AGGREGATE_FILE")" -eq 1 ]
  grep -q "| 2 | 2026-09-08 | feature | demo-feat | — | 6 | 0 | — | 1 |" "$DEVFLOW_AGGREGATE_FILE"
  [ "$(grep -c '^| [0-9]' "$DEVFLOW_AGGREGATE_FILE")" -eq 2 ]
}


# ── Knowledge store: learnings.md is a view of the local store (F120) ───────

write_legacy_kb() {
  cat > "$DEVFLOW_KNOWLEDGE_FILE" << 'EOF'
# Knowledge Base — Some Project

Intro line.

---

## Cycle: alpha-cycle — 2026-06-12

### ✅ Patterns
- Alpha pattern. (project)

---

## Cycle: beta-cycle — 2026-08-14

### ❌ Anti-patterns
- Beta anti-pattern. → M0001
EOF
}

setup_store() {
  setup_knowledge
  export DEVFLOW_PROJECT_ID=p-0000beef
  STORE="$DEVFLOW_HOME/memory/registry/projects/p-0000beef/knowledge"
}

@test "knowledge sync: a file in the old per-cycle layout is imported and rendered as a view" {
  setup_store
  write_legacy_kb
  run "$CTL" knowledge sync
  [ "$status" -eq 0 ]
  [[ "$output" == *"2 entries added"* ]]
  [ -f "$STORE/entries/alpha-cycle.md" ]
  grep -q "^#### ✅ Patterns" "$STORE/entries/alpha-cycle.md"
  ! grep -q "^---" "$STORE/entries/alpha-cycle.md"
  grep -q "^<!-- devflow:knowledge-view store=[0-9a-f]* rev=1 -->" "$DEVFLOW_KNOWLEDGE_FILE"
  grep -q "^## By Topic" "$DEVFLOW_KNOWLEDGE_FILE"
  grep -q "^### alpha-cycle — 2026-06-12" "$DEVFLOW_KNOWLEDGE_FILE"
  run "$CTL" artifacts check learnings "$DEVFLOW_KNOWLEDGE_FILE" --slug beta-cycle
  [ "$status" -eq 0 ]
}

@test "knowledge sync: a lost view is written again, identical, from the store" {
  setup_store
  write_legacy_kb
  run "$CTL" knowledge sync
  cp "$DEVFLOW_KNOWLEDGE_FILE" "$BATS_TEST_TMPDIR/before.md"
  rm "$DEVFLOW_KNOWLEDGE_FILE"
  run "$CTL" knowledge sync
  [ "$status" -eq 0 ]
  cmp "$DEVFLOW_KNOWLEDGE_FILE" "$BATS_TEST_TMPDIR/before.md"
  run "$CTL" knowledge sync
  [[ "$output" == *"up to date"* ]]
}

@test "knowledge sync: edits to a current view go into the store and bump the revision" {
  setup_store
  write_legacy_kb
  run "$CTL" knowledge sync
  sed -i 's/^- Alpha pattern. (project)$/- Alpha pattern, revised. (project)/' "$DEVFLOW_KNOWLEDGE_FILE"
  printf '\n### gamma-cycle — 2026-09-01\n- Gamma lesson. (project)\n' >> "$DEVFLOW_KNOWLEDGE_FILE"
  sed -i 's/^## By Topic$/## By Topic\n\n### Testing\n- Assert every field. → M0002/' "$DEVFLOW_KNOWLEDGE_FILE"
  run "$CTL" knowledge sync
  [ "$status" -eq 0 ]
  grep -q "Alpha pattern, revised." "$STORE/entries/alpha-cycle.md"
  [ -f "$STORE/entries/gamma-cycle.md" ]
  grep -q "^### Testing" "$STORE/topics.md"
  [ "$(cat "$STORE/rev")" -eq 2 ]
  grep -q "rev=2 -->" "$DEVFLOW_KNOWLEDGE_FILE"
}

@test "knowledge sync: a stale view never overwrites the store; its differences are kept aside" {
  setup_store
  write_legacy_kb
  run "$CTL" knowledge sync
  cp "$DEVFLOW_KNOWLEDGE_FILE" "$BATS_TEST_TMPDIR/old-branch.md"
  # The store moves on (another branch's close)...
  printf '\n### delta-cycle — 2026-09-02\n- Delta. (project)\n' >> "$DEVFLOW_KNOWLEDGE_FILE"
  run "$CTL" knowledge sync
  # ...then an old branch's view, edited, comes back.
  cp "$BATS_TEST_TMPDIR/old-branch.md" "$DEVFLOW_KNOWLEDGE_FILE"
  sed -i 's/^- Alpha pattern. (project)$/- Alpha rewritten on the old branch. (project)/' "$DEVFLOW_KNOWLEDGE_FILE"
  printf '\n### epsilon-cycle — 2026-09-03\n- Epsilon. (project)\n' >> "$DEVFLOW_KNOWLEDGE_FILE"
  run "$CTL" knowledge sync
  [ "$status" -eq 0 ]
  [[ "$output" == *"alpha-cycle"* ]]
  [[ "$output" == *".unsynced"* ]]
  grep -q "^- Alpha pattern. (project)" "$STORE/entries/alpha-cycle.md"
  [ -f "$STORE/entries/delta-cycle.md" ]
  [ -f "$STORE/entries/epsilon-cycle.md" ]
  grep -q "Alpha rewritten on the old branch." "$DEVFLOW_KNOWLEDGE_FILE.unsynced"
  grep -q "^### delta-cycle" "$DEVFLOW_KNOWLEDGE_FILE"
}

@test "knowledge sync: a view from another store only adds what this store lacks" {
  setup_store
  write_legacy_kb
  run "$CTL" knowledge sync
  sed -i 's/store=[0-9a-f]* rev=1/store=deadbeef rev=1/' "$DEVFLOW_KNOWLEDGE_FILE"
  printf '\n### zeta-cycle — 2026-09-04\n- Zeta. (project)\n' >> "$DEVFLOW_KNOWLEDGE_FILE"
  run "$CTL" knowledge sync
  [ "$status" -eq 0 ]
  [ -f "$STORE/entries/zeta-cycle.md" ]
  [ ! -f "$DEVFLOW_KNOWLEDGE_FILE.unsynced" ]
  ! grep -q "store=deadbeef" "$DEVFLOW_KNOWLEDGE_FILE"
}

@test "knowledge: query and list read the store when learnings.md is gone; init writes the view" {
  setup_store
  write_topics_kb
  run "$CTL" knowledge sync
  rm "$DEVFLOW_KNOWLEDGE_FILE"
  run "$CTL" knowledge query --topic testing
  [ "$status" -eq 0 ]
  [[ "$output" == *"Use a fake clock."* ]]
  rm -f "$DEVFLOW_KNOWLEDGE_FILE"
  run "$CTL" init --mode lifecycle --slug kn-init
  [ "$status" -eq 0 ]
  grep -q "Use a fake clock." "$DEVFLOW_KNOWLEDGE_FILE"
}

@test "knowledge sync: nothing to record writes no file; an unwritable store only warns" {
  setup_store
  run "$CTL" knowledge sync
  [ "$status" -eq 0 ]
  [ ! -f "$DEVFLOW_KNOWLEDGE_FILE" ]
  write_legacy_kb
  export DEVFLOW_PROJECT_ID=p-0000dead
  mkdir -p "$DEVFLOW_HOME/memory/registry/projects"
  touch "$DEVFLOW_HOME/memory/registry/projects/p-0000dead"
  run "$CTL" knowledge sync
  [ "$status" -eq 0 ]
  [[ "$output" == *"unavailable"* ]]
}

@test "knowledge sync: stable under a hostile locale" {
  setup_store
  write_legacy_kb
  LC_ALL=es_ES.UTF-8 run "$CTL" knowledge sync
  [ "$status" -eq 0 ]
  LC_ALL=es_ES.UTF-8 run "$CTL" knowledge sync
  [[ "$output" == *"up to date"* ]]
}


# ── Project store: escapes, backlog and standards profile are views too ──────

setup_ps() {
  setup_store
  export DEVFLOW_ESCAPE_FILE="$BATS_TEST_TMPDIR/escapes.md"
  export DEVFLOW_BACKLOG_FILE="$BATS_TEST_TMPDIR/deferred.md"
  FILES="$STORE/files"
}

@test "project store: an escape and a backlog entry survive losing their files" {
  setup_ps
  "$CTL" escape add --class logic --layer implementer --ref "PR#1" --note "inverted guard" --slug c1 >/dev/null
  "$CTL" backlog add src/a.ts "accepted risk" --slug c1 >/dev/null
  grep -q "inverted guard" "$FILES/escapes.md"
  grep -q "accepted risk" "$FILES/deferred.md"
  grep -q "^<!-- devflow:store-view store=" "$DEVFLOW_ESCAPE_FILE"
  rm "$DEVFLOW_ESCAPE_FILE" "$DEVFLOW_BACKLOG_FILE"
  run "$CTL" escape report
  [ "$status" -eq 0 ]
  [[ "$output" == *"Total escapes: 1"* ]]
  run "$CTL" backlog list
  [[ "$output" == *"accepted risk"* ]]
  run "$CTL" escape add --class logic --layer implementer --ref "PR#2" --note "second" --slug c1
  [[ "$output" == *"escape entry E2 recorded"* ]]
}

@test "project store: a ledger from another branch adds only its missing rows, renumbered when the id is taken" {
  setup_ps
  "$CTL" escape add --class logic --layer implementer --ref "PR#1" --note "on main" --slug c1 >/dev/null
  cat > "$DEVFLOW_ESCAPE_FILE" << 'EOF'
# Escape Analysis

| ID | Class | Layer | Ref | Note | Cycle | Date |
|----|-------|-------|-----|------|-------|------|
| E1 | partial-failure | reviewer:correctness-behavior | PR#9 | on the old branch | c0 | 2026-09-01T00:00:00Z |
EOF
  run "$CTL" escape list
  [ "$status" -eq 0 ]
  [[ "$output" == *"| E1 | logic |"*"on main"* ]]
  [[ "$output" == *"| E2 | partial-failure |"*"on the old branch"* ]]
  run "$CTL" escape list
  [ "$(grep -c '^| E[0-9]' <<< "$output")" -eq 2 ]
}

@test "project store: the first sync imports an existing ledger as is, ids kept" {
  setup_ps
  cat > "$DEVFLOW_ESCAPE_FILE" << 'EOF'
# Escape Analysis

| ID | Class | Layer | Ref | Note | Cycle | Date |
|----|-------|-------|-----|------|-------|------|
| E1 | logic | implementer | PR#1 | one | c1 | 2026-09-01T00:00:00Z |
| E2 | logic | implementer | PR#2 | two | c1 | 2026-09-01T00:00:00Z |
EOF
  run "$CTL" knowledge sync
  [ "$status" -eq 0 ]
  grep -q "^| E2 | logic | implementer | PR#2 | two" "$FILES/escapes.md"
}

@test "project store: the standards profile is a view; a stale copy is kept aside, never merged" {
  setup_ps
  printf '# Standards Profile\n\n**Last updated:** 2026-10-01\n\n| Concern | Lives in |\n|---|---|\n| auth | middleware |\n' > "$DEVFLOW_STANDARDS_PROFILE"
  run "$CTL" knowledge sync
  [ "$status" -eq 0 ]
  grep -q "| auth | middleware |" "$FILES/standards-profile.md"
  cp "$DEVFLOW_STANDARDS_PROFILE" "$BATS_TEST_TMPDIR/old.md"
  echo "| errors | handler |" >> "$DEVFLOW_STANDARDS_PROFILE"
  run "$CTL" knowledge sync
  grep -q "| errors | handler |" "$FILES/standards-profile.md"
  cp "$BATS_TEST_TMPDIR/old.md" "$DEVFLOW_STANDARDS_PROFILE"
  echo "| cache | repo |" >> "$DEVFLOW_STANDARDS_PROFILE"
  run "$CTL" knowledge sync
  [[ "$output" == *"unsynced"* ]]
  grep -q "| errors | handler |" "$FILES/standards-profile.md"
  ! grep -q "| cache | repo |" "$FILES/standards-profile.md"
  grep -q "| cache | repo |" "$DEVFLOW_STANDARDS_PROFILE.unsynced"
  rm "$DEVFLOW_STANDARDS_PROFILE"
  run "$CTL" knowledge list
  [[ "$output" == *"Standards profile: $DEVFLOW_STANDARDS_PROFILE"* ]]
}

@test "project store: escape rate in metrics aggregate reads the store when escapes.md is gone" {
  setup_ps
  setup_metrics
  export DEVFLOW_ESCAPE_FILE="$BATS_TEST_TMPDIR/escapes.md"
  write_full_metrics
  "$CTL" escape add --class logic --layer implementer --ref "PR#1" --note "x" --slug demo-full >/dev/null
  rm "$DEVFLOW_ESCAPE_FILE"
  run "$CTL" metrics aggregate "$BATS_TEST_TMPDIR/full-metrics.md"
  [ "$status" -eq 0 ]
  grep -q "Escape rate.*100% (1/1 cycles)" "$DEVFLOW_AGGREGATE_FILE"
}

# ── Artifacts check — design fit and domain glossary (F135, F136) ─────────────

# spec_fit <file> <design-fit-body> [<glossary-body>]
spec_fit() {
  write_spec_sections "$1" "$MATRIX_ROWS"
  local fit="$2" glossary="${3:-N/A — no new domain terms}"
  awk -v fit="$fit" -v glo="$glossary" '
    /^## Design Fit$/      { print; print fit; skip=1; next }
    /^## Domain Glossary$/ { print; print glo; skip=1; next }
    /^#/ { skip=0 }
    !skip { print }
  ' "$1" > "$1.tmp" && mv "$1.tmp" "$1"
}

@test "artifacts check spec: Design Fit and Domain Glossary are required sections" {
  write_spec_sections "$BATS_TEST_TMPDIR/spec.md" "$MATRIX_ROWS"
  grep -v -e '^## Design Fit' -e '^## Domain Glossary' "$BATS_TEST_TMPDIR/spec.md" > "$BATS_TEST_TMPDIR/s2.md"
  run "$CTL" artifacts check spec "$BATS_TEST_TMPDIR/s2.md"
  [ "$status" -eq 1 ]
  [[ "$output" == *"Design Fit"* ]]
  [[ "$output" == *"Domain Glossary"* ]]
}

@test "artifacts check spec: a single fits or needs-restructure verdict passes" {
  spec_fit "$BATS_TEST_TMPDIR/spec.md" "**Verdict:** fits"
  run "$CTL" artifacts check spec "$BATS_TEST_TMPDIR/spec.md"
  [ "$status" -eq 0 ]
  spec_fit "$BATS_TEST_TMPDIR/spec.md" "**Verdict:** needs-restructure — pricing rules are a chain of ifs"
  run "$CTL" artifacts check spec "$BATS_TEST_TMPDIR/spec.md"
  [ "$status" -eq 0 ]
}

@test "artifacts check spec: a missing, unfilled or ambiguous verdict fails" {
  spec_fit "$BATS_TEST_TMPDIR/spec.md" "The design is probably fine."
  run "$CTL" artifacts check spec "$BATS_TEST_TMPDIR/spec.md"
  [ "$status" -eq 1 ]
  [[ "$output" == *"exactly one verdict line"* ]]
  spec_fit "$BATS_TEST_TMPDIR/spec.md" "**Verdict:** fits | needs-restructure"
  run "$CTL" artifacts check spec "$BATS_TEST_TMPDIR/spec.md"
  [ "$status" -eq 1 ]
  [[ "$output" == *"exactly one verdict line"* ]]
}

@test "artifacts check spec: the glossary needs rows or an explicit N/A" {
  spec_fit "$BATS_TEST_TMPDIR/spec.md" "**Verdict:** fits" "| Term | Definition | Name in code |
|---|---|---|
| Wholesale customer | buys at volume price | WholesaleCustomer |"
  run "$CTL" artifacts check spec "$BATS_TEST_TMPDIR/spec.md"
  [ "$status" -eq 0 ]
  spec_fit "$BATS_TEST_TMPDIR/spec.md" "**Verdict:** fits" "Terms to be defined later."
  run "$CTL" artifacts check spec "$BATS_TEST_TMPDIR/spec.md"
  [ "$status" -eq 1 ]
  [[ "$output" == *"'Domain Glossary' has neither table rows"* ]]
}

@test "artifacts check plan --spec: needs-restructure requires a preparatory refactor task" {
  spec_fit "$BATS_TEST_TMPDIR/spec.md" "**Verdict:** needs-restructure"
  write_plan_scenarios "$BATS_TEST_TMPDIR/plan.md" "$SCENARIO_ROWS"
  run "$CTL" artifacts check plan "$BATS_TEST_TMPDIR/plan.md" --spec "$BATS_TEST_TMPDIR/spec.md"
  [ "$status" -eq 1 ]
  [[ "$output" == *"no task heading names the preparatory refactor"* ]]
  sed -i.bak 's/^### Task 1: panel$/### Task 0: preparatory refactor — split the panel loader\n**Standards constraints:** `design-principles.md §13` — behavior-preserving\n### Task 1: panel/' "$BATS_TEST_TMPDIR/plan.md"
  run "$CTL" artifacts check plan "$BATS_TEST_TMPDIR/plan.md" --spec "$BATS_TEST_TMPDIR/spec.md"
  [ "$status" -eq 0 ]
}

@test "artifacts check plan --spec: a spec that fits requires no refactor task" {
  spec_fit "$BATS_TEST_TMPDIR/spec.md" "**Verdict:** fits"
  write_plan_scenarios "$BATS_TEST_TMPDIR/plan.md" "$SCENARIO_ROWS"
  run "$CTL" artifacts check plan "$BATS_TEST_TMPDIR/plan.md" --spec "$BATS_TEST_TMPDIR/spec.md"
  [ "$status" -eq 0 ]
}

