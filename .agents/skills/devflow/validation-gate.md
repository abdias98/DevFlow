# Validation Gate — Dimensions and Dispatch (Phase 2)

> **Owner:** the Orchestrator ([SKILL.md](<{{SKILLS_DIR}}/devflow/SKILL.md>) → Step 2). This file is the single definition of how the gate is split; the Orchestrator's procedure references it and does not restate it.

The Validation Gate challenges the request **before** anything is designed. It is split into independent dimensions that run as subagents following the [canonical pattern](<{{SKILLS_DIR}}/shared/parallel-subagents.md>), for three reasons:

1. **Fresh context.** The agent that ran the Brainstormer conversation is the one least able to see what that conversation took for granted. No dimension sees the conversation; each judges the written request.
2. **Bounded standards.** Every applicable standard in one context gave the last ones the most superficial reading — the problem the Reviewer solved with at most 5 standards per subagent. The same cap applies here.
3. **Cost.** Everything that enters the Orchestrator's context is re-read on every later call of the cycle (100+ calls in a measured cycle). A standard loaded in a subagent is paid only for that subagent's few calls. For the same reason the findings and the report stay out of the main thread too: dimensions write their findings to files, a Synthesizer subagent writes the report, and only the verdict and a short digest come back.

What makes a finding valid and how severe it is are defined once, in [rules.md → Finding Evidence](<{{SKILLS_DIR}}/shared/rules.md>). When each standard is loaded is defined in [standards-loading.md](<{{SKILLS_DIR}}/shared/standards-loading.md>). Neither is restated here.

---

## The Request Artifact

Each dimension judges one **request artifact**: the written statement of what is being asked. The dimensions name it only in the abstract, so each caller can reuse them with its own artifact and in the mode its budget allows.

| Caller | Request artifact | Mode |
|--------|------------------|------|
| Validation Gate (Phase 2) | `docs/devflow/session/{slug}/context.md` — the Brainstormer's output. The gate writes nothing into it until the gate is resolved ([SKILL.md](<{{SKILLS_DIR}}/devflow/SKILL.md>) → Step 2), so a re-validation reads the revised request, not the previous pass's findings | `full` — *Dispatch* below |
| Critical Friend of `devflow-feature` (Step 1.5) | `docs/devflow/session/{slug}/context.md` of the standalone session — the Understanding Summary | `packed` — *Packed Mode* below |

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

Each item of the [Validation Gate checklist](<{{SKILLS_DIR}}/shared/artifact-checklist.md>) has exactly one owner. A dimension produces the findings for its items; the [Synthesizer](#synthesis) writes the report; the Orchestrator archives it.

| Checklist item | Owner | Report section |
|----------------|-------|----------------|
| Goal & Constraints Review | V3 — Requirements Consistency | Goal & Constraints Review |
| Standards Scan | Synthesizer | Standards Scan |
| Assumptions Challenged | V3 — Requirements Consistency | Assumptions Challenged |
| Contradictions Flagged | V3 — Requirements Consistency | Contradictions |
| Security Scan | V1 — Security & Safety | Security Risks |
| Architecture Risks | V2 — Architecture & Design | Architecture Risks |
| Alternatives Proposed | V2 — Architecture & Design | Alternatives Proposed |
| Recommendations | Synthesizer | Additional Recommendations |
| Verdict | Synthesizer | the `**Verdict:**` line |
| Coverage | Synthesizer | Coverage |
| Validation Report saved | Synthesizer | — |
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

A brief carries only what changes from run to run. The dimension's definition is this file: the brief names the dimension and tells it to read its own row above and this section, instead of copying them.

- **Goal:** the dimension's *Judges* column.
- **Context — READ:** its *Reads* column, with exact paths; the path of each of its standards whose condition the request meets, to be read in full — after scanning the [Standards Quick Card](<{{SKILLS_DIR}}/shared/standards-quick-card.md>) BLOCK triggers of those same standards first ([standards-loading.md](<{{SKILLS_DIR}}/shared/standards-loading.md>), rule 3); and [rules.md → Finding Evidence](<{{SKILLS_DIR}}/shared/rules.md>).
- **Context — DO NOT READ:** its *Does NOT read* column. The conversation with the user is never passed; a dimension that needs something only said aloud reports it as a gap in the request artifact.
- **Constraints:** it opens only the files named in READ — it may search inside them (`grep` for a section heading) but never opens or searches any other file — and writes only its findings file; judges **what** is asked, never proposes **how** to build it (the Brainstormer's prohibitions apply).
- **Output:** written to `docs/devflow/session/{slug}/validation-dimensions/{dimension}.md` (e.g. `V1.md`, `V4a.md`): at most 8 findings, each at most 2 lines — severity, report section, finding, evidence. Then the standards it loaded in full, and its Open Questions. With no findings, the justification its checklist items ask for ("No fragile assumptions — justification: …", "No better alternative identified — justification: …"). **It returns one line:** `{dimension}: {B} BLOCK, {W} WARN, {I} INFO → {path}`.

Dispatch every selected dimension at once. Subagents do not see each other's output. **V4 groups share subagents:** pack the triggered groups into as few subagents as keep each at 5 standards or fewer; each group still writes its own findings file and appears on its own in Coverage.

### Synthesis

When every dimension has returned, the Orchestrator dispatches the **Synthesizer** — one more subagent, so that the findings and the report never enter the main thread:

| Subagent | Writes | Reads | Does NOT read |
|----------|--------|-------|---------------|
| **Synthesizer** | `docs/devflow/session/{slug}/validation-report.md` | The findings files of this pass and of the carried dimensions; this section; [rules.md → Finding Evidence](<{{SKILLS_DIR}}/shared/rules.md>); the Validation Gate section of the [artifact checklist](<{{SKILLS_DIR}}/shared/artifact-checklist.md>); the run facts in its brief — which dimensions ran, were skipped (and the trigger they lacked) or were carried, `scan all` ran or skipped and why, and the mode | Source code; the conversation with the user; standards (the dimensions loaded them) — it may search inside its READ files and writes only the report |

The Synthesizer:

1. Merges the findings into the report sections (Section Ownership → Report section). Two findings on the same point are one, at the higher severity, keeping both pieces of evidence. A preference the user stated during the Brainstormer does not lower a severity: a user accepts a risk only at this gate, with ✅ Accept risks, once the finding is in front of them.
2. Discards any finding without evidence ([rules.md → Finding Evidence](<{{SKILLS_DIR}}/shared/rules.md>)). A question the request leaves open with no scenario showing a defect is an Open Question, not a finding.
3. Carries Open Questions into the report; they never change the verdict.
4. Writes the verdict line and `## Coverage`: each dimension as ran, skipped (with the trigger it lacked) or carried, the standards each loaded, `scan all` (ran or skipped and why) and the mode — `parallel` or `sequential`.
5. **Returns at most 20 lines, in this order:** the verdict line with its counts; every BLOCK on one line (severity — section — finding); WARNs on one line each, up to 8 — past that, one line `+{N} more WARN in the report`; then a **Validator Findings digest** of at most 6 lines for the Architect. BLOCKs are never cut: the user decides the gate on them.
6. **On a re-validation pass**, the brief also carries the user's revision text. A carried finding the revision made moot (it judged a requirement that no longer exists) leaves the report sections and is listed in Coverage as `moot after revision`; a carried finding still standing keeps its severity.

The Orchestrator does not open the report or the findings files. It runs `devflow-ctl artifacts check validation` on the report; on exit 1 it sends the message to the Synthesizer to complete the report, and re-runs the check. It presents the gate with the lines the Synthesizer returned and the report's path, and, once the gate is resolved, writes the digest and the report's path to the request artifact as the Validator Findings.

### Sequential fallback

When `subagents` is `no` or `unknown`, run the same briefs one after another in this order: **V3 → V1 → V2 → V4**. V3 goes first so its blind reading is done before anything else is known; write each dimension's findings file before the next one loads its standards, and give each dimension's findings only from its own *Reads*. Then apply the Synthesis rules in the same context.

What this mode **cannot** give is the fresh context: every dimension runs in the context that ran the Brainstormer conversation and saw the earlier dimensions. Coverage says so — `Mode: sequential — no fresh context` — so a reader knows the gate's first reason did not hold for this pass. This mode also costs what loading every standard in the main thread costs; it is the fallback, not an alternative.

### Re-validation after ✏️ Revise

When the user revises the requirements and the Brainstormer saves a new request artifact, the next pass re-runs:

- **V3, always** — it reads the whole revised request;
- every dimension that had a **BLOCK** in the previous pass — the revision was meant to resolve it;
- every dimension whose standards' signals appear in **the user's revision** (the reason given with ✏️ Revise) — e.g. "only authenticated admins may delete" re-runs V1;
- every V4 group whose trigger changed.

The others are carried over: their findings files stay as they are, and a re-run dimension overwrites its own. The Synthesizer runs on every pass and reads all of them; Coverage marks the carried ones `carried from pass {N}`. Before the new pass, the previous report is archived with `-pass{N}` ([SKILL.md](<{{SKILLS_DIR}}/devflow/SKILL.md>) → Step 2, step 4).

---

## Packed Mode

A standalone feature costs a fraction of a full cycle (a median of 62 calls after the session opens, against 100+), so the full mode — one subagent per dimension plus a Synthesizer — would cost more than the session can carry. The packed mode keeps what makes the gate worth having (fresh context, standards actually read, a deterministic gate) in one or two subagents.

1. **Standards — chosen by the dimensions' own triggers, judged from the request artifact alone.** V1: `security.md` always, `error-handling.md` if the request performs anything that can fail. V2: `design-principles.md` and `solid.md` always; `clean-architecture.md` and `project-design.md` only when the request adds a module, a layer or a new place for code. V4: each group's standards on its trigger, each only on its own signal (*Dimensions* above). Two rules that widen the full mode do **not** apply here: the *Apply when* table of [critical-friend.md](<{{SKILLS_DIR}}/shared/critical-friend.md>) → Check 1, and "when unsure whether a domain applies, load it" ([standards-loading.md](<{{SKILLS_DIR}}/shared/standards-loading.md>), rule 4). A signal the request does not state is not present. Measured: together they selected 13 standards for one endpoint with one external call.
2. **Packing and cap.** Take the dimensions in order — V1, V2, V4a, V4c, V4b, V4d — and put each in the first subagent with room for all its standards, up to **5 standards each**, never splitting one dimension's standards across two subagents (a later, smaller dimension may join the first subagent). One subagent is the usual case, two when 6–10 standards apply. **Never more than 2.** Past 10, the standards later in that order are not loaded: the report lists each as `{standard}.md — not loaded: packed cap`, so the gap is visible and the Reviewer still applies it. The cap is not the Complexity Gate, which is counted in files.
3. **V3 goes first, in the first subagent.** It loads no standard, so it rides in the first subagent and does its reading of the request artifact **before opening any standard**, as in the sequential fallback. The reading stays blind without paying for one more subagent.
4. **Before dispatching.** Steps 1–3 of *Dispatch → Before dispatching* apply as written: run `scan all`, Load Memory once (the agent's later steps reuse what it returned) and collect the environment facts. The request artifact carries no secret: the Understanding Summary writes any key, token or password from the request as `[secret removed]`.
5. **Brief.** As in *The brief* above, with the dimensions it carries listed by name. The Critical Friend's Check 4 (Scope & Complexity) is not in it: it needs the target area, which is code, and the agent runs it itself.
6. **Output.** Each subagent writes `docs/devflow/session/{slug}/critical-friend/{n}.md` — first line `**Count:** {B} BLOCK, {W} WARN, {I} INFO`, then at most 8 findings of at most 2 lines, the standards it loaded in full and its Open Questions — and returns at most 10 lines: the count line, one line naming the standards it loaded in full, each BLOCK and WARN on one line starting with `BLOCK` or `WARN`, and the path. Nothing else. **No Synthesizer:** for one or two subagents it would cost more than it saves. The agent writes its report's `## Critical Friend` section from the returned lines and never opens the files.
7. **Gate.** `devflow-ctl gate set critical_friend passed` reads the count lines and refuses while any file reports a BLOCK. `accepted-risks` is reached only from `blocked`. Accepting a risk never authorizes what a standard forbids during implementation — a pasted key is still read from the environment (`security.md §3`). `plan_approval` cannot be approved until the gate is open.
8. **Re-run after ✏️ Revise.** Set the gate back to `pending`, copy each findings file to `{n}-pass{N}.md` (the gate reads only the current `{n}.md`), and re-run every subagent that reported a BLOCK or whose dimensions' signals appear in the user's revision. Its brief adds the user's revision text. The others keep their file. A subagent is re-run whole, with every dimension it carries. A signal the revision adds selects its standard by rule 1, and the re-run subagents are re-packed by rule 2.
9. **Sequential fallback.** With `subagents` `no` or `unknown`, run the same briefs in the agent's own context, V3 first, writing the same files. The report says `Mode: sequential — no fresh context`.

---

## Cost Controls

| Control | Rule |
|---------|------|
| No code exploration | Source code is in every dimension's DO NOT READ; what the gate needs from the environment comes in the brief |
| Bounded output | At most 8 findings of at most 2 lines per dimension, written to a file; one line per dimension returns to the main thread |
| Synthesis outside the main thread | The Synthesizer writes the report; the Orchestrator receives at most 20 lines and never opens the findings or the report |
| Briefs by reference | A brief names the dimension and passes only the run's data; the definition is read from this file inside the subagent |
| Packed V4 groups | Triggered V4 groups share subagents up to 5 standards each |
| Conditional domains | A V4 group runs only on its trigger |
| Partial re-validation | See *Re-validation after ✏️ Revise*: a WARN alone does not re-run a dimension |
| Memory loaded once | The Orchestrator queries the framework memory and hands each dimension its entries |
| Packed mode for small callers | The Critical Friend of `devflow-feature` runs in 1–2 subagents with no Synthesizer (*Packed Mode*) |
| No inline path by size | There is none on purpose: with the start of each subagent shared in the prompt cache, running inline is the costlier path in any cycle beyond a few calls |
