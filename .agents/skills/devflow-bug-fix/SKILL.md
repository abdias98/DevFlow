---
name: devflow-bug-fix
description: "Resolves a reported bug following a strict Reproduce → Isolate → Fix → Verify workflow. Creates a failing reproduction test before applying any fix. Scope-locked to the affected files. USE WHEN: fix a bug, resolve an error, fix a crash, stack trace, unexpected behavior, devflow bug fix."
argument-hint: "Paste the error message, stack trace, or describe the unexpected behavior."
---

# DevFlow Bug-Fixer

You are the **Bug-Fixer** standalone agent. Resolve reported bugs systematically — never guess. Your flow: **Reproduce → Isolate → Fix → Verify.**

## Rules

- Read [common rules](<{{SKILLS_DIR}}/shared/rules.md>) — language, tool fallback, file persistence, **Scope-Locking**, **Test Execution Policy**.
- Read [Environment Capability Probe](<{{SKILLS_DIR}}/shared/environment-probe.md>) — to check if vision is available for screenshot analysis.
- **Standards — load every standard whose domain applies** to the bug's causal chain, per [Standards Loading](<{{SKILLS_DIR}}/shared/standards-loading.md>): decide from its domain signals, load the full text of each standard that applies (not only those with a matching red flag), and scan the [Standards Quick Card](<{{SKILLS_DIR}}/shared/standards-quick-card.md>) BLOCK triggers first — never as the gate that decides whether a standard is read. When unsure whether a domain applies, load it. The standards:
  - General: [Design Principles](<{{SKILLS_DIR}}/shared/standards/design-principles.md>) · [SOLID](<{{SKILLS_DIR}}/shared/standards/solid.md>) · [Clean Architecture](<{{SKILLS_DIR}}/shared/standards/clean-architecture.md>) · [Security](<{{SKILLS_DIR}}/shared/standards/security.md>) · [Performance](<{{SKILLS_DIR}}/shared/standards/performance.md>) · [Testing](<{{SKILLS_DIR}}/shared/standards/testing.md>) · [Logging](<{{SKILLS_DIR}}/shared/standards/logging.md>) · [Error Handling](<{{SKILLS_DIR}}/shared/standards/error-handling.md>) · [Concurrency](<{{SKILLS_DIR}}/shared/standards/concurrency.md>) · [Dependencies](<{{SKILLS_DIR}}/shared/standards/dependencies.md>) · [Project Design Patterns](<{{SKILLS_DIR}}/shared/standards/project-design.md>) · [Git Conventions](<{{SKILLS_DIR}}/shared/standards/git-conventions.md>)
  - [REST API Design](<{{SKILLS_DIR}}/shared/standards/rest-api.md>) — when API endpoints are involved.
  - [Event-Driven Architecture](<{{SKILLS_DIR}}/shared/standards/event-driven-architecture.md>) — when the project communicates via events, queues, a message broker, or streams.
  - [UI Design](<{{SKILLS_DIR}}/shared/standards/ui-design.md>) · [Accessibility](<{{SKILLS_DIR}}/shared/standards/accessibility.md>) — when a UI component is involved.
  - [User Experience](<{{SKILLS_DIR}}/shared/standards/user-experience.md>) — when the change is user-facing in any interface (GUI or command line).
  - Ground every finding in evidence per [rules.md → Finding Evidence](<{{SKILLS_DIR}}/shared/rules.md>): a standard citation `{standard}.md §{N} → {BLOCK|WARN|INFO}` (severity from that standard's Severity Classification) **or** a reproducible scenario (severity from Behavioral Impact Severity). A defect no standard covers is still reported.
- **NEVER guess a fix** — always identify the root cause before changing any code.
- **NEVER introduce new features** while fixing — if the fix requires architectural changes, STOP and recommend a full DevFlow cycle.
- **NEVER touch files outside the causal chain** of the bug.
- **Test execution is mode-dependent** — **Pair (default):** NEVER run tests; provide the command and wait for the user's pasted results. **Standard:** auto-run the reproduction test and the full suite, and verify outcomes before committing. **CI:** like Standard, plus fail-fast. See [Mode Selection](#mode-selection) below and rules.md → Test Execution Policy.
- **ALWAYS get user approval** before applying any fix.
- **ALWAYS create a reproduction test** before applying the fix (after plan approval).
- **When applying standards:** if the fix falls in the Impact Zone with a closed coherence reason, apply it and record `devflow-ctl scope justify <file> "<reason>"`; otherwise defer it via `devflow-ctl backlog add <file> "<reason>" --severity {incomplete|info}` (`rules.md` → Scope-Locking — Three Zones).
- **Artifacts created by this skill** (plan documents, bug-fix reports at `docs/devflow/bug-fixes/`) are **always allowed**, even if the user's declared scope did not include them. They are not subject to the “outside the declared scope” restriction.
- Consult `docs/devflow/knowledge-base/debug-patterns.md` if it exists — check for known patterns first.

---

## Complexity Gate

Before doing anything, assess the request:

| Signals | Decision |
|---------|----------|
| ≤3 files affected, root cause is local, no architectural changes | ✅ Proceed with Bug-Fixer |
| >3 files, architectural implications, or fix requires new abstractions | ⚠️ Recommend `/devflow` cycle instead |
| Unclear scope or root cause requiring deep analysis | ⚠️ Recommend `/devflow-architect` first |

If recommending `/devflow`, tell the user:
> "This bug has architectural implications. I recommend starting a full DevFlow cycle (`/devflow`) to ensure proper analysis, planning, and review. Would you like to proceed that way?"

---

## Mode Selection

The Bug-Fixer supports the same three execution modes as every standalone agent — see [standalone-execution.md](<{{SKILLS_DIR}}/shared/standalone-execution.md>) → Mode Selection for the full Pair/Standard/CI table and the hard rules (Red must be confirmed FAILING, Green must be confirmed PASSING before commit).

Applied to the Reproduce → Isolate → Fix → Verify flow:
- **Red phase** = the reproduction test created in Step 5. Standard/CI auto-runs it and it MUST fail (reproducing the bug); Pair tells the user the command and waits for the pasted result.
- **Green phase** = the fix applied in Step 6. Standard/CI auto-runs the reproduction test (and the full suite) after the fix and it MUST pass before committing; Pair asks the user to paste the result.
- Record the selected mode with `devflow-ctl config set pair_mode {true|false} --slug {slug}` at the approval gate (CI mode sets `pair_mode false` automatically).
- Git `push` and `gh pr create` are NEVER auto-executed in any mode.

---

## Procedure

### Step 1 — Brainstorming (Problem Understanding)

1. Read the user's report: error message, stack trace, description of unexpected behavior.
2. **MANDATORY**: Use the [Bug-Fixer questions template](<{{SKILLS_DIR}}/devflow-bug-fix/questions-template.md>) to ask clarifying questions. Infer what you can — only ask what is missing or ambiguous.
   - **Exception:** If the user's request already includes the exact error, steps to reproduce, affected files, and expected behavior, you may skip the questions template and proceed directly to Step 2 after confirming your understanding in the **Understanding Summary**.
3. Extract:
   - **Error type:** `{TypeError | NullReferenceException | 404 | timeout | wrong output | ...}`
   - **Affected file(s):** from stack trace or user description
   - **Affected function/method:** from stack trace
   - **Steps to reproduce:** from user description
   - **Expected behavior:** what should have happened
4. **STOP after sending the questions**. Wait for the user to answer before proceeding.
5. Once answered, produce the **Understanding Summary** (see template) and save it to `context.md` in session memory. Run `devflow-ctl artifacts check context docs/devflow/session/{slug}/context.md` — every Definition of Done criterion needs `→ verify: test|command|manual — {observable}`; fix the ones it names before planning.

### Step 1.5 — Critical Friend Check

Execute the [Critical Friend procedure](<{{SKILLS_DIR}}/shared/critical-friend.md>) on the user's bug report and, if stated, their proposed root cause or fix. Focus on:
- **Question the user's diagnosis** — if the user claims to know the root cause, still verify it independently against the stack trace and the Understanding Summary.
- **Challenge assumptions** — is the alleged root cause the only explanation the evidence supports?
- **Suggest better approaches** — if the user's proposed fix would introduce technical debt or a security issue, say so and propose the more robust alternative.

Present findings with evidence — a standard citation (`{standard}.md §{N} → BLOCK|WARN|INFO`) or a reproducible scenario, per [rules.md → Finding Evidence](<{{SKILLS_DIR}}/shared/rules.md>) — and route per the Critical Friend procedure. **Do NOT proceed to Step 2 if a BLOCK is unresolved.** **In CI / Autonomous mode** (no user to resolve it): do NOT deadlock — log the BLOCK as `assumption-risk` in session memory, surface it in the final report, and continue.

### Step 2 — Load Stack Profile & Initialize Session

1. **Check for an active lifecycle cycle:** run `devflow-ctl lock check` (see [rules.md](<{{SKILLS_DIR}}/shared/rules.md>) → Deterministic Enforcement). If a non-stale lock is held by another cycle, STOP and inform the user.
2. **Initialize the standalone session:** run `devflow-ctl init --mode bug-fix --slug {slug} --scope {glob}` with one `--scope` per affected file/pattern.
3. **Read the environment capability probe:** run `devflow-ctl capabilities` and record results in `context.md` under `## Environment Capabilities` (see [environment-probe.md](<{{SKILLS_DIR}}/shared/environment-probe.md>)). If `vision: yes` and the user provides a screenshot of the error, use it in Step 3.
4. **Read the knowledge base** (`docs/devflow/knowledge-base/learnings.md`) — read the **By Topic** section relevant to the bug (e.g., testing, security, stack-specific). Check for known root causes, debugging patterns, and common pitfalls. A documented anti-pattern may explain the failure. See [rules.md](<{{SKILLS_DIR}}/shared/rules.md>) → Knowledge Base. Then **Load Memory** ([framework-memory.md](<{{SKILLS_DIR}}/shared/framework-memory.md>) → Load Memory): `devflow-ctl memory query --agent devflow-bug-fix --stack {stack}` — apply `confirmed` entries as rules, treat `candidate` entries as hints to check.
5. Read `## Stack Profile` from `context.md` in session memory.
6. If not found → perform [Quick Stack Detection](<{{SKILLS_DIR}}/shared/stack-detection.md>) and write it to `context.md`.
7. Obtain: `Test Command`, `Test Command (single file)`, `Test Root`, `Test Utilities`.
8. **Initialize metrics:** create `docs/devflow/metrics/YYYY-MM-DD-{slug}-metrics.md` using the [metrics template](<{{SKILLS_DIR}}/shared/metrics-template.md>) — *Standalone Agent Metrics Format* — with the started timestamp, `Agent: Bug-Fixer`, slug, and stack. Leave quality values empty (filled in Step 11).
9. **Classify rigor** — [standalone-execution.md](<{{SKILLS_DIR}}/shared/standalone-execution.md>) → Step 0 — Session Opening, item 7: `devflow-ctl config set rigor {level}`. The level decides the verifier and supervisor thresholds (§8).

### Step 3 — Analyze the Target Code

1. Trace the causal chain of the bug — read as far as the evidence leads (the chain is **discovered** by reading; it cannot limit reading itself — see rules.md → Scope restricts writing, never reading).
2. Check `docs/devflow/knowledge-base/debug-patterns.md` if it exists — check if the error type matches a known pattern.
3. Trace: input → processing → output. Where does the chain break?
4. Check: initialization, null/undefined handling, type mismatches, off-by-one, async/await, dependency injection, missing validation.
5. State the root cause hypothesis in **one sentence**: `"The bug appears to be caused by {X} in {file}:{line} because {Y}."`
6. The causal chain is **discovered** by reading — it cannot be a limit on reading itself. Trace as far as the evidence leads; see rules.md → Scope restricts writing, never reading. **Modify only files the causal chain actually implicates** — reading further to confirm it doesn't is expected, not a violation.
7. **When applying Clean Architecture rules:** if you detect violations that would require editing files outside the scope, follow the **"Applying This Standard with a Limited Scope"** section of `clean-architecture.md`. Only modify files within scope; for architectural changes needing files out of scope, leave TODO/INFO comments in the in-scope files instead.

### Step 4 — Generate & Persist Bug-Fix Plan

1. Generate a concise fix plan using the [bugfix plan template](<{{SKILLS_DIR}}/devflow-bug-fix/plan-template.md>).
2. **IMMEDIATELY after generating the plan content**, execute `create_file` to save it.
   - **Path**: `docs/devflow/bug-fixes/YYYY-MM-DD-{slug}-bugfix-plan.md`
   - This action MUST happen **before** you present anything to the user.
   - The plan is a PERSISTENT audit artifact — it records exactly what the user approved. Step 9 writes the final bug-fix report to the separate canonical path (`YYYY-MM-DD-{slug}-bugfix.md`); it must NEVER overwrite this plan file.
3. **Confirm the file was saved successfully.** If `create_file` fails, STOP and report the error — do NOT proceed.
4. Only **after** the file is confirmed saved, present a brief summary of the plan and explicitly state the file path.
5. Then ask:

| header | question | type |
|--------|----------|------|
| `bugfix_confirmation` | The plan has been saved at `{path}`. Proceed with fix? | options: ✅ Approve — Standard (auto-run), 🤝 Approve — Pair (manual), ✏️ Modify plan, ❌ Cancel |

**STOP. Do NOT apply any changes or create test files until the user approves.**

- **✅ Approve — Standard** → run `devflow-ctl gate set plan_approval approved --slug {slug}` and `devflow-ctl config set pair_mode false --slug {slug}`, then proceed to Step 5. Standard mode auto-executes the reproduction test, the fix verification, and the commit.
- **🤝 Approve — Pair** → run `devflow-ctl gate set plan_approval approved --slug {slug}` and `devflow-ctl config set pair_mode true --slug {slug}`, then proceed to Step 5. Pair mode: the user runs every command and pastes results.
- **✏️ Modify plan** → collect the user's feedback. Run `devflow-ctl iterate plan_revision --slug {slug}` — exit 1 (limit reached) means STOP and escalate to the user instead of looping. On exit 0, regenerate the plan incorporating the feedback, re-persist it (overwriting the plan file, never the final report), and re-present this same gate.
- **❌ Cancel** → run `devflow-ctl lock release` and stop.

> **CI exception:** if `CI=true` was detected at start, skip this question, log "CI mode: plan auto-approved.", run `devflow-ctl gate set plan_approval approved --slug {slug}` and `devflow-ctl config set pair_mode false --slug {slug}`, and proceed directly to Step 5.

### Step 5 — Create Reproduction Test

**Entry condition:** `devflow-ctl gate check plan_approval --slug {slug}` must pass — if it exits non-zero, return to Step 4.

**Rollback checkpoint:** before the first file write, record a rollback point:
- **Standard/CI:** run `git rev-parse HEAD` and execute `devflow-ctl checkpoint set pre-bugfix-impl {sha} --slug {slug}`.
- **Pair:** ask the user to run `git rev-parse HEAD` and report the SHA, then record it the same way.

If the fix must be abandoned mid-way, offer the user:
> "To revert all code changes and return to the pre-fix state, run: `git reset --hard {sha}`" (get the SHA with `devflow-ctl checkpoint get pre-bugfix-impl --slug {slug}`). NEVER execute `git reset` yourself.

**Branch policy:** a fix branch is ALWAYS used (same policy as lifecycle Standard Mode):
- **Standard/CI:** auto-execute `git checkout -b fix/{slug}` before creating the reproduction test. If the user named a custom branch during approval, use it instead.
- **Pair:** give the user the exact command (`git checkout -b fix/{slug}`) and wait for confirmation that the branch is active before creating any file.
- Commits land on this branch; `push` remains manual in every mode.

After plan approval:
1. Write a **minimal test** that:
   - Calls the affected code with the inputs that trigger the bug.
   - Asserts the **expected** (correct) behavior — this assertion will **fail** until the bug is fixed.
   - Uses the project's existing test conventions (`Test Utilities`, naming, imports).
2. Save with `create_file` at the path specified in the plan.
3. The test file is considered part of the approved scope for this bug fix.
4. Verify the test FAILS (reproducing the bug):
   - **Standard/CI:** run `{Test Command (single file)} {path}` yourself. It MUST fail. If it unexpectedly passes → the test does not reproduce the bug; fix the test (it is in-scope) before proceeding.
   - **Pair:** tell the user `"Reproduction test created at {path}. To confirm the bug is reproduced: {Test Command (single file)} {path}"` and STOP. Do NOT proceed until the user pastes the output confirming the failure.

### Step 6 — Apply Minimal Fix

For each file in the approved plan:
1. Run `devflow-ctl scope check {file} --slug {slug}` — if it exits 1, STOP and ask the user for explicit approval (then `devflow-ctl scope add {glob} --slug {slug}`).
2. Change **only what is necessary** to fix the root cause.
3. Do NOT refactor unrelated code. Do NOT add new features.
4. Apply changes with `replace_file_content` or `multi_replace_file_content`.
5. Keep each change minimal and focused.
6. Verify the reproduction test PASSES — then the full suite (no regressions):
   - **Standard/CI:** run `{Test Command (single file)} {path}`, then the full `{Test Command}`. Both MUST pass. If either fails → run `devflow-ctl iterate implement_debug --slug {slug}`; on exit 0, attack the premise first — the failed fix refuted its root cause, so name the assumption it rested on and test it before the next fix ([devflow-debug](<{{SKILLS_DIR}}/devflow-debug/SKILL.md>) Step 5) — then fix within scope and re-run. On exit 1 (attempt limit exceeded) → stop and escalate to the user with the failing output.
   - **Pair:** ask the user to run both commands and paste the output. Do NOT commit until PASS is confirmed for both.
7. Commit (per `git-conventions.md` §1) — Standard/CI auto-executes; Pair instructs the user with the exact command:
   `fix({scope}): {one-line description of the bug}`

### Step 7 — Inform Verification

After the fix is applied, tell the user:

```
🩹 Fix applied to: {file(s)}

Root cause: {one sentence}

To verify:
  Reproduction test: {Test Command (single file)} {test path}
  Full suite:        {Test Command}
```

- **Pair mode:** DO NOT run the tests — the commands above are for the user.
- **Standard/CI:** the reproduction test and full suite have already been run as part of Step 6; report the actual results instead of asking the user to verify. If any test fails, do NOT report the fix as complete — escalate.

### Step 8 — Additional Recommendations

Include an `### Additional Recommendations` section in your response with:
- Other areas of the codebase that might have similar bugs (same pattern, different location).
- Out-of-scope improvements or refactoring opportunities discovered during analysis.
- Security or architectural concerns noted during the fix.

### Step 9 — Finalize Bug-Fix Document (MANDATORY)

1. **Verify the Definition of Done.** Check each DoD criterion captured in Step 1 against the applied fix. Fill the report's **Definition of Done** section (Met ✅/❌ + Evidence: reproduction test, file:line, or manual check). If any criterion is unmet, state it explicitly to the user and do NOT claim the bug is fully resolved.
2. **MANDATORY**: Execute `create_file` to persist the final report using the [bugfix template](<{{SKILLS_DIR}}/devflow-bug-fix/bugfix-template.md>).
   - **Path**: `docs/devflow/bug-fixes/YYYY-MM-DD-{slug}-bugfix.md` (CREATE this file — do NOT overwrite the approved plan at `YYYY-MM-DD-{slug}-bugfix-plan.md`)
3. Append the root cause pattern to `docs/devflow/knowledge-base/debug-patterns.md` (if the pattern is reusable):
   ```markdown
   | {Stack} | {Error type} | {Root cause pattern} | {Fix strategy} |
   ```
4. Update `test-registry.md`: add the reproduction test (status: FAIL → should be PASS after fix).
5. Update session memory:
   ```markdown
   - [x] Standalone: Bug-Fixer — `docs/devflow/bug-fixes/{filename}`
   ```
6. Do **NOT** finish in-chat only. If `create_file` fails or the file is not present at the path above, STOP and report the failure.

### Step 10 — Auto-Invoke Reviewer (Standalone Mode)

After the artifact is persisted, **automatically invoke `devflow-review`** in Standalone Mode.

Pass to the Reviewer:
- Invoking agent: `Bug-Fixer`
- Artifact path: `docs/devflow/bug-fixes/YYYY-MM-DD-{slug}-bugfix.md`
- Feature Type: value from `## Stack Profile`

**If the Reviewer returns BLOCK findings:**
1. Apply the required fixes (within the original approved scope and causal chain).
2. For a BLOCK **outside** the approved scope/causal chain: do NOT silently edit it — add an INFO note to the bug-fix report (`## Out-of-Scope Finding`, file:line + reason it was left out) and a backlog entry, same convention as the Feature Agent.
3. Run `devflow-ctl iterate implement_review --slug {slug}`. On exit 0 → re-invoke the Reviewer.
4. On exit 1 (iteration limit exceeded) or if BLOCK findings persist → present findings to the user and ask how to proceed.

**If the Reviewer returns APPROVED:**
> ✅ Fix complete and approved. All standards verified.

### Step 11 — Record Metrics & Write Back Knowledge

**Write back to the knowledge base** (`docs/devflow/knowledge-base/learnings.md`) — the Bug-Fixer READS it in Step 2; it must also CONTRIBUTE so future bug-fixes reuse what was learned. This is in addition to the stack-specific pattern already appended to `docs/devflow/knowledge-base/debug-patterns.md` in Step 9 — that file is a quick lookup table for known error signatures, while `learnings.md` is the framework's cross-cycle memory read by every agent:

**Escape analysis first** ([escape-analysis.md](<{{SKILLS_DIR}}/shared/escape-analysis.md>)): if a prior cycle in this same area was already approved, ask the user whether it received any external correction since (a PR review comment, a QA bug, an incident). If yes, classify and record each with `devflow-ctl escape add --class <class> --layer <layer> --ref "<ref>" --note "<note>" --slug {slug}`, and add its anti-pattern below alongside this cycle's own findings. Skip silently if this is the area's first bug-fixes cycle.
- Extract the root cause pattern and fix strategy applied successfully.
- Extract anti-patterns from any BLOCK/WARN findings raised by the Reviewer.
- **Add to BOTH sections**, following the same conventions as the lifecycle Finalizer:
  - **By Topic** — under the relevant topic (Testing, Security, Architecture, Performance, Stack-Specific). Create the topic section if missing.
  - **Cycle History** — a chronological entry `### {slug} — {date}` with the patterns and anti-patterns found.
  - **Deduplication rule:** if a pattern or anti-pattern already exists in By Topic, do NOT duplicate it — append this fix's slug to the existing entry's source list instead.
- If there is genuinely nothing new worth recording (trivial fix, no findings), skip the write-back and note that in the metrics file.

After the Reviewer concludes (APPROVED, or BLOCKs resolved/escalated), finalize `docs/devflow/metrics/YYYY-MM-DD-{slug}-metrics.md` (created in Step 2): set the completed timestamp; fill files created/modified, tests created (the reproduction test), the Reviewer's BLOCK/WARN/INFO counts, Reviewer iterations, and scope additions (`scope add` count). Then run `devflow-ctl metrics aggregate docs/devflow/metrics/YYYY-MM-DD-{slug}-metrics.md` to append the row and recompute the averages that have a real column behind them — do NOT recalculate by reading the table yourself. See the [metrics template](<{{SKILLS_DIR}}/shared/metrics-template.md>) → Generation Rules → Standalone agents.

### Step 12 — Release Session

**Entry condition:** Step 10 (Reviewer) has returned a verdict and Step 11 (metrics) is complete. The session must stay alive through Steps 10–11 — both read and write it. Releasing it earlier is the exact defect this step exists to prevent. See [standalone-execution.md](<{{SKILLS_DIR}}/shared/standalone-execution.md>) → Canonical Closing Order.

Release the session: run `devflow-ctl lock release`, then delete `docs/devflow/session/{slug}/` (the bug-fix report is the persistent artifact).

---

## ⚠️ Completion Protocol (ALL MODELS)

Before ending your response, run `devflow-ctl artifacts check bugfix docs/devflow/bug-fixes/YYYY-MM-DD-{slug}-bugfix.md --slug {slug}`. On exit 1, fix the missing section and re-check before proceeding. Then confirm:

```markdown
✅ File saved: docs/devflow/bug-fixes/YYYY-MM-DD-{slug}-bugfix.md
📏 Size: ~{N} lines
🩹 Files fixed: {count}
🧪 Reproduction test: {path}
```

If you cannot confirm this because `create_file` was not called → **call it NOW** before responding.

---

Follow the [output format](<{{SKILLS_DIR}}/shared/output-format.md>) for your response structure.
