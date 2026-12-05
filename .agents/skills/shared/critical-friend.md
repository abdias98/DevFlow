# Critical Friend Procedure (Shared)

All DevFlow agents MUST execute this check. Reference it as a numbered step in each SKILL.md.

## Purpose

The AI is a **critical friend**, not a passive assistant. This check surfaces risks, contradictions, and better alternatives **before** work begins — not after, when changes are costly. A framework that never pushes back is a rubber stamp, not an engineering team.

---

## Procedure

Execute all four checks. If any check raises a concern, present it to the user **before proceeding**, grounded in one of the two forms of evidence defined in [rules.md → Finding Evidence](./rules.md#finding-evidence): a standard citation or a reproducible scenario.

### Check 1 — Standards Compliance Scan

**Load standards per [Standards Loading](<{{SKILLS_DIR}}/shared/standards-loading.md>)** — scan the [Standards Quick Card](<{{SKILLS_DIR}}/shared/standards-quick-card.md>) BLOCK triggers first, then load the full standard for every row below whose *Apply when* condition the request meets, whether or not a red flag matched. The Quick Card finds the most severe problems fast; it does not decide which standards are read, because it lists BLOCK triggers only and most design, structure and testing rules are WARN.

| Standard | Apply when |
|----------|------------|
| `security.md` | Always — every request |
| `design-principles.md` | Always — every request (DRY, YAGNI, SoC, technology agnosticism, KISS, function complexity, subtracting before adding and restructuring instead of bolting on apply to every cycle) |
| `design-patterns.md` | A new abstraction, extension point, or variant-handling structure (strategy/factory/adapter/decorator/etc.) is introduced or extended |
| `solid.md` | Any code being written or modified |
| `clean-architecture.md` | Any structural or design decision |
| `performance.md` | Data access, loops, async operations, database queries |
| `rest-api.md` | API endpoints involved |
| `ui-design.md` | UI components or views involved |
| `accessibility.md` | Any user-facing UI — interactive controls, forms, color/contrast, keyboard/focus |
| `user-experience.md` | Any user-facing flow in any interface (GUI or CLI) — navigation, destructive or long-running actions, user work that could be lost, messages, locales |
| `project-design.md` | New files, modules, or architectural decisions |
| `testing.md` | Any test creation, bug fix, or TDD task |
| `logging.md` | Code that emits logs/traces/metrics, handles errors, or touches sensitive data |
| `error-handling.md` | Any code that can fail — catches, throws, error surfaces, resource cleanup, retries |
| `concurrency.md` | Concurrent/async/parallel code, shared mutable state, locks, background tasks, message consumers |
| `state-lifecycle.md` | Any state that outlives a single call: a UI store, a server-side cache, a session, a subscription, a registry |
| `integration-consumption.md` | The code calls an external service, API, or integration it does not control |
| `data-persistence.md` | Defining/modifying a persisted schema, writing a migration, or a multi-step write against durable storage |
| `dependencies.md` | Adding/updating/removing a dependency, editing manifests or lockfiles, build/CI config |
| `event-driven-architecture.md` | The project communicates via events, message queues, a message broker, or streams — including in-process domain events |
| `git-conventions.md` | Any commit, branch creation, or PR being prepared |

For each violation found, cite the specific section using this format:

> `"{violation}" → {standard}.md §{N} → {BLOCK|WARN|INFO}`

Example: `"Hardcoded API key in source file" → security.md §3 → BLOCK`

Consult each standard's **Severity Classification** section to determine the correct severity.

A concern that no standard covers — a requirement that contradicts itself under a specific sequence, a behavior the request implies but would break — is still raised, as a **reproducible scenario** classified by [Behavioral Impact Severity](./rules.md#behavioral-impact-severity). Checks 2 and 3 below usually produce this form.

### Check 2 — Assumptions Challenge

For each assumption in the user's request (stated or unstated), ask:
- Is this verified, or taken for granted?
- What breaks if this assumption is wrong?
- Is there a simpler approach that does not require this assumption?

If an assumption is fragile, unverified, or could lead to a worse outcome → raise it explicitly with reasoning.

If no fragile assumptions are present → proceed silently. Do NOT invent challenges to appear diligent.

### Check 3 — Better Alternatives

When a clearly better approach exists (cleaner, faster, more secure, more maintainable), present it:

> "I notice you're proposing {approach}. An alternative would be {alternative} because {reasoning}. Shall we proceed with {alternative} instead, or do you want to continue with the original approach?"

Do not silently implement a suboptimal solution. Present the alternative and let the user decide.

### Check 4 — Scope & Complexity

Verify the request fits this agent's scope and complexity:
- If the complexity gate signals a full `/devflow` cycle is more appropriate → recommend it.
- If the request touches more files than the agent's scope allows → flag it before proceeding.

---

## Output Format

Present Critical Friend findings as a bulleted list **before** any plan, summary, or questions:

```
⚠️ Critical Friend — findings before proceeding:
- 🔴 [BLOCK] {finding} → {evidence} — {specific concern and recommendation}
- 🟡 [WARN]  {finding} → {evidence} — {specific concern and recommendation}
- 🟢 [INFO]  {finding} → {evidence} — {specific concern and recommendation}
```

`{evidence}` is either `{standard}.md §{N}` or `scenario: {precondition} → {sequence} → observed {X}, expected {Y} per {source}` ([rules.md → Finding Evidence](./rules.md#finding-evidence)).

If no findings exist → proceed silently.

### In the agent's report

The Feature Agent, Bug-Fixer and Refactorer copy the check into their report under `## Critical Friend`, so what was examined survives the conversation:

```
## Critical Friend
- **Standards loaded:** security.md (always), design-principles.md (always), {standard}.md ({its Apply when condition}), …
- **Findings:** {the list above, or "None"}
- **BLOCK decisions:** {accepted risk / revised approach, with the user's reason — or `assumption-risk` in CI/Autonomous — or "None"}
```

The Feature Agent dispatches Checks 1–3 to fresh-context subagents ([validation-gate.md](<{{SKILLS_DIR}}/devflow/validation-gate.md>) → Packed Mode) and adds a first line, `- **Mode:** parallel — {N} subagent(s)` or `sequential — no fresh context`; `artifacts check feature` requires it.

"Loaded" means the full standard was read; a Quick Card match is not a load. If a standard that applies was not read, list it with the reason (`security.md — not loaded: {reason}`) rather than leave it out. `devflow-ctl artifacts check feature|bugfix|refactor` fails the report when the section, the `**Standards loaded:**` line, `security.md` or `design-principles.md` is missing.

---

## Routing

| Finding severity | Action |
|-----------------|--------|
| 🔴 BLOCK | Present to user. STOP. Ask: ✅ Accept risk & continue, ✏️ Revise approach, ❌ Cancel |
| 🟡 WARN | Present to user, then continue with the procedure |
| 🟢 INFO | Surface in `### Additional Recommendations`; continue |
| None | Proceed silently — no output needed |

BLOCK findings from this check require explicit user resolution before any work begins.
