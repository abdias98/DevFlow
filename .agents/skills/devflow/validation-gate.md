# Validation Gate — Dimensions and Dispatch (Phase 2)

> **Owner:** the Orchestrator ([SKILL.md](<{{SKILLS_DIR}}/devflow/SKILL.md>) → Step 2). This file is the single definition of how the gate is split; the Orchestrator's procedure references it and does not restate it.

The Validation Gate challenges the request **before** anything is designed. It is split into independent dimensions that run as subagents following the [canonical pattern](<{{SKILLS_DIR}}/shared/parallel-subagents.md>), for three reasons:

1. **Fresh context.** The agent that ran the Brainstormer conversation is the one least able to see what that conversation took for granted. No dimension sees the conversation; each judges the written request.
2. **Bounded standards.** Every applicable standard in one context gave the last ones the most superficial reading — the problem the Reviewer solved with at most 5 standards per subagent. The same cap applies here.
3. **Cost.** A standard loaded in the main thread is re-read on every later call of the cycle (100+ calls in a measured cycle); one loaded in a subagent is paid only for that subagent's few calls, and only the findings come back.

What makes a finding valid and how severe it is are defined once, in [rules.md → Finding Evidence](<{{SKILLS_DIR}}/shared/rules.md>). When each standard is loaded is defined in [standards-loading.md](<{{SKILLS_DIR}}/shared/standards-loading.md>). Neither is restated here.

---

## The Request Artifact

Each dimension judges one **request artifact**: the written statement of what is being asked. The dimensions name it only in the abstract, so another caller can reuse them with its own artifact.

| Caller | Request artifact |
|--------|------------------|
| Validation Gate (Phase 2) | `docs/devflow/session/{slug}/context.md` — the Brainstormer's output. The gate writes nothing into it until the gate is resolved ([SKILL.md](<{{SKILLS_DIR}}/devflow/SKILL.md>) → Step 2), so a re-validation reads the revised request, not the previous pass's findings |

The request artifact never holds a secret: the Brainstormer replaces any key, token or password from the request with `[secret removed]`. That it was pasted is still a finding (V1), but a scanner will not see it — `devflow-ctl scan secrets` only reads files.

---

## Dimensions

**V1, V2 and V3 always run.** A V4 group runs only when its trigger is met; when unsure whether it is, run it ([standards-loading.md](<{{SKILLS_DIR}}/shared/standards-loading.md>), rule 4).

| Dimension | Judges | Standards loaded | Reads | Does NOT read |
|-----------|--------|------------------|-------|---------------|
| **V1 — Security & Safety** | Security risks the request creates or leaves open: secrets, authentication and authorization, input reaching commands or queries, sensitive data, failure surfaces; interprets the `devflow-ctl scan all` output the Orchestrator passes in | [Security](<{{SKILLS_DIR}}/shared/standards/security.md>), [Error Handling](<{{SKILLS_DIR}}/shared/standards/error-handling.md>) *(if the request performs anything that can fail)* | The request artifact; the scan output; the environment facts in the brief | Source code; the conversation with the user; other dimensions' output |
| **V2 — Architecture & Design** | Architecture risks (coupling, layering, scale, fit with the current design) and better alternatives | [Design Principles](<{{SKILLS_DIR}}/shared/standards/design-principles.md>), [SOLID](<{{SKILLS_DIR}}/shared/standards/solid.md>), [Clean Architecture](<{{SKILLS_DIR}}/shared/standards/clean-architecture.md>), [Project Design](<{{SKILLS_DIR}}/shared/standards/project-design.md>) | The request artifact; `AGENTS.md`; `docs/devflow/knowledge-base/learnings.md` and `standards-profile.md` if they exist | Source code; the conversation with the user; other dimensions' output |
| **V3 — Requirements Consistency** *(blind)* | Whether the goal is achievable within the constraints, fragile assumptions, contradictions between requirements, Definition of Done criteria that cannot be verified, Behavior Scenarios the request implies but does not state. Findings are scenarios traced to sections of the request artifact | None — scenario-backed findings; reads [behavior-scenarios.md](<{{SKILLS_DIR}}/shared/behavior-scenarios.md>) for the Transition Prompts | **Only** the request artifact | Source code; the conversation with the user; standards; other dimensions' output |
| **V4 — Domain** *(conditional — one per group below)* | The domain rules of its group the request touches | See the group table | The request artifact | Source code; the conversation with the user; other dimensions' output |

| Group | Trigger (in the request artifact) | Standards loaded |
|-------|-----------------------------------|------------------|
| **V4a — Interfaces** | An HTTP/RPC endpoint, an event, message or queue, or a call to an external service or API | [REST API](<{{SKILLS_DIR}}/shared/standards/rest-api.md>) *(if endpoints)*, [Event-Driven Architecture](<{{SKILLS_DIR}}/shared/standards/event-driven-architecture.md>) *(if events, queues or streams)*, [Integration Consumption](<{{SKILLS_DIR}}/shared/standards/integration-consumption.md>) *(if an external integration)* |
| **V4b — Presentation** | A Context of Use other than "N/A", or a web, mobile, desktop or CLI feature type | [UI Design](<{{SKILLS_DIR}}/shared/standards/ui-design.md>) *(if GUI)*, [Accessibility](<{{SKILLS_DIR}}/shared/standards/accessibility.md>) *(if GUI)*, [User Experience](<{{SKILLS_DIR}}/shared/standards/user-experience.md>) |
| **V4c — Data & State** | Data kept beyond a request — durable or in memory — or a migration, a cache, session or other state that outlives a call, asynchronous or concurrent work, or a volume or latency constraint | [Data Persistence](<{{SKILLS_DIR}}/shared/standards/data-persistence.md>), [State & Data Lifecycle](<{{SKILLS_DIR}}/shared/standards/state-lifecycle.md>), [Concurrency](<{{SKILLS_DIR}}/shared/standards/concurrency.md>), [Performance](<{{SKILLS_DIR}}/shared/standards/performance.md>) *(each only if its signal is present)* |
| **V4d — Operations** | Logs, traces or metrics, or a new or changed dependency | [Logging](<{{SKILLS_DIR}}/shared/standards/logging.md>) *(if logs)*, [Dependencies](<{{SKILLS_DIR}}/shared/standards/dependencies.md>) *(if dependencies)* |

---

## Section Ownership

Each item of the [Validation Gate checklist](<{{SKILLS_DIR}}/shared/artifact-checklist.md>) has exactly one owner. A dimension produces the findings for its items; the Orchestrator writes the report.

| Checklist item | Owner | Report section |
|----------------|-------|----------------|
| Goal & Constraints Review | V3 — Requirements Consistency | Goal & Constraints Review |
| Standards Scan | Orchestrator | Standards Scan |
| Assumptions Challenged | V3 — Requirements Consistency | Assumptions Challenged |
| Contradictions Flagged | V3 — Requirements Consistency | Contradictions |
| Security Scan | V1 — Security & Safety | Security Risks |
| Architecture Risks | V2 — Architecture & Design | Architecture Risks |
| Alternatives Proposed | V2 — Architecture & Design | Alternatives Proposed |
| Recommendations | Orchestrator | Additional Recommendations |
| Verdict | Orchestrator | the `**Verdict:**` line |
| Coverage | Orchestrator | Coverage |
| Validation Report saved | Orchestrator | — |
| Validation Report archived | Orchestrator | — |

The Standards Scan section is the union of what every dimension loaded and found; V4 findings go to the section that matches them (Security Risks, Architecture Risks, Standards Scan).

---

## Dispatch

### Before dispatching

1. Run `devflow-ctl scan all` (Standard/CI: auto-execute; Pair: ask the user and take the output they report). Its output goes into V1's brief.
2. **Load Memory once** for the gate ([framework-memory.md](<{{SKILLS_DIR}}/shared/framework-memory.md>) → Load Memory) and pass each dimension only the entries for its standards. Dimensions do not query the memory themselves.
3. Collect the **environment facts** a dimension may need and cannot read for itself, from documentation and configuration only — `AGENTS.md`, the README, the dependency manifest, configuration and `.env.example` files with values masked — never from source code. Add whether an earlier validation of the same area exists in `docs/devflow/validations/` and what it accepted. Put them in the brief as plain text.
4. Decide which V4 groups run, from the request artifact alone.

### The brief

Every brief follows the [subagent brief](<{{SKILLS_DIR}}/shared/parallel-subagents.md>) fields:

- **Goal:** the dimension's *Judges* column.
- **Context — READ:** its *Reads* column, with exact paths; the path of each of its standards whose condition the request meets, to be read in full — after scanning the [Standards Quick Card](<{{SKILLS_DIR}}/shared/standards-quick-card.md>) BLOCK triggers of those same standards first ([standards-loading.md](<{{SKILLS_DIR}}/shared/standards-loading.md>), rule 3); and [rules.md → Finding Evidence](<{{SKILLS_DIR}}/shared/rules.md>).
- **Context — DO NOT READ:** its *Does NOT read* column. The conversation with the user is never passed; a dimension that needs something only said aloud reports it as a gap in the request artifact.
- **Constraints:** read-only — it opens only the files named in READ, writes nothing and runs no command; judges **what** is asked, never proposes **how** to build it (the Brainstormer's prohibitions apply).
- **Output:** at most 12 findings, each at most 3 lines — severity, report section, finding, evidence. Then the standards it loaded in full, and its Open Questions. With no findings, the justification its checklist items ask for ("No fragile assumptions — justification: …", "No better alternative identified — justification: …").

Dispatch every selected dimension at once. Subagents do not see each other's output.

### Synthesis

After all return, the Orchestrator:

1. Merges the findings into the report sections (Section Ownership → Report section). Two findings on the same point are one, at the higher severity, keeping both pieces of evidence. A preference the user stated during the Brainstormer does not lower a severity: a user accepts a risk only at this gate, with ✅ Accept risks, once the finding is in front of them.
2. Discards any finding without evidence ([rules.md → Finding Evidence](<{{SKILLS_DIR}}/shared/rules.md>)). A question the request leaves open with no scenario showing a defect is an Open Question, not a finding.
3. Carries Open Questions into the report; they never change the verdict.
4. Writes the verdict line and `## Coverage`: each dimension as ran or skipped (with the trigger it lacked), the standards each loaded, `scan all` (ran or skipped and why) and the mode — `parallel` or `sequential`.

### Sequential fallback

When `subagents` is `no` or `unknown`, run the same briefs one after another in this order: **V3 → V1 → V2 → V4**. V3 goes first so its blind reading is done before anything else is known; write each dimension's findings to `docs/devflow/session/{slug}/validation-dimensions/{dimension}.md` before the next one loads its standards, and give each dimension's findings only from its own *Reads*.

What this mode **cannot** give is the fresh context: every dimension runs in the context that ran the Brainstormer conversation and saw the earlier dimensions. Coverage says so — `Mode: sequential — no fresh context` — so a reader knows the gate's first reason did not hold for this pass. This mode also costs what loading every standard in the main thread costs; it is the fallback, not an alternative.

### Re-validation after ✏️ Revise

When the user revises the requirements and the Brainstormer saves a new request artifact, the next pass re-runs:

- **V3, always** — it reads the whole revised request;
- every dimension that had a **BLOCK** in the previous pass — the revision was meant to resolve it;
- every dimension whose standards' signals appear in **the user's revision** (the reason given with ✏️ Revise) — e.g. "only authenticated admins may delete" re-runs V1;
- every V4 group whose trigger changed.

The others are carried over with their WARN and INFO findings; Coverage marks them `carried from pass {N}`. Before the new pass, the previous report is archived with `-pass{N}` ([SKILL.md](<{{SKILLS_DIR}}/devflow/SKILL.md>) → Step 2, step 4).

---

## Cost Controls

| Control | Rule |
|---------|------|
| No code exploration | Source code is in every dimension's DO NOT READ; what the gate needs from the environment comes in the brief |
| Bounded output | At most 12 findings of at most 3 lines per dimension; the findings are all that returns to the main thread |
| Conditional domains | A V4 group runs only on its trigger |
| Partial re-validation | See *Re-validation after ✏️ Revise*: a WARN alone does not re-run a dimension |
| Memory loaded once | The Orchestrator queries the framework memory and hands each dimension its entries |
| No inline path by size | There is none on purpose: with the start of each subagent shared in the prompt cache, running inline is the costlier path in any cycle beyond a few calls |
