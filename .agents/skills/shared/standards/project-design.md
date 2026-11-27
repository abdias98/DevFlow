# DevFlow Engineering Standards: Project Design Patterns (Technology-Agnostic)

> **Version:** 2.4.2 | **Last Updated:** 2026-11-26

> **Note on examples:** All file names, patterns, and tool references are illustrative. Adapt terminology and conventions to the detected stack.

Apply these principles when designing or reviewing the structural architecture of a project.

## 1. For Existing Projects — Detect, Evaluate, and Act

Before proposing any design, explore the codebase to identify the architectural pattern in use. Then evaluate it using the following decision tree:

| Situation | Action |
|-----------|--------|
| Pattern is **consistent and valid** (Layered, Hexagonal, Feature-Based, etc.) | **DO:** Follow and extend it — consistency outweighs personal preference. |
| Pattern is **different from what you would choose** but does not violate core principles | **DO:** Follow it — respect intentional decisions. Document it in the Architecture Spec. |
| Pattern has **structural problems** (god objects, business logic in controllers/routes, no layer separation, circular dependencies) | **DO:** Flag it in the Architecture Spec as a finding. Explain the violation and propose a migration path. **DON'T** change the existing structure unilaterally — wait for user approval. |

- **DO:** Following a valid pattern is not the same as forcing a requirement into a module that does not model it. When the pattern is right but the module's current shape does not fit the new requirement, restructure it first — `design-principles.md §13` owns how.
- **DON'T:** Silently follow a broken pattern without surfacing it.
- **DON'T:** Refactor the entire existing structure without explicit user approval, even if it violates principles.

## 2. For New Projects — Select the Right Pattern

Based on the `Feature Type` in session memory, apply the following **reasoning principles** to select the most appropriate architectural pattern. Use your knowledge of the detected stack — this list is **non-exhaustive**.

### Reasoning Principles

| Principle | Apply when... |
|-----------|---------------|
| **Separate by layers** (Controller → Service → Repository) | The project is a backend service, API, or monolith that needs clear testability boundaries |
| **Ports & Adapters (Hexagonal)** | The project needs to be decoupled from its infrastructure (DB, HTTP, messaging) — especially microservices |
| **Feature-Based grouping** | The project is a full-stack or large application that will grow beyond ~10 features |
| **Component-Driven** | The project has a UI — each visual unit is a self-contained, reusable component |
| **Command Pattern** | The project is a CLI — each command is an isolated, independently testable unit |
| **Event-Driven** | The project communicates via events, queues, or streams — see [event-driven-architecture.md](./event-driven-architecture.md) for the full standard (producers/consumers, delivery guarantees, schema versioning, CQRS) |
| **Serverless / edge handlers** | The project deploys as functions or edge handlers — each handler is a thin adapter over a shared use-case layer |
| **Facade + Strategy** | The project is a library or SDK — hide internal complexity behind a clean public API |
| **MVVM / MVI (or equivalent reactive pattern)** | The project is a mobile or desktop app with reactive UI state |

### Reference Examples *(illustrative, not exhaustive)*

| Feature Type | Common Pattern Choice |
|--------------|-----------------------|
| REST API / Backend Service | Layered or Hexagonal |
| Microservice | Hexagonal + Domain Events |
| Full-Stack Web App | Feature-Based |
| Frontend SPA | Component-Driven + State Management |
| CLI Tool | Command Pattern |
| Library / SDK | Facade + Strategy |
| Event-Driven Worker | Event-Driven Architecture |
| Serverless / Edge Function | Thin handler + shared use cases |
| Mobile / Desktop App | MVVM or MVI (or framework‑equivalent) |

> If the detected project type is not listed above, apply the **Reasoning Principles** table to determine the best fit using your knowledge of the stack. Document your reasoning in the Architecture Spec.

### Decision Table — Layered vs Hexagonal vs Feature-Based

This table is the decision source; `clean-architecture.md §4` cites it instead of restating it.

| Prefer… | When… (objective criteria) |
|---------|----------------------------|
| **Layered** (Controller → Service → Repository) | Single deployable, ≤10 features, small team on one codebase, CRUD-heavy with stable infrastructure |
| **Hexagonal** (Ports & Adapters) | Multiple deployment boundaries (microservices, replaceable DB/broker), infrastructure likely to change, domain testable per service in isolation |
| **Feature-Based** (vertical slices) | Full-stack app growing beyond ~10 features, several developers working in parallel per feature, features deployed together |

- **DO:** Score the project against the three rows and record the winner plus the rejected alternatives in the Architecture Spec.
- **DON'T:** Split layers and features at once (a layer-per-feature matrix) — pick one primary axis; the other stays flat until the criteria above force a change.

- **DO:** Justify the chosen pattern in the Architecture Spec, including alternatives considered and why they were rejected.
- **DON'T:** Apply a pattern mechanically without considering the project's actual complexity, team size, and growth expectations. Over‑engineering is as harmful as under‑engineering.
- **DON'T:** Select a pattern solely because it is popular — match the pattern to the problem, not the problem to the pattern.

## 3. Universal Design Rules
- **DO:** Keep the entry point (main / index / app) thin — it only wires dependencies together (composition root).
- **DON'T:** Put business logic in controllers, routes, UI components, or the entry point.
- **DO:** Group code by domain/feature for projects expected to grow beyond ~10 modules.
- **DON'T:** Create indiscriminate dumping grounds for miscellaneous code (a `utils`/`helpers`/`common` module that grows with every unrelated helper). Name modules by what they do, not by how generic they are. A narrowly-scoped shared kernel is allowed: cross-cutting value types and contracts with explicit ownership (e.g., `Result`, `Money`, `Time`/`DateTime` wrappers) — dumping is prohibited, an owned kernel is not.
- **DO:** Design for testability from the start — if a unit is hard to test, it is a design smell.
- **DON'T:** Let any single module or class become a "god object" that knows too much about the system.
- **DO:** Establish clear module boundaries with explicit public APIs. Avoid circular dependencies between modules; use dependency inversion to break cycles when they appear.
- **DON'T:** Allow infrastructure code to leak into domain or application logic. The direction of dependency should always be from outer layers (UI, DB) toward inner layers (business rules).

## 4. Architecture Documentation
- **DO:** Maintain an Architecture Spec (or equivalent document) that captures:
  - The chosen architectural pattern(s) and their rationale.
  - Layer responsibilities and module boundaries.
  - Key design decisions and rejected alternatives.
  - Known technical debt and migration paths for structural violations.
- **DO:** Update the Architecture Spec when the pattern evolves or when a significant refactor changes the structure.
- **DON'T:** Let the Architecture Spec become stale — it should reflect the current state of the codebase, not the original plan.

## 5. Code Review Checklist
When reviewing project structure, verify:
- [ ] The architectural pattern is consistently applied; new code extends the pattern, not fights it.
- [ ] No business logic resides in controllers, routes, or UI components.
- [ ] Module boundaries are clear; no circular dependencies.
- [ ] No `utils`, `helpers`, or `common` dumping grounds exist — all modules have clear, domain‑specific names.
- [ ] The entry point is thin and only wires dependencies.
- [ ] The Architecture Spec is up to date with the current structure.
- [ ] For existing projects, structural violations are flagged and a migration path is proposed (not silently applied).

## 6. Severity Classification

Use when raising findings in code review or the Validation Gate. Always cite this file and section (e.g., `project-design.md §3`).

| Severity | Triggers |
|----------|---------|
| 🔴 **BLOCK** | Business logic placed in the entry point (main/index) instead of a service or use case (§3); circular dependency between modules that cannot be resolved without architectural change (§3) |
| 🟡 **WARN** | God object / god module that centralizes all logic for a domain concept (§3); new code fights the existing architectural pattern without explicit approval (§1); indiscriminate `utils`/`helpers`/`common` dumping ground created or expanded outside an approved shared kernel (§3); Architecture Spec not updated after significant structural change (§4) |
| 🟢 **INFO** | Minor inconsistency in module naming that does not violate the pattern (§3); feature-folder convention not yet applied to a small, stable module (§2); architecture spec exists but is slightly stale (§4) |

## 7. Applying This Standard with a Limited Scope

When applying project design rules to a **specific set of files or modules** (the declared Core scope), follow these constraints:

1. **Do not restructure the entire project.**
   - If a file within Core violates a design rule (e.g., business logic in a controller), refactor that file only. Do not move files to new directories, rename modules globally, or reorganize the folder structure unless those changes are explicitly within scope and approved.
2. **Respect the existing architectural pattern.**
   - If the project uses Layered architecture, do not introduce Hexagonal patterns in a single module without approval. Consistency within Core is paramount; anything unresolved locally follows the Impact Zone / backlog handling below.
3. **Module naming and organization.**
   - If you identify a `utils` or `helpers` module that should be split, but the split would create files in the Impact Zone or Outside, apply the handling below (justify if it's a closed coherence reason; otherwise backlog it) rather than leaving an ad hoc comment.
4. **Dependency direction.**
   - If you find an inward dependency violation (e.g., a domain entity importing an ORM class) and fixing it requires an adapter outside Core, apply the fix to the in‑scope file (e.g., remove the import, add a port interface) and route the outer-layer adapter through the Impact Zone / backlog handling below.
5. **Architecture Spec updates.**
   - Do not create or modify the Architecture Spec unless it is explicitly within the approved scope. If the refactor changes the project structure in a way that warrants a Spec update, mention this to the user as a follow‑up task.

**Handling violations outside the Core scope** (per [`rules.md`](../rules.md) → Scope-Locking — Three Zones): a file is either in the **Impact Zone** (a dependent or dependency of a file already in Core, discoverable via `devflow-ctl scope impact <file>`) or **Outside**.
- **Impact Zone + one of the six closed coherence reasons** (broken caller, broken import, contract violation, duplicated logic the task just introduced, a test that now fails, a type/schema that must change together): fix it, then record `devflow-ctl scope justify <file> "<reason>"`.
- **Impact Zone without a closed coherence reason, or Outside entirely:** do not edit it. Defer it instead: `devflow-ctl backlog add <file> "<reason>" --severity {incomplete|info}` — use `incomplete` if the in-scope change is functionally incoherent without that follow-up, `info` if it is a separate improvement.

## 8. Design-Time Decisions

Settle these in the spec before any file is created — placement mistakes compound with every file that follows the first one.

- **Pattern extended** — the architectural pattern the change follows in this codebase, or the reason and approval for departing from it (§1).
- **Pattern chosen** *(new projects)* — the selected pattern and the alternatives rejected (§2).
- **Placement** — the module or folder for each new file, and the public surface each module exposes (§3).
- **Handler shape** *(serverless/edge)* — thin handler delegating to shared use cases, and where shared code lives (§2, §3).
- **Composition root** — where new dependencies are wired (§3).
- **Documentation impact** — which parts of the Architecture Spec (and the project's agent guide) this feature changes (§4).

## 9. Implementation Self-Check

Before marking a task done:

- [ ] Each new file sits where existing files of the same kind live (§1).
- [ ] No `utils`, `helpers` or `common` dumping ground was created or extended (§3).
- [ ] The entry point only wires dependencies — no business logic was added there (§3).
- [ ] No new circular dependency between modules was introduced (§3).
- [ ] The Architecture Spec or `AGENTS.md` reflects any structural change (§4).
