# DevFlow Engineering Standards: Design Principles (Technology-Agnostic)

> **Version:** 1.4.0 | **Last Updated:** 2026-11-26

> **Note on examples:** All code-like fragments are illustrative. Replace them with the actual language/framework conventions of the detected stack.

Apply these transversal principles to **every** DevFlow cycle — lifecycle and standalone alike, in every phase from Brainstorm through Finalize. Unlike domain-specific standards (REST API, UI Design), none of them is conditional on stack or feature type: they apply to every request, every review, every refactor.

## 1. DRY — Don't Repeat Yourself

- **What:** Knowledge duplicated in two places drifts — one copy gets updated, the other doesn't, and now there are two answers to the same question.
- **DO:**
  - Extract a shared abstraction once a piece of logic or knowledge is duplicated a **third** time (the "rule of three"). Extracting on the second occurrence often guesses the wrong abstraction before the pattern is clear; waiting past the third lets drift set in.
  - Prefer duplicating simple, unlikely-to-change code over introducing a premature abstraction that couples two callers that don't actually share a reason to change together.
  - When a change touches a fragment that has copies, check every copy in the same change: apply the same fix to each, or unify them. Inconsistent changes to clones are frequent and a measurable source of faults (Juergens et al., *Do Code Clones Matter?*, ICSE 2009); the duplication itself is not always harmful — many clones studied in practice were benign or helpful (Kapser & Godfrey, EMSE 2008) — so the defect to look for is the copy the change forgot. When the project has a duplication tool, its result is evidence (`devflow-ctl evidence → duplication`); its similarity threshold is the project's, since no published threshold has agreement behind it.
  - Treat two standards, two SKILL.md files, or two config files explaining the same rule the same way as duplication — DRY applies to documentation and configuration, not only to code (see [standards-dry-policy.md](../standards-dry-policy.md) for how this applies to DevFlow's own standards).
- **DON'T:**
  - Apply DRY to **coincidental** similarity — two pieces of code that look alike today but represent different business rules that will diverge later should stay separate. Merging them creates a false coupling that breaks the moment one rule changes and the other doesn't. Prefer duplication over the wrong abstraction.
  - Chase 100% DRY at the cost of indirection (a generic helper with five boolean flags) that is harder to follow than the duplication it replaced.
  - Delete duplication only to satisfy a similarity percentage — the number is a pointer to look, not a rule.

## 2. YAGNI — You Aren't Gonna Need It

- **What:** Building for a hypothetical future requirement costs real complexity now for a benefit that may never materialize.
- **DO:**
  - Implement only what the current, concrete requirement needs. Add the extension point, the configuration option, or the abstraction layer when a **second real use case** appears — not in anticipation of one.
  - When tempted to add a flag, parameter, or layer "in case we need it later," ask: is there a concrete, currently-known requirement for this, or is it speculative? If speculative, don't build it.
- **DON'T:**
  - Add a plugin system, a generic configuration layer, or a heavier architectural pattern (e.g., CQRS, event sourcing — see [event-driven-architecture.md](./event-driven-architecture.md) § CQRS) because it "might scale better," with no concrete, current need driving it.
  - Use YAGNI as an excuse to skip design work that a foreseeable, already-committed near-term requirement makes necessary — YAGNI is about hypothetical futures, not about ignoring stated requirements.

## 3. SoC — Separation of Concerns

- **What:** A unit of code should have one reason to change, and that reason should be intelligible without also understanding unrelated concerns folded into it.
- **DO:**
  - Separate what varies for different reasons: business rules from I/O, presentation from domain logic, configuration from behavior. This is the general principle that SOLID's Single Responsibility Principle (`solid.md` §1) and Clean Architecture's layering (`clean-architecture.md` §1) are specific applications of.
  - Draw the boundary at the **axis of change**, not at an arbitrary technical layer — two things that always change together for the same business reason belong together, even if one looks like "validation" and the other "persistence."
- **DON'T:**
  - Split code into layers or modules that always change in lockstep — that isn't separation, it's the same concern spread across files, adding navigation cost with no isolation benefit.
  - Mix orthogonal concerns in one function or class because "it's convenient here" — a request handler that also contains business rules and raw queries is the same violation regardless of what the framework calls that file.

## 4. Technology Agnosticism

- **What:** A decision that only works with today's specific database, framework, or vendor is a decision the project pays to undo the moment that dependency needs to change — even when no change is currently planned.
- **DO:**
  - Define domain/business logic against abstractions (ports/interfaces) the project owns, not against a specific library's types — see `clean-architecture.md` §1 (the Dependency Rule) for the architectural mechanism that enforces this.
  - Shape the abstraction from the **problem domain**, not by mirroring whatever the current framework/library happens to expose — an interface that is just a copy of the vendor SDK's shape doesn't buy independence from it.
- **DON'T:**
  - Let a specific database's query language, a specific cloud provider's SDK types, or a specific framework's request/response objects leak into domain or business-logic code.
  - Treat "agnostic" as "reinvent everything from scratch" — using a framework's own tested primitives inside the infrastructure/adapter layer is correct; the constraint is on where the dependency is allowed to reach, not on avoiding frameworks altogether.

## 5. KISS — Keep It Simple

- **What:** Complexity the problem did not require is a tax paid on every future read, change, and debugging session by people who never chose to take on that debt. The relevant question is never "is this clever?" but "is this the least machinery that fully solves the stated problem?"
- **DO:**
  - Judge simplicity by the cost of **reading** the code cold — how many concepts someone must hold in their head at once to follow it — not by line count, and not by how sophisticated the technique is.
  - When two designs both satisfy the requirement, take the one with fewer moving parts (fewer layers of indirection, fewer new concepts introduced), even when the other is more general or more elegant. Generality that no current requirement uses is complexity without a payer.
  - Separate **essential** complexity, which is inherent to the problem and cannot be removed, from **accidental** complexity, which the chosen solution introduced. Only the second kind is worth attacking; trying to make an irreducibly hard problem look simple usually just hides it.
- **DON'T:**
  - Optimize before a measurement shows a real bottleneck — an unmeasured optimization pays complexity now for a benefit nobody has confirmed exists (`performance.md` §6 is the canonical owner of *how* to measure; the point here is that optimization without that evidence is unjustified complexity).
  - Confuse this with YAGNI (§2). YAGNI governs **whether** to build a thing at all; KISS governs the **form** of what does get built. A genuinely required feature implemented through three layers of dynamic dispatch satisfies YAGNI and violates KISS — and the reverse is just as possible.
  - Read "simple" as "short." A dense one-liner chaining five operations is not simpler than four named steps; it is the same complexity with the names removed, which makes it harder to read, not easier.

## 6. Code Review Checklist
When reviewing, verify:
- [ ] A given piece of business logic or knowledge exists in exactly one place — no independent reimplementation of the same rule (§1).
- [ ] No abstraction, configuration layer, or architectural pattern was introduced for a hypothetical future need with no concrete, current requirement driving it (§2).
- [ ] Each module/function has one axis of change; unrelated concerns (I/O, business rules, presentation) are not folded into the same unit (§3).
- [ ] Domain/business logic depends on interfaces the project owns, not directly on a specific framework/library/vendor's types (§4).
- [ ] No solution carries more machinery than the stated problem requires — no indirection layer, generality, or optimization that a current requirement or a measurement does not pay for (§5).
- [ ] A behavior change made to one copy of a duplicated fragment was made to every copy, or the copies were unified (§1).
- [ ] No new or changed function exceeds the project's complexity threshold without its branches tested; a complexity gate result, when configured, is read as evidence (§11).
- [ ] Code the change leaves unused — branches, flags, parameters, functions, commented-out blocks — was removed in the same change (§12).
- [ ] A requirement the existing design did not anticipate was met by restructuring first (preparatory refactor, behavior-preserving) rather than by another special case wedged into it (§13).

## 7. Severity Classification

Use when raising findings in code review or the Validation Gate. Always cite this file and section (e.g., `design-principles.md §1`).

| Severity | Triggers |
|----------|---------|
| 🔴 **BLOCK** | *(none by default — these are design-quality principles, not correctness or safety invariants; a violation here degrades maintainability, it doesn't on its own cause data loss or a security breach. If a specific project's constraints make one of these non-negotiable, that project documents its own BLOCK trigger in `AGENTS.md`.)* |
| 🟡 **WARN** | The same business rule, validation, or calculation independently reimplemented in 2+ places and already diverging (§1); a new abstraction, config layer, or architectural pattern added with no current concrete requirement for it (§2); domain/business logic directly importing a specific ORM/framework/vendor SDK type (§4); an optimization that trades readability for speed with no profiling data or performance budget behind it (§5); a behavior change applied to one copy of a duplicated fragment and not to its sibling in the same codebase (§1); a new or changed function over the project's complexity threshold (10 when the project sets none) whose branches are not covered by tests (§11); code the diff itself leaves dead — unreachable branches, unused parameters or functions, commented-out blocks (§12); a new requirement added as one more special case (`if`, flag, type check) in a unit the spec marked `needs-restructure`, without the planned preparatory refactor (§13) |
| 🟢 **INFO** | A third near-identical occurrence of logic that hasn't been extracted yet — the rule-of-three threshold (§1); a module mixing two concerns that haven't caused a problem yet but will complicate the next change (§3); a vendor-specific type used correctly in an adapter/infrastructure file, flagged only to confirm the boundary is intentional (§4); a design that solves the requirement through noticeably more indirection than a simpler alternative would, where the extra machinery is not yet causing harm (§5); a new or changed function over the complexity threshold whose branches are all tested — splitting it is still worth considering (§11); pre-existing dead code in a file the diff touches, outside what the change made unused — noted, not deleted outside scope (§12) |

## 8. Applying This Standard with a Limited Scope

When reviewing or modifying code in a **specific set of files**, follow these constraints:

1. **Only apply these principles within the approved Core scope.** If a DRY/YAGNI/SoC/agnosticism/KISS violation exists outside Core, apply the Impact Zone / backlog handling below rather than editing it directly.
2. **Extracting a shared abstraction (DRY) that would live outside Core** is not automatically in scope — a third-occurrence duplication is real, but the extraction target may fall in the Impact Zone or Outside. Justify it as a coherence change only if leaving the duplication would make the Core change itself incoherent; otherwise, backlog it.
3. **Removing genuinely unused speculative code (YAGNI) is always in scope** when it's inside a file you're already modifying — deleting dead flexibility nobody uses is a required cleanup, not an opportunistic change.
4. **Simplifying (KISS) code you are already changing is in scope; simplifying code you are not is not.** Reducing the machinery of a function this task already modifies is ordinary cleanup. Rewriting an over-engineered module the task merely calls is a separate change — backlog it, so the simplification gets reviewed on its own merits rather than riding along inside an unrelated diff.
5. **Complexity (§11) is judged on the functions the diff adds or changes.** A pre-existing complex function the task only calls is backlogged, not split as a side effect.
6. **Do not perform a large-scale SoC/agnosticism refactor** (splitting a module, introducing a new port/interface layer across many callers) as a side effect of an unrelated task — propose it separately so the diff is reviewable on its own.

**Handling violations outside the Core scope** (per [`rules.md`](../rules.md) → Scope-Locking — Three Zones): a file is either in the **Impact Zone** (a dependent or dependency of a file already in Core, discoverable via `devflow-ctl scope impact <file>`) or **Outside**.
- **Impact Zone + one of the six closed coherence reasons** (broken caller, broken import, contract violation, duplicated logic the task just introduced, a test that now fails, a type/schema that must change together): fix it, then record `devflow-ctl scope justify <file> "<reason>"`.
- **Impact Zone without a closed coherence reason, or Outside entirely:** do not edit it. Defer it instead: `devflow-ctl backlog add <file> "<reason>" --severity {incomplete|info}` — use `incomplete` if the in-scope change is functionally incoherent without that follow-up, `info` if it is a separate improvement.

## 9. Design-Time Decisions

Record these in the spec's **Design Decisions** and **Reusability Decisions** so the Planner and Implementer inherit them instead of re-deciding them in code.

- **Single owner per rule** — for every business rule, validation or calculation the feature touches, name the existing implementation that will be reused, or state why a new one is needed and what happens to the old one (§1).
- **Needed now vs. speculative** — which requested capabilities have a current requirement, and which flexibility is deliberately *not* built yet (§2).
- **Axis of change per module** — for each new or changed module, the one reason it would change (§3).
- **Framework boundary** — which vendor, ORM or framework types may appear in which layer, and which ports the project owns instead (§4).
- **Simplest sufficient design** — the least machinery that meets the requirements; any extra indirection names the current requirement or measurement that pays for it (§5).
- **Design fit** — whether the requirement fits the current design (`fits`) or needs it restructured first (`needs-restructure`), what would have been built had the requirement existed from the start, and the behavior-preserving steps that get there (§13).
- **What the change removes** — code, flags or paths the new design makes unnecessary (§12).
- **Complexity budget** — the threshold the project enforces (its complexity gate or linter rule, or 10 by default), and any function the design expects to exceed it, with why (§11).

## 10. Implementation Self-Check

Before marking a task done, the author of the code confirms:

- [ ] Searched for existing logic that already implements each rule or validation before duplicating it (§1).
- [ ] No parameter, hook, option or abstraction was added without a current caller (§2).
- [ ] Each changed unit can be described in one sentence without "and" joining unrelated concerns (§3).
- [ ] No vendor SDK, ORM or framework type was imported into domain or business code (§4).
- [ ] No layer only forwards calls to the next one; a reader can follow the change without the plan (§5).
- [ ] Every copy of a fragment this change modified got the same change, or the copies were unified (§1).
- [ ] Nothing my change made unused is left behind, and no code was commented out instead of deleted (§12).
- [ ] If the plan included a preparatory refactor, it landed in its own behavior-preserving step, with the regression suite green before and after, before the feature change (§13).
- [ ] Each function I added or changed is under the complexity threshold, or its branches are all tested and the reason it stays complex is stated (§11).

## 11. Function Complexity

- **What:** Every independent path through a function is one more case to understand and to test. A complex function with untested branches is where change risk concentrates: its untested paths change behavior without any test noticing.
- **Basis and evidence:** cyclomatic complexity (McCabe, *A Complexity Measure*, IEEE TSE 1976) counts independent paths and so the minimum number of tests that cover them. NIST SP 500-235 (Watson & McCabe, *Structured Testing*, 1996, §2.5) keeps McCabe's limit of **10**, notes limits up to 15 have been used, and reserves anything above 10 for projects with specific advantages (experienced staff, formal design, a comprehensive test plan) that accept the extra testing effort — **consensus**, the number itself is not strongly validated. Cyclomatic complexity measures testability, not readability; cognitive complexity (Campbell, SonarSource) targets understandability and correlates with comprehension time (Muñoz Barón, Wyrich & Wagner, ESEM 2020) — **moderate**. CRAP (Savoia & Evans, crap4j, 2007) combines complexity and coverage into one risk score; it is a practitioner heuristic with no empirical validation found — **weak**, use it as a signal, never as a rule.
- **DO:**
  - Keep each function under the project's complexity threshold — the one its complexity gate or linter rule enforces, or 10 when the project sets none.
  - Reduce an over-threshold function by splitting it along its decisions, by testing every branch, or both. Complexity with tested branches is a readability cost; complexity with untested branches is a correctness risk — fix the second first.
  - Treat a flat multiway decision (one `switch`/`match` mapping cases to results) as the exception NIST names: it may exceed the number while staying easy to read; ask whether a table or polymorphism would read better, and leave it if not.
  - Read the project's complexity gate, when configured, as evidence (`devflow-ctl evidence → complexity`) rather than recounting paths by hand.
- **DON'T:**
  - Split a function only to satisfy the number, scattering one decision across helpers that must be read together — that moves the complexity, it does not remove it (§5).
  - Raise the threshold, or add a suppression, to make one function pass the gate (`error-handling.md §15` owns how a suppression must be justified).
  - Treat a single metric value as proof that code is good or bad; the metric points where to look.

## 12. Subtract Before You Add

- **What:** Code nobody needs still costs: every reader must work out that it is unused before they can ignore it, and every change must keep it compiling. Removing what a change makes unnecessary is part of the change.
- **Basis and evidence:** in a multi-study investigation (interviews plus controlled experiments), dead code hindered source-code comprehensibility, and the authors recommend avoiding it and using detection tools (Romano, Vendome, Scanniello & Poshyvanyk, *A Multi-Study Investigation into Dead Code*, IEEE TSE 46(1), 2020) — **moderate**; the effect on maintainability was mixed, with harm reported when developers work on unfamiliar code. *Remove Dead Code* is a catalogued refactoring (Fowler, *Refactoring*, 2nd ed.) — **consensus**.
- **DO:**
  - Before adding a branch, parameter or flag, check whether the change lets you remove one instead — a simpler shape that absorbs the new case is better than one more case.
  - Delete what the change leaves unused, in the same change: unreachable branches, parameters no caller passes, functions no caller calls, feature flags whose rollout is over.
  - Delete code instead of commenting it out — version control keeps the history.
  - Delete code that a surviving mutant shows nothing depends on, rather than writing a test that pins it (`testing.md §15`).
- **DON'T:**
  - Keep code "in case we need it again" — that is the speculative flexibility YAGNI (§2) forbids, after the fact.
  - Delete code outside the change's scope because it looks unused: confirm it has no caller (search, reflection, configuration, public API consumers), and backlog it when it is outside Core (§8).

## 13. Change the Design, Don't Bolt On

- **What:** A requirement the current design did not anticipate, added as one more special case, makes the design a little less true each time: the next reader sees a structure that no longer matches the problem. When the requirement does not fit, the right move is usually to reshape the design so it would have fitted, then add the requirement.
- **Basis and evidence:** "make the change easy (warning: this may be hard), then make the easy change" (Kent Beck, quoted and worked through in Fowler, *An example of preparatory refactoring*, martinfowler.com, 2015); prerequisite restructurings mapped and delivered in safe steps (Ellnestam & Brolund, *The Mikado Method*, Manning, 2014) — **consensus** (practitioner guidance; no controlled study compares the two approaches).
- **DO:**
  - At design time, ask whether the requirement fits the current design. If not, ask what would have been built had the requirement existed from the start, and record the answer as the target (`needs-restructure`).
  - Get there with a **preparatory refactor** first — behavior-preserving steps, each with the existing tests green before and after — and only then add the requirement as the easy change.
  - Split a large restructuring into pieces that can each be delivered and reviewed on their own; map their prerequisites first when one change forces another.
  - Leave a design that already fits as it is — this is a check, not a mandate to rewrite.
- **DON'T:**
  - Add the new case as another `if`, flag or type check inside a unit whose structure does not model it, when the spec has identified that the design does not fit.
  - Mix the restructuring and the new behavior in one step — a reviewer cannot tell which change broke what.
  - Rewrite from scratch when a sequence of small, tested restructurings gets there; the larger the jump, the less of it the tests can vouch for.

