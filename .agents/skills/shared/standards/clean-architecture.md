# DevFlow Engineering Standards: Clean Architecture (Technology-Agnostic)

> **Version:** 2.5.0 | **Last Updated:** 2026-11-26

> **Note on examples:** All code-like fragments and tool references are illustrative. Replace them with the actual libraries, frameworks, and naming conventions of the detected stack.

Apply these patterns to all code you design, generate, or review.

## 1. The Dependency Rule
- **What:** Source code dependencies must point **inward** toward higher-level policies.  
  Inner layers (Entities, Use Cases) must be *deployment units* that do not reference any outer layer package/module.
- **DO:**  
  - Define abstractions (interfaces/abstract classes) in inner layers.  
  - Inject implementations via constructor injection at composition root (startup / DI container).  
- **DON'T:**
  - Import or reference classes from databases, web frameworks, or UI libraries in inner layers.  
  - Use static service locators or direct instantiation (`new`) on infrastructure types inside domain/application code.
  - Read "deployment units" in the What above as source-code dependencies only, not deployment artifacts: the Dependency Rule constrains import direction at compile time; services from one codebase may still deploy together — see `solid.md` §5.

> This is the architectural expression of SOLID's Dependency Inversion Principle (DIP). See `solid.md` § 5.

## 2. Layer Responsibilities

### Entities (Domain)
- **DO:**  
  - Model core business concepts as plain objects (simple data structures without framework dependencies) with behavior (methods).  
  - Express domain invariants inside constructors or self‑contained methods.  
  - Use value objects for primitive obsession (e.g., `Email`, `Money`).  
  - Throw domain‑specific exceptions only.  
- **DON'T:**  
  - Import HTTP, ORM, serialization or UI libraries.  
  - Depend on application‑layer DTOs or infrastructure concerns.

### Use Cases (Application)
- **DO:**  
  - Define a single public method that accepts an **input** (a DTO or command) and returns an **output** (a DTO) or calls a presenter interface.  
  - Orchestrate: fetch entities from repository interfaces, invoke business methods, save changes.  
  - Keep the flow explicit; avoid “god” use cases.  
  - Rely on port interfaces (e.g., `OrderRepository`, `EmailService`) declared in this layer.  
  - Use a pure function instead of a class-per-use-case when there is no state to hold: stateless CRUD orchestration over injected ports in a function-first stack keeps the same input-DTO/output-DTO shape with less machinery — see `design-principles.md` §5 (KISS) and the application-scope YAGNI rule in `design-principles.md` §2.  
- **DON'T:**  
  - Use framework‑specific types (e.g., HTTP request/response objects provided by the web framework, ORM-specific collection types).  
  - Catch exceptions unless translating to domain/custom application exceptions.  
  - Write SQL (or any database query language), HTTP clients, or file I/O — delegate through ports entirely.

### Interface Adapters (Controllers / Presenters / Gateways)
- **DO:**  
  - Controllers: validate request shape, call a single use case, map response DTO to HTTP/UI format.  
  - Presenters: implement output port interfaces to transform use‑case responses into view models.  
  - Gateways/Adapters: implement ports defined in Application layer (e.g., repository that uses an ORM).  
- **DON'T:**  
  - Contain business rules — only transformation, serialization, and delegation.  
  - Expose domain entities or ORM entities through public APIs — always project to DTOs.

### Frameworks & Drivers (Infrastructure)
- **DO:**  
  - Wire dependencies at startup (composition root).  
  - Keep implementations thin: a repository method should be a single query/command, not contain business logic.  
  - Implement logging, caching, messaging adapters here, behind interfaces from inner layers.  
- **DON'T:**  
  - Let infrastructure concerns (e.g., connection strings, web‑specific attributes) leak into inner layers.  
  - Bypass use cases by calling repositories directly from controllers.

## 3. Strict Prohibitions
- **DON'T:** Pass ORM entities (database models) directly to the UI or return them from API endpoints — always map to a DTO.
- **DON'T:** Write database queries or framework‑specific code inside Use Cases or Domain Entities.
- **DO:** Define interfaces (ports) in the inner layers and implement them (adapters) in the outer layers.
- **DON'T:** Use domain exceptions that inherit from infrastructure‑specific base classes (e.g., exceptions that carry transport-level status codes). Domain exceptions must be framework‑agnostic.
- **DON'T:** Sprinkle validation logic in controllers that should belong to the domain (e.g., “email is valid” → value object; “order amount > 0” → entity invariant).
- Enforce BOTH layers of validation: controllers and adapters check request shape at the boundary (required fields, types, ranges — see `security.md` §1), while entities and value objects own business invariants; the boundary shape check never replaces the domain invariant, and the invariant never excuses skipping boundary validation.
- The §7 BLOCK on returning ORM or persistence entities from an API allows one documented exception: a prototype, internal admin screen, or BFF that projects an identical DTO shape may pass the entity through only when the exception, its expiry, and the identical DTO mapping are recorded in the spec — public or versioned APIs never qualify.

## 4. Cross‑Cutting Concerns & Conventions
- **Logging & Monitoring:**  
  - Inner layers may depend on a simple logger abstraction (e.g., `LoggerInterface`) if it is defined in the application/domain layer.  
  - Infrastructure provides the concrete logger (e.g., structured logging library, observability framework).  
- **Caching / Transaction Management:**  
  - Define abstractions (e.g., a `UnitOfWork` interface) in Application layer; implement in Infrastructure.  
  - Use decorators or pipeline behaviors for concerns like retry, transaction, authorization.  
- **Asynchronous / Messaging:**  
  - Domain events (if used) should live in Domain layer; handlers in Application layer.  
  - Event dispatchers must be abstracted behind an interface to avoid framework lock‑in.  
- **Folder/Module Structure:**  
  - Each layer gets its own package/module: `Domain`, `Application`, `Infrastructure`, `Presentation`.  
  - Inside `Application`, group by feature (e.g., `Orders/CreateOrder`, `Orders/GetOrderHistory`) rather than by type.
  - Choose between Layered, Feature-based, and Hexagonal organization using the canonical selection criteria in `project-design.md` §2: this standard's application-layer feature grouping above is the default outcome of that application decision for large applications, not a competing rule — record the chosen structure in the spec.  

## 5. Testing Requirements
- **What:** Layer boundaries exist partly so each layer is testable in isolation. This section covers the *architectural* testability requirement per layer; [testing.md](./testing.md) owns test design in depth (Arrange/Act/Assert, what to mock and what not to, coverage) — see `testing.md` §3 for the "mock at the port/interface boundary" rule this section's mocked-ports guidance depends on.
- **Entities:** Must be unit testable with zero mocks — just instantiate and assert behaviour.  
- **Use Cases:** Test with mocked ports (repositories, services). Verify orchestration, exception paths, and mapping.  
- **Adapters:** Integration/contract tests against real or emulated infrastructure (database, HTTP).  
- **Coding for Testability:**  
  - All dependencies injected via constructor.  
  - No static state or thread‑local context that complicates test isolation.

## 6. Code Review Checklist
When reviewing, verify:
- [ ] Dependencies only point inward (analyze imports/package references).
- [ ] Domain model has no framework annotations (e.g., ORM mapping annotations, HTTP routing attributes).
- [ ] Use cases expose only ports or application‑defined DTOs.
- [ ] Controllers/Adapters only translate; no `if` statements that represent business rules.
- [ ] External service boundaries have clear contracts (interface definitions in Application).
- [ ] New functionality follows feature‑folder organization.
- [ ] Code names match the spec's Domain Glossary — one term per concept — and a state the spec declared impossible cannot be constructed (§12).
- [ ] Outside data is parsed into a domain type once, where it enters, and inner code accepts that type instead of re-checking raw values; business rules run without I/O (§13).

## 7. Severity Classification

Use when raising findings in code review or the Validation Gate. Always cite this file and section (e.g., `clean-architecture.md §1`).

| Severity | Triggers |
|----------|---------|
| 🔴 **BLOCK** | Dependency Rule violation — inner layer (Domain or Use Case) imports from outer layer (HTTP framework, ORM, DB driver) (§1); ORM entity returned directly from API endpoint or passed to UI (§3); SQL or DB queries written inside Use Cases or Domain Entities (§2); domain exception that inherits from a framework-specific base class (§3) |
| 🟡 **WARN** | Controller contains `if/else` logic that represents a business rule (§2); Use Case catches exceptions without translating them to domain exceptions (§2); adapter/gateway contains business logic instead of pure translation (§2); feature-folder structure not followed when adding new feature to a large project (§4); one glossary concept under two names in the diff, or a state the spec declared impossible that the model still lets code construct (§12); business-rule code that performs I/O directly where the project separates layers (§13) |
| 🟢 **INFO** | Missing DTO for an internal endpoint with no public consumers yet (§2); architecture spec not updated after a folder/module structure change (§4); logging abstraction missing in domain layer — direct infrastructure logger used (§4); a new domain term with no glossary entry (§12); inner code re-validating a value already parsed at the boundary (§13) |

## 8. Applying This Standard with a Limited Scope

When you are asked to apply Clean Architecture rules to a **specific set of files or modules** (the declared Core scope), follow these additional constraints:

1. **Only modify files inside Core directly.**
   - If a violation is found in a file outside Core, apply the Impact Zone / backlog handling below instead of editing it unconditionally.

2. **Do not introduce new abstractions that would break the build.**
   - If a change requires extracting an interface and implementing it in an outer layer, put the interface definition in Core (as a port). If the outer-layer adapter falls in the Impact Zone and the missing adapter is a closed coherence reason (Core is broken without it), implement it and `scope justify`; otherwise defer it to the backlog.
   - Do not modify DI registrations unless the composition root is explicitly in Core or justified as Impact Zone.

3. **If removing a forbidden dependency would break compilation, resolve it, don't stall.**
   - Example: A Use Case imports an ORM entity. Removing that import might require a repository interface and a DTO. If those new files fall in the Impact Zone as the direct consequence of keeping Core coherent, create them and `scope justify`. If they fall Outside, defer the whole change to the backlog with `incomplete` severity and explain the refactoring path.

4. **Scope‑safe transformations are always allowed:**
   - Removing framework annotations from domain entities (only if that entity file is in Core).
   - Extracting value objects within the same file/module.
   - Moving business logic from a controller to a use case if both are in Core.
   - Adding input/output DTOs inside the application layer if it is within Core.

5. **The clean architecture rules still apply *in full* during design or full‑project review.**
   - When the scope is the whole project, follow the above rules without any softening.

**Handling violations outside the Core scope** (per [`rules.md`](../rules.md) → Scope-Locking — Three Zones): a file is either in the **Impact Zone** (a dependent or dependency of a file already in Core, discoverable via `devflow-ctl scope impact <file>`) or **Outside**.
- **Impact Zone + one of the six closed coherence reasons** (broken caller, broken import, contract violation, duplicated logic the task just introduced, a test that now fails, a type/schema that must change together): fix it, then record `devflow-ctl scope justify <file> "<reason>"`.
- **Impact Zone without a closed coherence reason, or Outside entirely:** do not edit it. Defer it instead: `devflow-ctl backlog add <file> "<reason>" --severity {incomplete|info}` — use `incomplete` if the in-scope change is functionally incoherent without that follow-up, `info` if it is a separate improvement.

## 9. Design-Time Decisions

The spec's **Architecture** and **Data Structures** sections are where these are decided; an implementation that has to guess them will put code in the wrong layer.

- **Layer of each component** — Entity, Use Case, Adapter or Infrastructure, and the direction of every dependency between them (§1, §2).
- **Ports and adapters** — the interfaces the application layer declares and the outer-layer adapters that implement them (§2).
- **Boundary data** — the DTOs that cross the API or UI boundary, and confirmation that no persistence entity crosses it (§3).
- **Where validation lives** — request shape in the controller, business invariants in entities and value objects (§3).
- **Cross-cutting attachment** — transaction boundaries, unit of work, logging and authorization hooks, and the layer each is attached in (§4).
- **Domain language and illegal states** — the glossary of the terms the feature introduces or changes, and the states the model makes impossible to construct (§12).
- **Parse point** — for each entry of outside data, where it is parsed into a domain type and which type the inner code receives (§13).
- **Testability per layer** — which layers are tested without mocks, with mocked ports, or against real infrastructure (§5).

## 10. Implementation Self-Check

Before marking a task done:

- [ ] No inner-layer file imports a framework, ORM, HTTP or UI package (§1).
- [ ] Use cases reach persistence and external services only through ports (§2).
- [ ] No ORM or persistence entity is returned from an endpoint or handed to the UI (§3).
- [ ] No domain exception extends a framework or transport-specific base type (§3).
- [ ] Entities are tested with no mocks, and use cases with their ports mocked (§5).
- [ ] Every name I introduced matches the spec's glossary, and no constructor or factory accepts a state the spec declared impossible (§12).
- [ ] Outside data is parsed once at its entry point, and the business rules I wrote take domain types and do no I/O (§13).

## 11. Boundary Validation and Structure Decisions — Resolutions C2/C3

- C2 — Validación en borde (shape) + invariante en dominio — AMBAS: request shape is checked at the adapter boundary and business invariants live in entities and value objects; neither replaces the other — see `security.md` §1 and §3 above. What the boundary checks, it hands inward already parsed into a domain type (§13).
- C3 — Layered vs Feature-based vs Hexagonal for the application boundary: the canonical decision criteria live in `project-design.md` §2; the application feature grouping in §4 is that decision applied, not a rival rule.
- ORM-entity exception to the §3 and §7 BLOCK: prototype, internal admin, or BFF with an identical recorded DTO mapping for persistence entities, documented with expiry in the spec; public or versioned APIs never qualify.

## 12. Domain Model & Language

- **What:** When the code names things differently from the people who own the problem, every conversation needs translation, and the translations drift. When the model can represent states the domain forbids, every function must defend against them.
- **Basis and evidence:** ubiquitous language — use the model as the backbone of a language the team uses relentlessly in conversation and in code; a change in the language is a change to the model (Evans, *Domain-Driven Design*, ch. 2; *Domain-Driven Design Reference*, 2015) — **consensus**. The spec's glossary is DevFlow's way of writing that language down; Evans does not prescribe a glossary. "Make illegal states unrepresentable" (Minsky, *Effective ML Revisited*, Jane Street, 2011) — **consensus**.
- **DO:**
  - Name types, functions and modules with the terms of the spec's Domain Glossary; one concept, one name, across code, tests and messages. When the language changes, rename the code with it.
  - Shape domain types so that a state the domain forbids cannot be built: a sum type or enum instead of several booleans that must agree, a value object whose constructor rejects invalid values, required fields instead of optional ones that are "always set in practice". `error-handling.md §1` applies the same idea to failures in implementation.
  - Leave code that is already clear and local as it is — remodeling it for purity is a separate change with its own justification.
- **DON'T:**
  - Introduce a synonym for an existing domain concept (`client` beside `customer`), or reuse one name for two concepts.
  - Model a lifecycle as independent flags (`isPaid`, `isShipped`, `isCancelled`) that allow combinations the domain forbids.

## 13. Parse at the Boundary, Trust Inside; Pure Core

- **What:** Validation that answers only "is this acceptable?" leaves the data as raw as before, so the next function has to ask again — or forgets to. Parsing answers the same question by producing a more precise type, and the type carries the proof inward.
- **Basis and evidence:** "Parse, don't validate" — a parser consumes less-structured input and produces more-structured output; push the burden of proof upward as far as possible, but no further (King, 2019) — **consensus**. *Functional Core, Imperative Shell* (Bernhardt, Destroy All Software, 2012) and the separate talk *Boundaries* (SCNA 2012): pure logic in the core, I/O in a thin shell with few conditionals, simple values between them — **consensus**.
- **DO:**
  - Convert outside data (request, file, message, environment, third-party response) into a domain type once, where it enters — the same point `security.md §1` validates it — and pass that type inward.
  - Let inner code take the parsed type and trust it; a function that needs a non-empty list or a positive amount says so in its parameter type when the language allows.
  - Keep business rules in functions that take values and return values, and keep reading, writing and calling out in the thin layer around them, so the rules are testable without doubles (§5).
- **DON'T:**
  - Re-validate the same raw value at several depths "to be safe" — it spreads one rule across many places, and they drift (`design-principles.md §1`).
  - Read "trust inside" as "skip validation": outside data is still validated at the boundary (`security.md §1`); what changes is that the result is a type, not a boolean.

