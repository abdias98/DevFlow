# Artifact Validation Checklist

Every DevFlow artifact MUST be validated against its template before being saved. The agent that produces the artifact runs this checklist as a final step before calling `create_file`.

## Validation Gate (`docs/devflow/session/{slug}/validation-report.md`)

Validated by: **Orchestrator** (before Step 3 — Architect)

- [ ] **Goal & Constraints Review** — goal is achievable within stated constraints
- [ ] **Standards Scan** — Quick Card BLOCK triggers scanned; full standard loaded for every domain the request applies to (`standards-loading.md`), not only where a red flag matched. Each finding carries evidence per `rules.md` → Finding Evidence: `{standard}.md §{N} → {BLOCK|WARN|INFO}` or a reproducible scenario
- [ ] **Assumptions Challenged** — all fragile or unverified assumptions questioned. If no fragile assumptions exist, state "No fragile assumptions — justification: {reason}" (do NOT invent challenges)
- [ ] **Contradictions Flagged** — any internal contradictions in requirements surfaced
- [ ] **Security Scan** — potential vulnerabilities identified (input validation, auth, injection, secrets). Any finding matching the BLOCK triggers below raises a BLOCK immediately
- [ ] **Architecture Risks** — architectural concerns or scope risks documented
- [ ] **Alternatives Proposed** — better approaches suggested when applicable. If none, state "No better alternative identified — justification: {reason}"
- [ ] **Recommendations** — Additional Recommendations section populated with out-of-scope improvements
- [ ] **Verdict** — exactly one `**Verdict:** CLEAR|WARNINGS|BLOCKED` line; `gate set validation passed` reads it and refuses a BLOCKED verdict or a report without one
- [ ] **Coverage** — `## Coverage` lists each gate dimension as ran, skipped (the trigger it lacked) or carried from an earlier pass, the standards each loaded in full (`{standard}.md`; a Quick Card scan is not a load), `devflow-ctl scan all` ran or was skipped and why, and the mode (`parallel` / `sequential`) — [validation-gate.md](<{{SKILLS_DIR}}/devflow/validation-gate.md>) → Synthesis. `devflow-ctl artifacts check validation` fails an empty Coverage, or one without standards, the scan, or the Security, Architecture and Requirements dimensions
- [ ] **Validation Report saved** — report at `docs/devflow/session/{slug}/validation-report.md`, written by the Synthesizer from the findings files in `validation-dimensions/`
- [ ] **Validation Report archived** — copy saved to `docs/devflow/validations/YYYY-MM-DD-{slug}-validation.md` (persists beyond session cleanup)

### Validation Gate — Explicit BLOCK Triggers

The following conditions ALWAYS raise a 🔴 BLOCK regardless of user intent. They must be resolved or explicitly accepted before proceeding:

| Trigger | Standard Reference |
|---------|-------------------|
| Request includes hardcoded secrets, API keys, or credentials | security.md §3 |
| Request asks to roll custom authentication or cryptography | security.md §2 |
| Request would expose unvalidated external input to system commands, SQL, or shell | security.md §1, §4 |
| Request violates the Dependency Rule (infrastructure code in domain/use-case layer) | clean-architecture.md §1 |
| Internal contradiction — two requirements that cannot both be satisfied | (internal) |
| Request requires storing sensitive tokens in client-accessible browser storage | security.md §2 |
| Request asks for SQL or DB queries inside Use Cases or Domain Entities | clean-architecture.md §2 |
| No authentication on an endpoint that modifies or exposes private data | security.md §2 |

### Validation Gate — WARN Triggers

| Trigger | Standard Reference |
|---------|-------------------|
| Missing pagination on a collection endpoint | performance.md §2, rest-api.md §6 |
| Synchronous I/O where async is available | performance.md §4 |
| God class / god object in design | solid.md §1, project-design.md §3 |
| Pattern inconsistency with existing project structure | project-design.md §1 |
| REST verb misuse (e.g., GET for state change) | rest-api.md §2 |
| Missing error response structure | rest-api.md §7 |

## Spec Document (`docs/devflow/specs/*.md`)

Validated by: **Architect** (before Step 5 — save)

- [ ] **Spec Digest** present — 10-20 line structured summary (components, data flow, key decisions, risk, test strategy, API/UI changes)
- [ ] **Context** section present — explains the business problem
- [ ] **Design Fit** section present — one `**Verdict:** fits` or `**Verdict:** needs-restructure` line; if restructuring, the target, the preparatory-refactor steps and what they remove (`design-principles.md §13`)
- [ ] **Architecture** section present — high-level design with data flow
- [ ] **Domain Glossary** section present — term, definition, name in code; or exactly `N/A — no new domain terms` (`clean-architecture.md §12`)
- [ ] **Data Structures** section present — definitions with code snippets (stack-specific terminology), the illegal states the model prevents and the parse point of outside data (`clean-architecture.md §12`, `§13`)
- [ ] **Reusability Decisions** table present — at least 1 row (can be "None — new component")
- [ ] **Impact Analysis** present — dependents/dependencies from `devflow-ctl scope impact` for each modified existing component, or "N/A — no existing components modified"
- [ ] **State & Interaction Matrix** present — for every stateful unit, states × events → observable expected result with a source per row, covering the Transition Prompts the unit can exhibit; or exactly `N/A — stateless: {reason}` (`shared/behavior-scenarios.md`)
- [ ] **Standards Applied** table present — one row per standard whose domain applies (`design-principles.md` always), with the decisions from its Design-Time Decisions and where the spec materializes them
- [ ] **Test Architecture** table present — layers, tools, utilities, reference tests
- [ ] **Risk Assessment** table present — at least 1 risk identified (can be LOW)
- [ ] **Design Decisions** table present — key decisions with alternatives and reasoning
- [ ] **Constraints** section present — technical or business limitations
- [ ] **UI Mockups** section present (if frontend/UI feature)
- [ ] **API Contract** section present (if backend/API feature)
- [ ] **Auth Detection** section present — mechanism detected or explicitly stated "No auth"

## Plan Document (`docs/devflow/plans/*.md`)

Validated by: **Planner** (before Step 8 — persist)

- [ ] **Goal** stated — one-sentence summary
- [ ] **Architecture reference** — path to spec document
- [ ] **Rigor** level stated — `light | standard | deep | maximum`
- [ ] **Plan Digest** present — 10-20 line structured summary (tasks, files to create/modify, key dependencies, risk areas, test strategy, scope)
- [ ] **File Map** section present — Modify: + Create: lists
- [ ] **Impact Zone** present with an explicit verdict per file (`touch (coherence)` / `no touch` / `defer`) — or "N/A" if the spec's Impact Analysis found no existing components modified
- [ ] **At least 1 task** defined with numbered title
- [ ] **Each task is a work packet** — has **Goal**, **Context**, **Constraints**, **Standards constraints** (`{standard}.md §N` — concrete rule, or `N/A — {reason}` for a task that changes no code), **Acceptance criteria**, and **Deliverables**
- [ ] **Each task has an Implementation guide** with complete code snippets
- [ ] **Each task has commit checkpoint** — `git commit -m "..."` message
- [ ] **Each task has test code** — `🧪 Tests for this Task` with complete, runnable code
- [ ] **Each test has happy path, edge case, and failure scenario**
- [ ] **Feature-Level Scenarios** present — every non-N/A matrix row maps to at least one Given/When/Then scenario with an owning task, and its sequence test appears in that task; or `N/A — stateless (spec)` when the spec matrix is N/A
- [ ] **Each test includes run command** — exact `{Test Command (single file)}` syntax
- [ ] **Self-Review Checklist** present — all items checked
- [ ] **Mockup paths** listed (if UI feature)
- [ ] **Stack Plan** table present (if Stack Mode = yes)
- [ ] **Task dependencies** respected — no forward references

## Review Document (`docs/devflow/reviews/*.md`)

Validated by: **Reviewer** (before Step 4 — save)

- [ ] **Summary** section present — 1-2 sentence overall assessment
- [ ] **Findings** section present with severity classification
- [ ] **🔴 BLOCK** section — even if empty (state "None")
- [ ] **🟡 WARN** section — even if empty (state "None")
- [ ] **🟢 INFO** section — even if empty (state "None")
- [ ] **Every finding has file + line reference** — no vague "somewhere in X"
- [ ] **Every finding carries evidence** — a standard citation (`{standard}.md §{N}`) or a reproducible scenario with precondition, sequence, observed behavior and the source of the expected behavior (`rules.md` → Finding Evidence). A finding with neither is removed, not softened
- [ ] **Correctness & Behavior dimension performed** — its findings carry a classification (implementation defect / plan gap / deliberate decision); if it was skipped, `## Coverage` states why (`devflow-review/correctness-guide.md` → When This Dimension May Be Skipped)
- [ ] **Coverage** section present — each dimension ran or was skipped with its reason; standards loaded in full; consumers read and scenarios walked; review path and diff signals; deterministic checks run or skipped; anything not covered. `devflow-ctl artifacts check review` enforces the section and the Correctness & Behavior entry
- [ ] **Every BLOCK finding has a specific suggestion** — actionable fix
- [ ] **Verdict** section present — ✅ APPROVED or 🔄 CHANGES REQUESTED with blocker count
- [ ] **Review Mode** declared — Cycle or Standalone
- [ ] **Reference artifact** path present — spec, plan, feature, refactor, or bug-fix document

## Knowledge Base (`docs/devflow/knowledge-base/learnings.md`) — type `learnings`

Validated by: **Finalizer** (Step 3), **every standalone agent's closing write-back** (standalone-execution.md §10) and **Intake Mode** (Step 4), via `devflow-ctl artifacts check learnings {path} --slug {slug}`.

- [ ] **By Topic** and **Cycle History** sections present
- [ ] A `### {slug} — {date}` entry for the cycle under Cycle History
- [ ] Every top-level lesson in that entry ends with a mark — `→ M{id}`, `→ E{n}` or `(project)` ([framework-memory.md](./framework-memory.md) → Capture, Marks)

## Session Context (`docs/devflow/session/{slug}/context.md`) — type `context`

Validated by: **Brainstormer** (Step 4) and **Feature Agent, Bug-Fixer, Refactorer** (after saving the Understanding Summary), via `devflow-ctl artifacts check context {path}`.

- [ ] **Definition of Done** with at least one criterion, each written `{criterion} → verify: test|command|manual — {observable result}` (a vague observable is warned, not failed)

## Standalone Agent Reports

Validated by: **each standalone agent**, via `devflow-ctl artifacts check {type} {path}`, before its Completion Protocol block. These mirror the lifecycle checks above but for the 10 standalone-only artifact types the CLI's `artifacts_required()` recognizes.

### Feature Report (`docs/devflow/features/*.md`) — type `feature`
- [ ] **Summary**, **Definition of Done**, **Files Changed**, **Tasks Completed**, **Tests**, **Self-Review**, **Critical Friend**
- [ ] **Definition of Done** table (feature, bugfix and refactor alike) has a **Verify** column, filled on every row with `test|command|manual — {observable result}`
- [ ] **Critical Friend** (feature, bugfix and refactor alike) — the Step 1.5 block copied from the conversation, with a `**Standards loaded:**` line naming each standard read in full; `security.md` and `design-principles.md` always appear, loaded or with the reason they were not ([critical-friend.md](./critical-friend.md) → Output Format)

### Bug-Fix Report (`docs/devflow/bug-fixes/*.md`) — type `bugfix`
- [ ] **Bug Report**, **Root Cause**, **Reproduction Test**, **Fix Applied**, **Verification**, **Definition of Done**, **Critical Friend**

### Refactor Report (`docs/devflow/refactors/*.md`) — type `refactor`
- [ ] **Scope**, **Changes Applied**, **Regression Guard**, **Definition of Done**, **Critical Friend**

### Performance Report (`docs/devflow/performance/*.md`) — type `perf`
- [ ] **Summary**, **Static Analysis Findings**, **Benchmark Results**, **Recommendations**

### Migration Report (`docs/devflow/migrations/*.md`) — type `migration`
- [ ] **Schema Changes**, **Migration Files Generated**, **Compatibility Analysis**, **Rollback Plan**

### Contract Report (`docs/devflow/contracts/*.md`) — type `contract`
- [ ] **Endpoints Validated**, **Contract Definition**, **Discrepancies**, **Coverage Summary**

### Documentation Report (`docs/devflow/documentation/*.md`) — type `docs`
- [ ] **Documentation Generated**, **Artifact Sources Used**

### Reverse Engineering Report (`docs/devflow/reverse/*.md`) — type `reverse`
- [ ] **Project Overview**, **Generated Artifacts**, **Stack Profile**, **Known Unknowns** (unconditional sections only — Quick mode omits API Endpoints/Dependencies/Tech Debt, so those are not required)

### Project Template (`docs/devflow/templates/project-architecture.md`) — type `templates`
- [ ] **Tech Stack**, **Layer Structure**, **Data Flow**, **Design Decisions**, **Common Patterns**, **Test Conventions**

### Tutorial Document (`docs/devflow/tutorial/*.md`) — type `tutorial`
- [ ] **What We Built**, **Cycle Summary**, **Files Created**, **Next Steps**

## Traceability Matrix (`docs/devflow/session/{slug}/traceability.md`)

Validated by: **Planner** (after generation), **Orchestrator** (Step 8 entry)

- [ ] **All DoD criteria** have at least 1 row
- [ ] **All Edge Cases** have at least 1 row
- [ ] **All Behavior Scenarios** (plan's Feature-Level Scenarios) have exactly 1 row with Source `Behavior Scenario`
- [ ] **Each row has** Source, Requirement, Task, Test File, Test Scenario
- [ ] **Coverage Summary** computed — totals per source
- [ ] **Uncovered Items** table — lists items with 0% coverage + justification

## Validation Rules

1. **Run BEFORE saving.** The agent producing the artifact validates before `create_file`.
2. **Missing required sections = BLOCK.** Do not save an incomplete artifact.
3. **Conditional sections** (UI, API, Stack Mode) are only required when the feature type matches.
4. **Empty tables are acceptable** for non-applicable sections (e.g., "No existing reusable components") — but the section must exist.
5. **The Orchestrator re-validates** at phase transitions: verify the artifact from the previous phase has all required sections before proceeding.
