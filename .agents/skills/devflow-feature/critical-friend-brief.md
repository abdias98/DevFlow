# Critical Friend Brief — Packed Mode (Step 1.5)

Fill this in and dispatch it, once per subagent. Everything you need to assemble the brief is on this page: do not open other documents to build it. The definition is [validation-gate.md](<{{SKILLS_DIR}}/devflow/validation-gate.md>) → *Packed Mode*; this page only packages it, and the subagent reads the definition itself.

## 1. Select and pack — from the Understanding Summary alone

A signal the Understanding Summary does not state is not present (Packed Mode, rule 1).

| Dimension | Standard | Load when the request states |
|-----------|----------|------------------------------|
| V1 — Security & Safety | `security.md` | always |
| V1 — Security & Safety | `error-handling.md` | anything that can fail |
| V2 — Architecture & Design | `design-principles.md` | always |
| V2 — Architecture & Design | `solid.md` | always |
| V2 — Architecture & Design | `clean-architecture.md` | a new module, layer or place for code |
| V2 — Architecture & Design | `project-design.md` | a new module, layer or place for code |
| V4a — Interfaces | `rest-api.md` | an HTTP/RPC endpoint |
| V4a — Interfaces | `event-driven-architecture.md` | events, queues or streams |
| V4a — Interfaces | `integration-consumption.md` | a call to an external service or API |
| V4c — Data & State | `data-persistence.md` | data kept beyond a request |
| V4c — Data & State | `state-lifecycle.md` | a cache, session or other state that outlives a call |
| V4c — Data & State | `concurrency.md` | asynchronous or concurrent work |
| V4c — Data & State | `performance.md` | a volume or latency constraint |
| V4b — Presentation | `ui-design.md` | a GUI |
| V4b — Presentation | `accessibility.md` | a GUI |
| V4b — Presentation | `user-experience.md` | a Context of Use other than "N/A" (the Understanding Summary's `### Context of Use`) |
| V4d — Operations | `logging.md` | logs, traces or metrics |
| V4d — Operations | `dependencies.md` | a new or changed dependency |

**Pack** in the order V1, V2, V4a, V4c, V4b, V4d, putting each dimension in the first subagent with room for all its standards: at most **5 standards each** subagent, never splitting a dimension across two; never more than **2** subagents. Past 10 standards, the later ones are not loaded — list each in your report's `## Critical Friend` section as `{standard}.md — not loaded: packed cap`. **V3** (no standards) rides in subagent 1.

## 2. Run data — collected once, before dispatching

- `{scan_all_output}` — the output of `devflow-ctl scan all --slug {slug}`, verbatim (subagent 1 only, where V1 rides).
- `{memory_entries}` — the entries of `devflow-ctl memory query --agent devflow-feature --stack {stack}` (Load Memory, step 2) that concern the standards this subagent carries, or `none`. Run it once; Step 2 reuses the whole result.
- `{environment_facts}` — from documentation and configuration only (`AGENTS.md`, the README, the dependency manifest, `.env.example` with values masked), never source code; plus any earlier validation of the same area in `docs/devflow/validations/` and what it accepted. Or `none`.
- `{revision_text}` — on a re-run after ✏️ Revise (Packed Mode, rule 8), the user's revision, verbatim; otherwise `none`.

## 3. The brief

Replace every `{placeholder}` — `{project_root}` is the project's absolute path — and drop the V3 line from subagent 2.

```text
You are Critical Friend subagent {n} of a DevFlow feature session ({slug}), in fresh context.
Project root: {project_root} — every relative path below is relative to it; your working directory may be elsewhere.

Goal: judge the request — not how to build it — for these dimensions: {dimensions}. Each dimension's Judges column and its rules are in {{SKILLS_DIR}}/devflow/validation-gate.md, sections "## Dimensions" and "## Packed Mode": read those two sections first.

V3 first (subagent 1 only): read the request artifact and {{SKILLS_DIR}}/shared/behavior-scenarios.md (section "## Transition Prompts"), and write your V3 findings into your output file BEFORE opening any standard.

READ — these files only:
- docs/devflow/session/{slug}/context.md — the request artifact (the Understanding Summary)
- {{SKILLS_DIR}}/devflow/validation-gate.md — sections "## Dimensions" and "## Packed Mode"
- {{SKILLS_DIR}}/shared/standards-quick-card.md — the BLOCK triggers of {standards}, before the standards themselves
- in full: {standards}   (each as {{SKILLS_DIR}}/shared/standards/{name}.md)
- {{SKILLS_DIR}}/shared/rules.md — section "## Finding Evidence"
- if you carry V2: AGENTS.md; docs/devflow/knowledge-base/learnings.md and docs/devflow/knowledge-base/standards-profile.md if they exist

DO NOT READ: source code; any file not listed in READ (you may grep inside READ files for a heading, never open or search another); the conversation with the user — you do not have it, and anything only said aloud is a gap in the request artifact.

Run data:
- devflow-ctl scan all: {scan_all_output}
- Framework memory entries: {memory_entries}
- Environment facts: {environment_facts}
- User's revision (re-run): {revision_text}

Constraints: write only docs/devflow/session/{slug}/critical-friend/{n}.md. Judge what is asked, never propose how to build it. Every finding carries evidence: a standard citation ({standard}.md §{N} → BLOCK|WARN|INFO) or a reproducible scenario traced to a section of the request artifact. A question with no scenario showing a defect is an Open Question, not a finding.

Output file, in this order: first line **Count:** {B} BLOCK, {W} WARN, {I} INFO; then at most 8 findings of at most 2 lines each (severity — dimension — finding — evidence); then the standards you loaded in full; then your Open Questions.

Return at most 10 lines and nothing else: the count line; one line naming the standards you loaded in full; each BLOCK and WARN on one line starting with BLOCK or WARN; the path of your file.
```
