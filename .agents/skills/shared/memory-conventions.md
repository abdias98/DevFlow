# DevFlow — Memory Conventions

> **Note on examples:** All paths, file names, and technology examples in this document are illustrative. Replace them with the actual stack, conventions, and tools detected for the project.

These conventions define where and how DevFlow agents persist state and artifacts. Every SKILL.md and `rules.md` references this file.

---

## Session Memory (Transient)

These files live only for the duration of a DevFlow session. They are not versioned and may be cleaned up after the feature is complete.

**Path:** `docs/devflow/session/{slug}/` — the ONLY location for session state (`context.md`, `phase-state.md`, `test-registry.md`, `traceability.md`, `validation-report.md`, and `validation-dimensions/` with the Validation Gate's findings files). `devflow-ctl` is the enforcement engine for gates, scope, iteration limits, and locks, and it only ever reads and writes `docs/devflow/session/{slug}/phase-state.md` — a session split across two possible locations would mean the CLI and the agent disagree about what state exists.

> **If `/memories/` is available in the editor,** an agent MAY use it as an optional, read-only cache for its own convenience (e.g. remembering a detail across a very long session) — but it is NEVER a store for `phase-state.md`, `context.md`, or any file `devflow-ctl` reads or writes. Session state lives at the path above, unconditionally.

> **Agents MUST ensure the target directory exists** before writing session files. Use available tools to create the directory if missing.

| File | Purpose | Written by |
|------|---------|------------|
| `context.md` | Problem statement, constraints, DoD, tech stack, Stack Mode, Environment Capabilities | Brainstormer, Architect, Planner, Orchestrator |
| `phase-state.md` | Current phase, checklist, iteration counter/log | All agents |
| `test-registry.md` | Test names, status (FAIL/PASS), files created | Implementer, Tester |
| `traceability.md` | Cross-reference: requirements → spec → tasks → tests → files | Planner, Implementer |
| `evidence.md` + `evidence/` | Evidence ledger: each test/lint/build run (or user-pasted output) with source, exit code, working-tree hash and log | `devflow-ctl evidence` only — never edited by hand |
| `autonomous-log.md` | Async checkpoints (autonomous mode only) — append-only, per-phase progress | Orchestrator |
| `send-to-user.md` | Messages requiring user action (autonomous mode only) — BLOCKs, iteration limits, deliverable-ready | Orchestrator |

### `context.md` format

```markdown
# DevFlow Context

**Request:** {user's original request}
**Slug:** {feature-slug}
**Feature Type:** {web frontend | backend | fullstack | mobile | CLI | library}
**Stack Mode:** {yes | no}   <!-- "yes" to split work into stacked branches/PRs per architectural layer (set by the Planner); "no" for a single-branch PR -->
**Selected Mockup:** {filename, if applicable}

## Stack Profile

| Key | Value |
|-----|-------|
| **Language** | {TypeScript \| Python \| Go \| C# \| Java \| PHP \| Ruby \| Kotlin \| ...} |
| **Runtime** | {Node.js 20 \| Python 3.12 \| .NET 8 \| Go 1.22 \| ...} |
| **Framework** | {Next.js 14 \| Django 5 \| ASP.NET Core \| Spring Boot 3 \| Laravel 11 \| ...} |
| **Database** | {PostgreSQL \| MySQL \| SQLite \| MongoDB \| DynamoDB \| Redis \| ...} |
| **Package Manager** | {npm \| pnpm \| yarn \| pip \| poetry \| go mod \| nuget \| composer \| bundler \| ...} |
| **Test Runner** | {Jest \| Vitest \| pytest \| go test \| xUnit \| JUnit \| PHPUnit \| RSpec \| ...} |
| **Test Command** | {npm test \| pnpm test \| pytest \| go test ./... \| dotnet test \| mvn test \| ...} |
| **Test Command (single file)** | {npm exec jest {file} \| pytest {file} \| go test {package} \| dotnet test --filter {name} \| ...} |
| **Unit Test Command** | {npm exec jest {file} \| pytest {file} -m unit \| go test {package} \| ...} *(optional — same as single file if not differentiated)* |
| **Integration Test Command** | {npm exec jest --testPathPattern integration \| pytest -m integration \| ...} *(optional)* |
| **E2E Test Command** | {npx cypress run \| npx playwright test \| ...} *(optional — omit if no E2E tests)* |
| **Build Command** | {npm run build \| go build \| dotnet build \| mvn package \| ...} |
| **Lint Command** | {npm run lint \| eslint . \| flake8 \| golangci-lint run \| ...} |
| **Typecheck Command** | {npm run typecheck \| tsc --noEmit \| mypy src \| pyright \| ...} *(optional — omit if the language or project has no separate type check)* |
| **Format Command** | {npx prettier --write {files} \| black {files} \| gofmt -w {files} \| rustfmt {files} \| ...} *(optional — MUST contain the `{files}` placeholder: it is run only on the changed files the session may edit, so a command without it is never run in write mode)* |
| **Complexity Command** | {the project's complexity gate — lizard, radon + xenon, gocyclo, a CRAP tool, ... — configured to exit non-zero over the project's threshold} *(optional — leave empty if the project has none or its linter already enforces complexity; may take `{files}`)* |
| **Duplication Command** | {the project's duplication gate — jscpd, PMD CPD, dupl, ... — configured to exit non-zero over the project's threshold} *(optional — leave empty if the project has none; may take `{files}`)* |
| **Mutation Command** | {the project's mutation run, limited to changed code — Stryker (incremental), PIT (scm/diff mode), mutmut, cargo-mutants (in-diff), ... — configured to exit non-zero under the project's score} *(optional — leave empty if the project has none; never a whole-project run; may take `{files}`)* |
| **Audit Command** | {npm audit \| pnpm audit \| pip-audit \| safety check \| owasp dependency-check \| cargo audit \| ...} *(optional — omit if no audit tool configured)* |
| **Watch Command** | {npm run dev \| next dev \| vite \| python manage.py runserver \| go run . \| air \| ...} |
| **Source Root** | {src/ \| app/ \| lib/ \| cmd/ \| ...} |
| **Test Root** | {tests/ \| __tests__/ \| test/ \| spec/ \| ...} |
| **Test Utilities** | {e.g., factories in tests/factories/, fixtures in tests/fixtures/} |

> **Monorepo:** When the workspace contains multiple packages (e.g., Nx, Turborepo, Lerna, pnpm workspaces), replace `## Stack Profile` with `## Stack Profiles` below. Each package gets its own profile entry. Downstream agents select the relevant profile based on the feature scope.
> 
> **Multi-language:** `## Stack Profiles` supports different languages per package (e.g., TypeScript frontend + Python backend in the same cycle). Each profile entry defines its own Language, Framework, Test Command, etc. A fullstack feature simply references both profiles.

### `## Stack Profiles` (monorepo only)

```markdown
## Stack Profiles

**Monorepo Tool:** {Nx \| Turborepo \| Lerna \| pnpm workspaces \| yarn workspaces \| Rush \| none}
**Package Manager:** {pnpm \| yarn \| npm \| ...}
**Workspace Root:** {./}

### Workspace root
{Common config: workspace scripts, lint, format, shared tooling}

### {packages/frontend}
| Key | Value |
|-----|-------|
| **Language** | TypeScript |
| **Framework** | Next.js 14 |
| **Test Command** | pnpm --filter frontend test |
| **Test Command (single file)** | pnpm --filter frontend exec jest {file} |
| **Source Root** | packages/frontend/src/ |
| **Test Root** | packages/frontend/__tests__/ |

### {packages/api}
| Key | Value |
|-----|-------|
| **Language** | TypeScript |
| **Runtime** | Node.js 20 |
| **Framework** | Express |
| **Test Command** | pnpm --filter api test |
| **Test Command (single file)** | pnpm --filter api exec jest {file} |
| **Source Root** | packages/api/src/ |
| **Test Root** | packages/api/__tests__/ |

{Repeat for each package affected by the feature}
```

## Goal
{One-sentence summary}

## Definition of Done
> Universal criteria (lint, build, tests, no BLOCKs) from [dod-template.md](./dod-template.md) apply automatically.
- {feature-specific criterion 1}
- {feature-specific criterion 2}

## Constraints
- {constraint 1}

## Edge Cases
- {edge case 1}

## Assumptions
- {assumption 1}

## Impact
- **Modifies existing behavior:** {yes | no}
- **Affected features:** {list}

## AGENTS.md Context
{Extracted data from AGENTS.md, if found}

## DESIGN.md Guidelines
{Extracted project-specific design guidelines from DESIGN.md, if found}

## Architect Findings
{Key discoveries from codebase exploration}

## Environment Capabilities

> Recorded by the Orchestrator at Step 0 from `devflow-ctl capabilities`. See [environment-probe.md](./environment-probe.md).

| Primitive | Available | Impact |
|-----------|-----------|--------|
| subagents | {yes \| no \| unknown} | {Parallel patterns active / sequential fallback} |
| vision | {yes \| no \| unknown} | {Visual verification active / code-only} |
| terminal | {yes \| no \| unknown} | {Standard/CI/Autonomous modes available / Pair mode forced} |
| filesystem | {yes \| no \| unknown} | {Knowledge base + artifacts active / hard stop if no} |
```

### `phase-state.md` format

The file has two parts: a **machine-readable YAML frontmatter** managed exclusively through `devflow-ctl` (see [rules.md](./rules.md) → Deterministic Enforcement), and a **human-readable markdown body** that agents update as a session log.

```yaml
---
devflow: 1                      # schema version
slug: {feature-slug}
mode: lifecycle                 # lifecycle | feature | refactor | bug-fix | ...
phase: 1                        # current phase (lifecycle: 1-8, sequential)
pair_mode: false
rigor: standard                 # light | standard | deep | maximum — set by the Planner based on task complexity
branch: none                    # set at the Confirmation Gate
locked_by: Orchestrator         # agent name | none — `init` sets the agent that owns the mode (Feature Agent, Refactorer, ...)
locked_since: 2026-06-11T10:30:00Z
gates:                          # lifecycle: validation + confirmation; standalone: plan_approval
  validation: pending           # pending | passed | blocked | accepted-risks
  confirmation: pending         # pending | approved | rejected
scope:                          # declared scope globs (standalone agents; optional in lifecycle)
  - src/auth/**
iterations:                     # loop counters, incremented via `devflow-ctl iterate`
  implement_review: 0
checkpoints:                    # rollback SHAs, recorded via `devflow-ctl checkpoint set`
  pre-phase-1: {sha}
---
```

**Rules for the frontmatter:**

1. Created by `devflow-ctl init` — never write it by hand.
2. State changes go through `devflow-ctl` subcommands (`gate set`, `config set`, `iterate`, `lock`, `checkpoint set`). The CLI rejects illegal transitions (e.g., approving the Confirmation Gate while the Validation Gate is blocked).
3. The markdown body below the frontmatter remains free-form for the human log (Completed Phases, Iteration Log, Escalation Log) and is still edited by agents directly. `init --mode lifecycle` writes the Completed Phases list unticked; each phase ticks its own line.

```markdown
# DevFlow Phase State

## Completed Phases
- [x] Phase 1: Brainstormer — context saved
- [x] Phase 2: Validation Gate — validation-report.md
- [x] Phase 3: Architect — `docs/devflow/specs/{filename}`
- [x] Phase 4: Planner — `docs/devflow/plans/{filename}`
- [ ] Phase 5: Implementer
- [ ] Phase 6: Reviewer
- [ ] Phase 7: Debugger (conditional)
- [ ] Phase 8: Finalizer

## Iteration Log
| # | From | To | Reason |
|---|------|----|--------|
| 1 | Reviewer | Implementer | BLOCK: {reason} |

## Escalation Log
> Documented by the Orchestrator when iteration limits are exhausted and the user is asked to decide.

| # | Phases | Trigger | Attempts | Root Cause | User Decision |
|---|--------|---------|:--------:|------------|---------------|
| 1 | Implementer ↔ Debugger | Test still failing | 3 | NullReference at auth.ts:42 | Simplify scope |
| 2 | Planner revision | User requests changes | 2 | Ambiguous API contract | Redesign spec |
```

> **Iteration counters and rollback checkpoints** live in the frontmatter (`iterations:` and `checkpoints:`) and are managed via `devflow-ctl iterate` and `devflow-ctl checkpoint set` — they are no longer markdown tables. Rollback SHAs protect: Pre-Phase 1 (baseline), Pre-Phase 5 (before implementation), Pre-Phase 7 (before debug fixes). NEVER execute `git reset` — tell the user the command.

### `test-registry.md` format

```markdown
# DevFlow Test Registry

| Test File | Test Name | Initial | Current | Notes |
|-----------|-----------|---------|---------|-------|
| `path/to/test.ts` | should {behavior} | FAIL | PASS | {note} |
```

## Persistent Artifacts (Versioned)

**Path:** `docs/devflow/`

| Directory | Content | Naming |
|-----------|---------|--------|
| `specs/` | Architecture specs | `YYYY-MM-DD-{slug}-design.md` |
| `plans/` | Implementation plans | `YYYY-MM-DD-{slug}.md` |
| `mockups/` | HTML wireframe mockups | `YYYY-MM-DD-{slug}-mockup[-A\|-B\|-C].html` |
| `reviews/` | Code review findings | `YYYY-MM-DD-{slug}-review.md` |
| `summaries/` | Cycle completion summaries (Finalizer); also where `autonomous-log.md`/`send-to-user.md` are archived if autonomous mode was active | `YYYY-MM-DD-{slug}-summary.md`, `-autonomous-log.md`, `-send-to-user.md` |
| `debug-logs/` | Root cause analysis | `YYYY-MM-DD-{slug}-debug.md` |
| `refactors/` | Refactoring summaries | `YYYY-MM-DD-{slug}-refactor.md` |
| `bug-fixes/` | Bug fix reports | `YYYY-MM-DD-{slug}-bugfix.md` |
| `features/` | Lightweight feature docs | `YYYY-MM-DD-{slug}-feature.md` |
| `performance/` | Performance analysis reports | `YYYY-MM-DD-{slug}-perf.md` |
| `migrations/` | Database migration reports + files | `YYYY-MM-DD-{slug}-migration.md` |
| `contracts/` | API contract validation reports | `YYYY-MM-DD-{slug}-contract.md` |
| `documentation/` | Documentation generation reports | `YYYY-MM-DD-{slug}-docs.md` |
| `templates/` | Project-specific architecture templates (generated) | `project-architecture.md` |
| `tutorial/` | Tutorial + cheat sheet for new users | `YYYY-MM-DD-{slug}-tutorial.md` |
| `reverse/` | Reverse engineering analysis reports | `YYYY-MM-DD-{slug}-reverse-design.md` |
| `metrics/` | Cycle quality metrics + aggregate trends | `YYYY-MM-DD-{slug}-metrics.md` |
| `knowledge-base/` | Cross-cycle learnings, patterns, and anti-patterns of **this project** (read one topic with `devflow-ctl knowledge query --topic <t>`; cross-project lessons go to the framework memory — see below). Two sections: `## By Topic` (what agents read) and `## Cycle History` (one `### {slug} — {date}` entry per cycle); every lesson ends with a mark saying where it went ([framework-memory.md](./framework-memory.md) → Capture, Marks) — `devflow-ctl artifacts check learnings` enforces both. **The file is a view**: the lessons live in the project's knowledge store, outside the project (`$DEVFLOW_HOME/memory/registry/projects/{project id}/knowledge/`, the same on every branch, clone and worktree), because `docs/devflow/` often lives uncommitted on one branch. Agents edit the file as usual and run `devflow-ctl knowledge sync`, which takes the edits into the store and re-renders the file; `init` renders it at the start of every cycle; `knowledge list`/`query` read the store. A file not rendered from the current store — a stale branch, another machine, one written by hand — only adds the entries the store lacks, never overwrites it. Committing the file is the user's call. The same store keeps `standards-profile.md` and `escapes.md` (below) | `learnings.md` (appended per cycle) |
| `knowledge-base/framework-memory.md` | **Generated** view of the framework memory for this project — lessons learned here (with their cycles) and lessons from other projects that apply — written by `devflow-ctl memory sync`, never by hand. Committing it is the user's decision | single file, regenerated |
| `backlog/` | Deferred findings from the Outside zone (rules.md → Scope-Locking — Three Zones) — never cleaned at session end, read by the Brainstormer/Architect of the next cycle touching the same area | `deferred.md` (appended per finding, via `devflow-ctl backlog add`) |

**What survives an uncommitted `docs/devflow/`.** Four files hold what DevFlow knows about a project across cycles: `knowledge-base/learnings.md`, `knowledge-base/standards-profile.md`, `knowledge-base/escapes.md` and `backlog/deferred.md`. Each is a **view** of its copy in the project store (`$DEVFLOW_HOME/memory/registry/projects/{project id}/knowledge/`, local and never shared), marked with the store and revision it was rendered from, and written again when it is missing. `escape add` and `backlog add` write through the store; agents edit `learnings.md` and `standards-profile.md` as usual and run `devflow-ctl knowledge sync`, which `init` also runs at every cycle start. A view not rendered from the current revision (a stale branch, another machine, a hand edit) never overwrites the store: a ledger adds the rows the store lacks — with a new id when its id is taken — and a document is kept aside as `{file}.unsynced` for the user to reconcile.

## Framework Memory (Cross-Project)

`docs/devflow/knowledge-base/` is **project** memory. Lessons about how DevFlow itself works — escapes the framework's layers let through, user corrections at gates, Reviewer false positives, process friction, stack patterns that hold across projects — go to the **framework memory store** outside the project (`$DEVFLOW_HOME/memory/`, default `~/.local/share/devflow/memory/`), always through `devflow-ctl memory`. Store layout, entry format, privacy rules and precedence: [framework-memory.md](./framework-memory.md).

## Memory Rules

1. **Before starting any phase**, read all relevant session memory files (`context.md`, `phase-state.md`, `test-registry.md`).
2. **After completing any phase**, update `phase-state.md`:
   - Mark the completed phase with `[x]`.
   - Update `Current Phase` to the next number.
   - Add a `Last Updated` timestamp.
3. **At cycle end** (Finalizer completes):
   - Clean session memory by deleting all files in the session memory path (`docs/devflow/session/{slug}/`).
   - Confirm all persistent artifacts are saved.
4. **All sub-agents read from and write to the SAME memory** — this is how they communicate. Do not create separate session files for different agents.

## Memory Locking

Session memory is shared across agents. A lightweight lock in `phase-state.md` prevents concurrent writes.

### Lock format (in `phase-state.md` frontmatter)
```yaml
locked_by: {agent name | none}
locked_since: {ISO timestamp | —}
```

> Manage the lock with `devflow-ctl lock check | acquire {agent} | release` — the CLI applies the rules below deterministically (including stale-lock detection).

### Lock rules
1. **Check before reading/writing:** Every agent MUST read `phase-state.md` first. If `Locked By` is set to a different agent **outside the current cycle**, STOP and inform the user: *"Session memory is locked by {agent}. A DevFlow cycle is active for '{feature}'. Wait for it to complete or start a new session."*
2. **Acquire lock:** The Orchestrator sets `Locked By` and `Locked Since` when starting a new cycle (Step 0). The lock stays active for the entire cycle duration.
3. **Lock scope — per cycle, not per agent:** The lock is owned by the Orchestrator on behalf of the entire lifecycle cycle. Sub-agents invoked by the Orchestrator (Brainstormer, Architect, Planner, Implementer, Reviewer, Debugger, Finalizer) may read and write session memory under the Orchestrator's lock — they are part of the same cycle and do not re-acquire it individually.
4. **Release lock:** The Orchestrator clears the lock (`Locked By: none`, `Locked Since: —`) when the cycle completes (Step 8) or is cancelled.
5. **Stale lock detection:** If `Locked Since` is more than 30 minutes old and no phase progress has been made, the lock is stale. Any agent may break it after informing the user: *"A stale lock from {agent} ({N} min ago) was detected. Breaking lock and proceeding."*
6. **Standalone agents:** Before writing to session memory, check the lock. If locked by a lifecycle agent (Orchestrator), do NOT write — report to user and suggest waiting or starting a new session.