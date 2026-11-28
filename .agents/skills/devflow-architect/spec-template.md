# Spec Document Template

The spec document saved to `docs/devflow/specs/YYYY-MM-DD-{slug}-design.md` MUST include these sections:

## Required Sections

### Spec Digest

> **Purpose:** a 10-20 line structured summary that downstream agents (Planner, Implementer, Reviewer) read FIRST. If the digest answers their questions, they skip reading the full spec. If it raises questions, they read the specific full section. Saves ~60-80% of spec read cost.

```markdown
## Spec Digest
- **Components:** {list of new/modified components}
- **Data flow:** {Request → Middleware → Service → Repository → DB}
- **Key decisions:** {2-3 most important design decisions with one-line rationale}
- **Risk:** {HIGH/MEDIUM/LOW — one-line summary}
- **Test strategy:** {unit/integration/e2e — one line}
- **API changes:** {endpoints added/modified, or "none"}
- **UI changes:** {components added/modified, or "none"}
- **Stateful units:** {units in the State & Interaction Matrix, or "none — stateless"}
- **Design fit:** {fits | needs-restructure — one line}
```

### Context
Business problem and why the feature exists.

### Design Fit

**Required** ([design-principles.md §13](<{{SKILLS_DIR}}/shared/standards/design-principles.md>)). Does the requirement fit the current design, or does the design need reshaping first?

**Verdict:** {fits | needs-restructure} — {one line: why}

If `needs-restructure`:
- **Target:** what would have been built had this requirement existed from the start.
- **Preparatory refactor:** the behavior-preserving steps that get there, in order, each provable with the existing tests green before and after. The Planner schedules them as the first tasks.
- **What it removes:** branches, flags or code the new shape makes unnecessary ([design-principles.md §12](<{{SKILLS_DIR}}/shared/standards/design-principles.md>)).

Keep exactly one verdict word on the `**Verdict:**` line — `devflow-ctl artifacts check spec` fails a missing or ambiguous one, and `artifacts check plan --spec` fails a `needs-restructure` plan with no preparatory-refactor task.

### Architecture
High-level system design with data flow. Components, data structures, interfaces, and how data moves through layers.

### Domain Glossary

**Required** ([clean-architecture.md §12](<{{SKILLS_DIR}}/shared/standards/clean-architecture.md>)). The domain terms this feature introduces or changes, so the code uses the problem's language — one term, one concept.

| Term | Definition (in the domain's words) | Name in code |
|------|------------------------------------|--------------|

Or exactly `N/A — no new domain terms` when the feature introduces none.

### Data Structures
Complete definitions using the detected stack's terminology and naming conventions. Include code snippets.

**Illegal states the model prevents:** {the states the domain forbids and how the types make them impossible to construct — e.g. a status enum instead of three booleans — or "N/A"} ([clean-architecture.md §12](<{{SKILLS_DIR}}/shared/standards/clean-architecture.md>)). **Parse point:** {where each entry of outside data becomes a domain type} ([clean-architecture.md §13](<{{SKILLS_DIR}}/shared/standards/clean-architecture.md>)).

### Reusability Decisions

| Existing component | Current purpose | Reusable for | Decision | Justification |
|--------------------|-----------------|--------------|----------|---------------|

### Impact Analysis

From `devflow-ctl scope impact` (exploration-guide.md sub-step 9) — one row per existing component the design modifies:

| Component | Dependents (who calls it) | Likely coherence change needed? | Notes |
|-----------|---------------------------|----------------------------------|-------|

If the design introduces no changes to existing files, state "N/A — no existing components modified" instead of an empty table.

### Concurrency Strategy *(if `concurrency.md` applies — shared mutable state, race-prone operations, background/async work)*

The mechanism chosen to make the critical invariant(s) safe under concurrent access, stated explicitly rather than left implicit in the code:

| Invariant to protect | Mechanism (lock / conditional-update / queue / actor / other) | Why this one, not the alternatives | Failure mode if violated |
|-----------------------|------------------------------------------------------------|-------------------------------------|---------------------------|

Per `concurrency.md` §2: prefer a conditional/compare-and-set update at the data-store level over an in-process lock whenever the invariant must hold across multiple processes/workers — an in-memory lock only protects a single process. State which one applies here and why. This decision flows into Test Architecture below: a critical concurrency invariant requires a real concurrency test (see `concurrency.md` §2), not only a sequential unit test.

If the feature has no shared mutable state or race-prone operation, state "N/A — no concurrency-sensitive invariant" instead of an empty table.

### State & Interaction Matrix

**Required.** For every stateful unit the design adds or changes (UI component or view with state, service/store holding state, workflow or state machine, job, consumer, cache): states × events → observable expected result, each row with its source (DoD, Edge Case, Behavior Scenario from `context.md`, spec section, or existing convention). Cover the normal transitions and every [Transition Prompt](<{{SKILLS_DIR}}/shared/behavior-scenarios.md>) the unit can exhibit — change while in flight, repetition, order, interruption, partial failure, reset vs keep, other actors.

| # | Unit | State (before) | Event | Expected result | Source |
|---|------|----------------|-------|-----------------|--------|

If the design has no stateful unit, write exactly `N/A — stateless: {one-line reason}`. An empty section fails `devflow-ctl artifacts check spec`.

### Test Architecture

| Layer/Area | Test types used | Tool | Available utilities | Reference test |
|------------|-----------------|------|---------------------|----------------|

### User Experience *(if user-facing — GUI or command line)*

The Design-Time Decisions of `user-experience.md §16`, decided here before any code, from `context.md` → Context of Use. The Standards Applied row for `user-experience.md` points to this section. Write `N/A — no user-facing interface` otherwise.

| Decision | Value |
|----------|-------|
| Context of use | {users · goal and main task · environment · interface: GUI / command line / both} |
| Flow | {the steps of the main task; where the person can go back or leave} |
| Addressable views | {views with their own URL or deep link, and the state they carry — or N/A} |
| Destructive actions | {each action → undo / confirmation / typed confirmation} |
| Work protection | {what can be lost → unsaved-changes warning / draft / recovery after re-login} |
| Long operations | {operations that can exceed ~1 s / ~10 s → feedback, cancel, completion notice} |
| Locales | {supported locales; plural rules, translation room, right-to-left — or single locale} |
| Command-line contract | {commands, flags, output formats (`--json`/`--plain`), exit codes — or N/A} |

### UI Mockups *(if frontend feature)*
ASCII wireframes with component annotations using the detected stack's syntax. Include: default state, loading state, error state, empty state — plus every state the State & Interaction Matrix defines for the component (e.g., the state shown while a new selection loads, or after a failure following a success).

### API Contract *(if backend/API feature)*

One block per endpoint added or changed — the decisions of `rest-api.md §15`, made here before any code. `devflow-ctl artifacts check spec` fails a block without **Auth**, a **Success** with a 2xx status, or **Errors** with at least one 4xx status; write `N/A — {reason}` when the feature has no HTTP endpoints.

#### {METHOD} /api/v{version}/{resource}
| Field | Value |
|-------|-------|
| Auth | {who may call it — detect from project, e.g. Bearer with scope `orders:write`} |
| Request | {body / query shape, or —} |
| Success | {status} → {response shape} |
| Errors | {status} {when} · {status} {error body} … (every error the operation can produce, `rest-api.md §3`, §7) |
| Idempotency | {Idempotency-Key / naturally idempotent / N/A — reason} |

**GraphQL** *(if project uses GraphQL)*: operation name, input variables, returned fields.

### Risk Assessment

| Risk | Level | Mitigation |
|------|-------|------------|
| {description} | 🔴 HIGH / 🟡 MEDIUM / 🟢 LOW | {how to reduce it} |

### Rollback Strategy *(for HIGH-risk changes)*
Steps to undo migration/revert API, restore previous behavior, verify rollback succeeded.

### Performance Budget *(if performance-sensitive)*

| Metric | Target | Current Baseline |
|--------|--------|------------------|

### Standards Applied

**Required.** One row per standard whose domain the design applies to ([standards-loading.md](<{{SKILLS_DIR}}/shared/standards-loading.md>)) — `design-principles.md` always applies. For each, record the decisions its **Design-Time Decisions** section asks for, and where in this spec they are materialized. This is how a standard reaches the plan and the code instead of only the review.

| Standard | Why it applies (domain signal) | Decisions taken (from its Design-Time Decisions) | Where in this spec |
|----------|--------------------------------|---------------------------------------------------|--------------------|
| `design-principles.md` | production code changes | {single owner per rule, what is deliberately not built, simplest sufficient design, design fit, what the change removes, complexity budget} | Design Fit, Reusability Decisions, Design Decisions |

A standard whose decisions already have a dedicated section (e.g. `concurrency.md` → Concurrency Strategy, `rest-api.md` → API Contract) gets a row that points there instead of repeating it. An empty table fails `devflow-ctl artifacts check spec`.

### Design Decisions

| Decision | Alternatives | Reasoning |
|----------|-------------|-----------|

### Constraints
Technical or business limitations.

## Auth Detection

Detect from the project — never assume:
- Laravel Sanctum (token/web mode)
- Passport, next-auth, Clerk, Auth0, Supabase Auth
- API Key header/query param
- No auth → state explicitly
