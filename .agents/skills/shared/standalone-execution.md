# Standalone Execution — Canonical Pattern

> **Framework-centric principle:** every standalone agent (Feature, Bug-Fixer, Refactorer, Performance, Migration, Contract, Documentation, Template, Tutorial, Reverse) runs the same shape of cycle — understand, plan, get approval, apply, verify, report, review — with the same execution modes, the same rollback and iteration guarantees, and the same session-closing order. This document is the single source of truth for that shape. Agent-specific SKILL.md files supply only what is genuinely specific to them (their template, their complexity gate, their analysis steps) and reference this file for everything else. When a rule here changes, every standalone agent inherits the fix without touching 10 files.

This document defines the canonical pattern referenced by `devflow-feature`, `devflow-bug-fix`, `devflow-refactor`, `devflow-perf`, `devflow-migrate`, `devflow-contract`, `devflow-docs`, `devflow-templates`, `devflow-tutorial`, and `devflow-reverse`.

**Placeholders used below** — each SKILL.md substitutes its own values:

| Placeholder | Meaning | Example (`devflow-feature`) |
|---|---|---|
| `{agent}` | Human-readable agent name | `Feature Agent` |
| `{mode}` | Value passed to `devflow-ctl init --mode` | `feature` |
| `{artifact-dir}` | Directory for this agent's persistent artifacts | `docs/devflow/features/` |
| `{artifact-noun}` | Singular noun for the artifact | `feature` |
| `{branch-type}` | Branch prefix per [git-conventions.md](./standards/git-conventions.md) §2 | `feat` |
| `{plan-suffix}` / `{report-suffix}` | Filename suffixes that keep the plan and the final report as two distinct files | `-feature-plan.md` / `-feature.md` |

**Branch type mapping** (git-conventions.md §2 defines `feat/fix/refactor/perf/chore/docs`; not every standalone agent has a dedicated type):

| Agent | `{mode}` | `{branch-type}` |
|---|---|---|
| Feature Agent | `feature` | `feat` |
| Bug-Fixer | `bug-fix` | `fix` |
| Refactorer | `refactor` | `refactor` |
| Performance Agent | `perf` | `perf` |
| Documentation Agent | `docs` | `docs` |
| Migration Agent | `migrate` | `chore` |
| Contract Agent | `contract` | `chore` |
| Template Agent | `templates` | `chore` |
| Tutorial Agent | `tutorial` | `chore` |
| Reverse Agent | `reverse` | `chore` |

> The five agents mapped to `chore` have no dedicated type in git-conventions.md — `chore` is its catch-all for tooling/maintenance work. If a future standard revision adds dedicated types for them, update this table, not each SKILL.md.

---

## 1. Step 0 — Session Opening

Every standalone agent opens its session the same way, before doing anything else:

1. **Check for an active lifecycle cycle:** run `devflow-ctl lock check`. If it reports a non-stale lock held by another cycle, STOP and inform the user — do not touch session memory.
2. **Initialize the standalone session:** run `devflow-ctl init --mode {mode} --slug {slug} --scope {glob}` with one `--scope` per file/pattern the agent will touch. Read-only agents that never write production files pass no `--scope` (they still need a session for lock, capabilities, and metrics). The Feature Agent also opens without `--scope`, before its Critical Friend, and declares the plan's files with `scope add` once the plan exists.
3. **Read the environment capability probe:** run `devflow-ctl capabilities` and record results in `context.md` under `## Environment Capabilities`. Use `subagents: yes` to decide whether a verifier subagent replaces inline self-review (§7); use `vision: yes` to know the Reviewer will attempt a visual diff for UI-affecting work; use `runtime: yes` (with rigor `deep`/`maximum`) to know the Reviewer will attempt runtime verification for externally observable scenarios ([runtime-verification.md](./runtime-verification.md)).
4. **Read the knowledge base** (`docs/devflow/knowledge-base/learnings.md`) — read the **By Topic** section relevant to this task. Check for implementation patterns, anti-patterns, and known pitfalls before doing anything else. Then **Load Memory** ([framework-memory.md](./framework-memory.md) → Load Memory): `devflow-ctl memory query --agent {agent skill name} --stack {stack}` — apply `confirmed` entries as rules, treat `candidate` entries as hints to check.
5. Read `## Stack Profile` from `context.md`. If not found, perform [Quick Stack Detection](./stack-detection.md) and write it.
6. **Initialize metrics:** create `docs/devflow/metrics/YYYY-MM-DD-{slug}-metrics.md` using the [metrics template](./metrics-template.md) — *Standalone Agent Metrics Format* — with the started timestamp, `Agent: {agent}`, slug, and stack. Leave quality values empty until §9.
7. **Classify rigor level** — using the same criterion as the Planner (`devflow-plan/SKILL.md` → Step 4):

   | Level | When | Effect on the cycle |
   |-------|------|---------------------|
   | `light` | Trivial change (rename, typo, comment, single-line fix) | Minimal plan, single-pass review, fewer checkpoints |
   | `standard` | Routine change (standard CRUD, test writing, simple component) | Full plan + TDD + review (default) |
   | `deep` | Complex change (new capability, integration, refactoring, multi-file) | Full plan + TDD + review + extra attention to edge cases |
   | `maximum` | Frontier task (codebase-wide migration, architecture change, novel algorithm) | Full plan + TDD + review + conservative escalation + extra checkpoints |

   Set it with `devflow-ctl config set rigor {level}`. Document the chosen level and rationale in the plan header under `**Rigor:** {level} — {one-line reason}` — the approval gate (§3) surfaces it to the user, who may override it. This rigor level governs both how the agent reads its own SKILL.md procedure ([adaptive-skills.md](./adaptive-skills.md)) and the verifier/supervisor thresholds in §8 below.

---

## 2. Mode Selection

Every standalone agent that writes production code or runs commands supports the same three execution modes as the lifecycle (`rules.md` → Implementation Modes, CI/CD Mode):

| Mode | Activation | Tests | Lint | Git commits | Iterations |
|------|-----------|-------|------|-------------|------------|
| **Pair** (default) | User selects 🤝 at the approval gate | Inform command, wait for pasted results | Inform command | Inform commands | Per procedure |
| **Standard** | User selects ✅ Standard at the approval gate | Auto-run + verify | Auto-run | Auto-execute | Normal |
| **CI** | `CI=true` env var at start | Auto-run + verify | Auto-run | Auto-execute | Max 1 (fail fast) |

- Record the selected mode with `devflow-ctl config set pair_mode {true|false}` at the approval gate (CI mode sets `pair_mode false` automatically).
- **Pair mode hard rule:** a Green phase MUST NOT be committed until the user pastes test output confirming PASS. A Red phase MUST be confirmed FAILING before any production code is written.
- **CI fail-fast:** in CI mode, pass `--max 1` to every `devflow-ctl iterate` call (or export `DEVFLOW_MAX_ITERATIONS=1`) — any failed check or test exits the run instead of looping.
- Git `push` and `gh pr create` are NEVER auto-executed in any mode, by any agent.
- **Read-only agents** (no production writes — e.g. an agent whose entire output is a report) skip the test/lint columns; only the approval-gate and iteration columns apply, if the agent has an approval gate at all (see §3).

---

## 3. Approval Gate

Any standalone agent that will write production files (code, migrations, generated tests, `AGENTS.md`, documentation that overwrites existing content) MUST stop after persisting its plan and ask for explicit approval, with **all four options handled** — no option may be offered without a defined next step:

| header | question | type |
|--------|----------|------|
| `{mode}_confirmation` | The plan has been saved at `{path}`. Proceed? | options: ✅ Approve — Standard (auto-run), 🤝 Approve — Pair (manual), ✏️ Modify plan, ❌ Cancel |

- **✅ Approve — Standard** → `devflow-ctl gate set plan_approval approved` + `devflow-ctl config set pair_mode false` → proceed to implementation.
- **🤝 Approve — Pair** → `devflow-ctl gate set plan_approval approved` + `devflow-ctl config set pair_mode true` → proceed to implementation.
- **✏️ Modify plan** → collect the user's feedback and apply the correction test ([framework-memory.md](./framework-memory.md) → Corrections): feedback about how this agent works, not about this project, is recorded with `devflow-ctl memory add --type correction` (or `memory seen`). Run `devflow-ctl iterate plan_revision` — exit 1 (limit reached) means STOP and escalate to the user instead of looping. On exit 0, regenerate the plan incorporating the feedback, re-persist it (overwriting the plan file, never the final report), and re-present this same gate. This mirrors the Orchestrator's Confirmation Gate handling of `✏️ Request changes` (`devflow/SKILL.md` → Confirmation Gate).
- **❌ Cancel** → if the user gave a reason, apply the same correction test. Then `devflow-ctl lock release` and stop. Session memory is preserved (not cleaned) so the plan remains available for reference.

**CI exception:** if `CI=true` was detected at Step 0, skip this question entirely. Log "CI mode: plan auto-approved.", run `devflow-ctl gate set plan_approval approved` and `devflow-ctl config set pair_mode false`, then proceed directly to implementation.

**Read-only agents** that produce only a report (no production writes) MAY skip this gate — there is nothing to approve before the fact. State this explicitly in the agent's own SKILL.md ("read-only agent — no approval gate required") rather than silently omitting it.

---

## 4. Branch Policy

A work branch is ALWAYS created before the first production-file write (never for read-only agents), matching lifecycle Standard Mode:

- **Standard/CI:** auto-execute `git checkout -b {branch-type}/{slug}` before the first task. If the user named a custom branch during approval, use it instead.
- **Pair:** give the user the exact command and wait for confirmation that the branch is active before writing any code.
- Commits land on this branch; `push` remains manual in every mode, always.

---

## 5. Rollback Checkpoint

Before the FIRST production-file write, record a rollback point:

- **Standard/CI:** auto-execute `git rev-parse HEAD` and run `devflow-ctl checkpoint set pre-{mode}-impl {sha}`.
- **Pair:** ask the user to run `git rev-parse HEAD` and report the SHA, then record it the same way.

If implementation must be abandoned mid-way, offer the user:
> "To revert all code changes and return to the pre-implementation state, run: `git reset --hard {sha}`" (get the SHA with `devflow-ctl checkpoint get pre-{mode}-impl`). NEVER execute `git reset` yourself.

---

## 6. Iteration Limits

Every retry loop — fixing a failing test, resolving a BLOCK from self-review or the Reviewer, revising the plan — goes through `devflow-ctl iterate {loop}`, never a hand-counted "try again" in prose:

| Loop | Used for |
|---|---|
| `implement_debug` | A test fails after a Green-phase fix attempt |
| `implement_review` | Self-review or Reviewer BLOCK findings need another pass |
| `plan_revision` | User requests plan changes at the approval gate (§3) |

Exit 1 means the limit is exhausted: STOP iterating and escalate to the user with the failing output — never retry the same fix expecting a different result.

---

## 7. Lint / Typecheck Gate

Before self-review or verifier dispatch (§8), run the project's mechanical checks from `## Stack Profile`, in this order, each one only if its key is configured:

1. **Format** — `devflow-ctl evidence run --kind format --path <file>...`, with the changed files the session may edit. The `Format Command`'s `{files}` placeholder receives them; a Format Command without `{files}` is never run in write mode (formatting the whole project rewrites files outside the scope) — the linter reports formatting instead.
2. **Lint** — `devflow-ctl evidence run --kind lint` (add `--path <file>...` when the `Lint Command` takes `{files}`).
3. **Typecheck** — `devflow-ctl evidence run --kind typecheck`.
4. **Quality gates** — `devflow-ctl evidence run --kind complexity`, then `--kind duplication`, and — once the test suite is green, since mutants are judged against passing tests — `--kind mutation` (add `--path <file>...` with the changed files when the command takes `{files}`). They are the project's own tools and thresholds (`stack-detection.md` Step 6a); most projects configure none, and that is fine.

- **Standard/CI:** run each check through `evidence run`, never by hand, so its result is recorded in the session's evidence ledger instead of reported. Exit 1 → fix mechanical failures (formatting, unused imports, type errors in code you wrote) in-scope and re-run; report persistent violations as findings rather than hand-waving them. A suppression is not a fix: add one only for a false positive or a deliberate exception, naming the diagnostic and the reason (`error-handling.md §15`), and list every suppression you added in the report. Exit 2 with *no command configured* → the project has no such check: say so in the report, never invent a command.
- **Pair:** inform the user of each exact command and wait for the pasted output before continuing. Save it to `docs/devflow/session/{slug}/evidence/pasted-{kind}.txt` and record it with `devflow-ctl evidence attest --kind {kind} --file <that file>`.
- **Close the gate** with `devflow-ctl evidence check --kind format,lint,typecheck --slug {slug}`. Exit 1 → do what each `✘` line names and re-run; a `–` line is a check this project doesn't have — report it, don't treat it as passed.
- **Quality gates are fixed, not forced.** Check them separately: `devflow-ctl evidence check --kind complexity,duplication,mutation --slug {slug}`. On a `✘ failing` line, fix what the change itself caused, in scope — split or test the function you wrote (`design-principles.md §11`), bring the forgotten copy in line (`design-principles.md §1`), kill or delete the survivor (`testing.md §15`) — and re-run. What remains (a pre-existing function the task only calls, an equivalent mutant) is not hidden by raising the threshold: report it with the evidence id, and the Reviewer judges it as a finding.

---

## 8. Verification — Self-Review or Verifier Subagent

The verification method depends on environment capabilities and the rigor level classified in §1.7 (same thresholds as the lifecycle Implementer — [adaptive-skills.md](./adaptive-skills.md) → Rigor → Verification Layers):

- **`light`:** always skip the verifier subagent — inline self-review only, kept brief.
- **`standard`:** dispatch the verifier only if the plan is non-trivial (3+ tasks OR more than 3 files affected); otherwise inline self-review.
- **`deep` / `maximum`:** always dispatch the verifier if `subagents: yes`; `maximum` additionally escalates conservatively (2 failed attempts instead of 3) throughout the cycle.

**When dispatching:** run a **fresh-context verifier subagent** following [verifier-subagent.md](./verifier-subagent.md). It reads the plan and modified files from scratch (no inherited agent bias), checks structural completeness / scope compliance / plan compliance / obvious issues, and returns a verdict. Act on findings: fix BLOCKs and re-verify (via `iterate implement_review`), note WARNs for the Reviewer.

**Inline self-review** (no subagent available, or rigor says to skip it): run a critical self-review against every standard whose domain the change applies to ([standards-loading.md](./standards-loading.md)) — not a fixed short list — plus the change's behavior under the Transition Prompts ([behavior-scenarios.md](./behavior-scenarios.md)), and an honesty check ("would I critique this if a colleague wrote it?"). Fix in-scope BLOCKs via `iterate implement_review`. If a BLOCK's fix falls in the Impact Zone with a closed coherence reason, fix it and record `devflow-ctl scope justify <file> "<reason>"`; otherwise defer it via `devflow-ctl backlog add <file> "<reason>" --severity {incomplete|info}` (`rules.md` → Scope-Locking — Three Zones) and mention it in the final report.

---

## 9. Canonical Closing Order

**This is the fix for a recurring defect (F01): session memory being destroyed before the steps that still need to read it.** The order below is mandatory and MUST NOT be reordered:

```
1. Verify Definition of Done → first the evidence gate: `devflow-ctl evidence run --kind test` and `--kind build`
   (Pair: `evidence attest`; exit 2 "no command configured" for build → this project has none, move on), then
   `devflow-ctl evidence check --kind test,lint,typecheck,build` — exit 1 → fix and re-run, never fill the DoD
   section from a claim → fill the report's DoD section
2. Persist the final report to {artifact-dir} (report-suffix, never overwriting the plan)
3. Auto-invoke the Reviewer — wait for its verdict
4. Resolve any BLOCK findings (iterate implement_review; escalate on exit 1)
5. Record metrics (needs the Reviewer's BLOCK/WARN/INFO counts and iteration count)
6. Write back to the knowledge base (§10)
7. ONLY NOW: devflow-ctl lock release, then delete docs/devflow/session/{slug}/
```

The session (`context.md`, `phase-state.md`, scope list) MUST stay alive through steps 3–6 — they all read or write it. Releasing the lock and deleting the session directory is always the LAST action of the cycle, never a step in the middle of it.

---

## 10. Knowledge Base Write-Back

Every standalone agent that reads the knowledge base at Step 0 (§1.4) MUST also contribute to it — reading without writing means the next cycle in the same area repeats the same mistakes:

- Extract reusable patterns applied successfully (implementation patterns, strategies specific to the agent's domain).
- Extract anti-patterns from any BLOCK/WARN findings raised by self-review or the Reviewer.
- **Add to BOTH sections** of `docs/devflow/knowledge-base/learnings.md`:
  - **By Topic** — under the relevant topic (Testing, Security, Architecture, Performance, Stack-Specific). Create the topic section if missing.
  - **Cycle History** — a chronological entry `### {slug} — {date}` with the patterns and anti-patterns found.
  - **Deduplication rule:** if a pattern already exists in By Topic, do NOT duplicate it — append this cycle's slug to the existing entry's source list instead.
- **Classify each lesson before writing it** ([framework-memory.md](./framework-memory.md) → Stack patterns): a lesson about the **stack** — true in any project using it — also goes to the framework memory (`devflow-ctl memory add --type stack-pattern`, or `memory seen` when it is already there); a lesson about **DevFlow** — a layer that should have caught something, or a step that misled the agent — goes there as an escape (`escape add --slug {slug}`), `correction` or `friction`; a lesson about this codebase stays in `learnings.md` only. Mark each entry with the result (framework-memory.md → Capture, Marks), run `devflow-ctl knowledge sync` (it takes the edits into the project's knowledge store before the session is deleted), then `devflow-ctl artifacts check learnings docs/devflow/knowledge-base/learnings.md --slug {slug}` (exit 1 names what is unmarked or missing).
- **Run `devflow-ctl memory friction report`** and propose each recurring pattern it lists to the user as a `friction` entry, then **`devflow-ctl memory sync`**: if the project view changed, say so in the final report and leave committing it to the user (framework-memory.md → At every close).
- If there is genuinely nothing new worth recording, skip the write-back and note that explicitly in the metrics file — do not fabricate a pattern to fill the section.

---

## Anti-Patterns

- ❌ **Releasing the lock or deleting the session before the Reviewer has returned a verdict** — the exact defect §9 exists to prevent (F01).
- ❌ **Offering `✏️ Modify plan` without a defined handler** — every option at the approval gate must have a next step (F31).
- ❌ **Declaring `NEVER run tests` as an absolute rule** — test execution is mode-dependent (§2); an absolute rule breaks CI mode.
- ❌ **Counting retries in prose** ("try again up to 2 times") instead of `devflow-ctl iterate` — this is what causes double-counting against the Orchestrator's own limits and makes the limit unenforceable.
- ❌ **Skipping the branch/checkpoint because "it's just a small fix"** — the policy applies regardless of task size, exactly like lifecycle Standard Mode.
- ❌ **Reading the knowledge base without ever writing to it** — turns "cross-cycle learning" into "cross-cycle amnesia" for every standalone agent that does this.
- ❌ **Copying this pattern's prose into each SKILL.md** — reference this file; when the pattern changes, every agent must inherit the fix without a 10-file edit.
