# Standards Changelog

Version history for all DevFlow engineering standards. Each standard's current version is declared in its file header.

---

## 2.30.0 — 2026-11-26

### Changed — 2.30.0
- **`git-conventions.md`** (v1.2.1 → v1.3.0): §1 — the body states the problem that motivated the change and why it solves it (Linux kernel, *Submitting patches*; Beams 2014); §3 — cycle commits carry a one-line why and a `Verified-by:` trailer. INFO only. No section renumbered. Refs: F141, Wave 26.

## 2.29.0 — 2026-11-26

### Added — 2.29.0
- **`design-principles.md`** (v1.3.0 → v1.4.0): new §12 *Subtract Before You Add* — remove what the change makes unused, delete instead of commenting out (Romano, Vendome, Scanniello & Poshyvanyk, IEEE TSE 2020; Fowler, *Remove Dead Code*); new §13 *Change the Design, Don't Bolt On* — judge design fit, preparatory refactor first, then the easy change (Beck via Fowler 2015; *The Mikado Method*, 2014). WARN at most. Refs: F134, F135, Wave 26.
- **`clean-architecture.md`** (v2.4.1 → v2.5.0): new §12 *Domain Model & Language* — glossary terms in code, illegal states unconstructible (Evans, *DDD*; Minsky 2011); new §13 *Parse at the Boundary, Trust Inside; Pure Core* (King 2019; Bernhardt 2012). C2 cites §13. Refs: F136, F137, Wave 26.
- **`error-handling.md`** (v1.4.1 → v1.5.0): new §15 *Suppressed Diagnostics* — narrowest suppression with its code and reason, self-expiring forms, no loosening of rules in the change they let pass (TypeScript, typescript-eslint, ESLint, mypy and Rust docs; Hu et al., FSE 2025). WARN at most. §1 cites `clean-architecture.md §12` for the design-time decision. Refs: F138, Wave 26.

### Changed — 2.29.0
- **`project-design.md`** (v2.4.1 → v2.4.2): §1 — following a valid pattern does not mean forcing a requirement into a module that does not model it; cites `design-principles.md §13`.
- All sections appended; none renumbered.

## 2.28.0 — 2026-11-26

### Added — 2.28.0
- **`design-principles.md`** (v1.2.0 → v1.3.0): new §11 *Function Complexity* — stay under the project's threshold (10 by default, NIST SP 500-235 §2.5), reduce by splitting or by testing every branch, flat multiway `switch` as the named exception; CRAP treated as a weak-evidence signal (crap4j), cognitive complexity as the readability measure (Campbell; Muñoz Barón et al., ESEM 2020). §1 gains the clone rule: a change to one copy reaches every copy (Juergens et al., ICSE 2009), with no imposed similarity threshold (Kapser & Godfrey, EMSE 2008; BigCloneBench). WARN at most — no BLOCK. Appended; no section renumbered. Refs: F131, F133, Wave 26.

### Changed — 2.28.0
- **`testing.md`** (v1.5.1 → v1.6.0): §4 — coverage finds what is untested, it is not a quality target (Inozemtseva & Holmes, ICSE 2014; Gopinath et al., ICSE 2014). §15 — mutation runs on the changed code only (Petrović & Ivanković, ICSE-SEIP 2018), each survivor is killed, deleted or recorded as equivalent, with Just et al. (FSE 2014) as the basis; a survivor on changed DoD/business logic is WARN, others INFO. No section renumbered. Refs: F132, Wave 26.

## 2.27.0 — 2026-10-20

### Added — 2.27.0
- **`user-experience.md`** (new, v1.0.0) — flow-level UX for any interface, GUI and command line: task suitability and orientation, navigation and state, error prevention and destructive actions (undo over confirmation), error messages and recovery, protecting user work, feedback and response time, learnability and efficiency, UX writing, internationalization, command-line interfaces, interruptions. Grounded in ISO 9241-110:2020, ISO 9241-11:2018, Nielsen's heuristics and response-time limits (Miller 1968, Card et al. 1991), NN/g, GOV.UK, GNOME HIG, WCAG 2.2, W3C i18n, Unicode CLDR and clig.dev; each section states its sources and evidence level, and BLOCK is reserved for strong-basis, irreversible findings. ISO's *user engagement* principle is deliberately out of scope. Refs: F113, F114, F115, Wave 24.

### Changed — 2.27.0
- **`ui-design.md`** (v2.7.1 → v2.7.2): §9's destructive-action line now owns only placement and cites `user-experience.md §3` for undo/confirmation. No section renumbered.

## 2.26.0 — 2026-10-17

### Added — 2.26.0
- **`rest-api.md`** (v2.5.0 → v2.6.0): new §17 *Contract Test Coverage* — per endpoint, success / validation / authorization / error-shape tests written before the code, asserting the shape and not only the status. Moved here from `devflow-contract` Step 4, which now cites it, so the Planner derives the same tests pre-code. Appended; no section renumbered. Refs: F111, Wave 23.

## 2.25.0 — 2026-10-12

### Changed — 2.25.0
- **Audit remediation (Wave 2–3)** — every standard touched by the 2026-10-12 framework audit; the 7 cross-standard contradictions (C1–C7) resolved with a single canonical owner each; OWASP coverage extended to API Top 10 2023 (BOLA) and LLM Top 10 2025. No section renumbered (append-only), no bullet text duplicated across standards (cite, don't restate):
  - **`security.md`** (v2.6.0 → v2.7.0): BFF pattern + sender-constrained tokens (DPoP/mTLS), `__Host-` cookies, strict `aud`/`iss` + `kid`/`jku` confusion rejection (§2); SSRF defense in depth — egress filtering, metadata-endpoint block, DNS allowlist/anti-rebinding (§4); passkeys/WebAuthn preferred, pepper + cost tuning + 72B bcrypt limit + breach-corpus check (§7); TLS 1.2+ minimum, HSTS `includeSubDomains`/`preload`, cookie attributes (§7); AES-256-GCM/XChaCha20-Poly1305 + envelope + KMS/HSM (§7); stuffing-vs-brute-force rate limiting with jittered backoff, sampled security logging (§7); CSRF tokens primary + `Origin`/`Referer`/Fetch-Metadata, `SameSite` demoted to hardening (§8); BOLA/IDOR BLOCK trigger (§8, §11); LLM prompt-injection/output-handling rows (§8); §8 retitled beyond 2021-only; stack-trace BLOCK removed from §11 (canonical: `error-handling.md §5`).
  - **`rest-api.md`** (v2.4.0 → v2.5.0): status codes 202/304/412/415 added (§3); envelope RECOMMENDED-not-mandatory with JSON:API/HAL/plain-body carve-out + RFC 7240 `Prefer: return=minimal` (§4); versioning trade-offs + no-SemVer-minor-on-URI rule (§5); sort `+field` encoding bug fixed (`-field` preferred), default/max page size mandatory (§6); idempotency scoped per endpoint+caller with body fingerprint + atomic check-then-store citing `concurrency.md §5` (§9); BOLA enforcement, `RateLimit-*`/`Retry-After`, OpenAPI 3.1, webhooks (§8, §10); envelope WARN fires only without a documented convention (§13).
  - **`solid.md`** (v2.4.0 → v2.4.1): OCP WARN gated on real variation, `match` idiomático; `final/sealed` criterion; header interfaces for ports; DIP exceptions (value objects, domain exceptions, stdlib stables); new §12 resolving C1 (YAGNI prevails without a second case).
  - **`clean-architecture.md`** (v2.4.0 → v2.4.1): Dependency Rule = source-time; pure functions for stateless CRUD; C2 dual validation (edge shape + domain invariant, cites `security.md §1`); C3 cites the `project-design.md §2` decision table; ORM-entity BLOCK with documented prototype/admin/BFF exception.
  - **`testing.md`** (v1.5.0 → v1.5.1): new §15 (property-based, mutation, Pact, snapshot pitfalls) + §16 (builders, parallel isolation); seams for legacy, trunk-based E2E exception, Green file-count decoupled from scope, boundary/decision-table/mutation coverage, doubles taxonomy, flaky quarantine.
  - **`performance.md`** (v2.4.0 → v2.4.1): O(1) locality/HashDoS nuance; eager/lazy-via-repository REPLACED by fetch-join/projection (N+1 BLOCK); replica lag/staleness; stampede/singleflight/negative-cache/poisoning; async corrected per-runtime.
  - **`logging.md`** (v1.4.0 → v1.4.1): HMAC+minimization for PII, field-allowlist + redaction + sampling, WORM/hash-chain audit, C6 dual channel, new §14 (CRLF injection, MDC async, OpenTelemetry, cardinality).
  - **`error-handling.md`** (v1.4.0 → v1.4.1): `catch (unknown)` + narrowing, explicit ignore APIs, new §14 fail-fast-vs-Result table, retryable/fatal taxonomy; C7 — §8 cites `concurrency.md §5` as canonical, own retry BLOCK removed.
  - **`concurrency.md`** (v1.4.0 → v1.4.1): concurrency-test sizing guide + new §13 (determinism, quarantine), lock-free/RCU/actor nuance, per-runtime Safe Publication, C7 canonical idempotency §5.
  - **`dependencies.md`** (v1.3.0 → v1.3.1): apps-lockfile vs libs-ranges (C5), reachability-gated BLOCK (VEX/CVSS env), lockfile hash verification, dependency-confusion defenses, new §13 (SBOM CycloneDX/SPDX, EOL).
  - **`accessibility.md`** (v1.3.0 → v1.3.1): WCAG 2.2 additions, C4 alignment (24px floor, 44px recommended, cites `ui-design.md §9`), new §13 legal annex (EAA/ADA/§508).
  - **`git-conventions.md`** (v1.2.0 → v1.2.1): `build`/`ci`/`style` types, `feat!:` + Breaking footer, new §11–§12 (signed commits, DCO, SLSA provenance, merge/squash/rebase + hooks).
  - **`ui-design.md`** (v2.7.0 → v2.7.1): single 4pt base, `#000`/`#fff` contextual, portal overlays, blur-first + live validation, INP/LCP/CLS budgets, AVIF/srcset, forced-colors/prefers-contrast, C4 44px recommended.
  - **`project-design.md`** (v2.4.0 → v2.4.1): §2 decision table Layered/Hexagonal/Feature (C3 canonical — `clean-architecture.md §4` cites here), serverless/edge, shared-kernel nuance.
  - **`event-driven-architecture.md`** (v1.1.0 → v1.1.1): new §13 Outbox + §14 Schema Registry; C7 — cites `concurrency.md §5`, no duplicate BLOCK.
  - **`integration-consumption.md`** (v1.0.0 → v1.0.1): hedging + retry budgets; C7 — cites `concurrency.md §5`, no duplicate BLOCK.
- Refs: framework audit report `docs/devflow/reviews/2026-10-12-framework-audit-report.md` §4–§5.

## 2.24.0 — 2026-09-17

### Changed — 2.24.0
- **Behavioral gap audit (F88)** — every standard reviewed with "what behavioral defect in this domain has no rule or severity?" Three real gaps found and closed, no section renumbered:
  - **`security.md`** (v2.5.0 → v2.6.0): §2 gains a DO/DON'T pair — an authorization decision cached in a session, token, or in-memory flag must be re-evaluated after the underlying permission changes, not trusted from when it was issued. §11 gains the matching WARN trigger.
  - **`error-handling.md`** (v1.3.0 → v1.4.0): §6 gains a DO/DON'T pair — a failure during cleanup/rollback itself must be logged or chained, not allowed to silently replace or discard the original error. §9 gains the matching WARN trigger.
  - **`ui-design.md`** (v2.6.0 → v2.7.0): §6 gains a DON'T — a Loading/Error/Success transition must not resolve into a currently-visible component's state after its underlying selection has changed; the mechanism is `state-lifecycle.md` §6, cited rather than restated (`standards-dry-policy.md`).
  Every other standard's gap either had no behavioral instance to point to (design-principles, solid, clean-architecture, project-design, testing, dependencies, event-driven-architecture, accessibility, logging, git-conventions) or was already owned by one of Wave 20's four new standards (performance → `state-lifecycle.md` §7, rest-api → `integration-consumption.md` §3, concurrency → cited from all three new standards). The four Wave 20 standards themselves have no review history yet and are deferred to the next audit. Full table: `docs/devflow-audit-review-quality.md` → Apéndice §A. Refs: F88.
- **`review-checklist.md`** gains two behavior-oriented items citing the sources above: API-Specific Checks (a response reflects state as of completion, not a stale concurrent read — `concurrency.md §2`) and UI-Specific Checks (a response for a superseded selection does not resolve into the wrong component — `ui-design.md §6`, `state-lifecycle.md §6`). Refs: F89.

## 2.23.0 — 2026-09-17

### New standards — 2.23.0
- **`design-patterns.md`** (new, v1.0.0): the 20th standard — a problem→pattern→when-not-to catalog (Strategy, Factory, Adapter, Repository, Observer/Pub-Sub, State, Command, Decorator, Facade, Builder), the rule to follow an existing project precedent before introducing a second solution to the same problem (§2), that an extension point earns its complexity only with a real or stated second variant (§3, the pattern-selection application of `design-principles.md` §2 YAGNI), and composition over inheritance for variant behavior (§4). Deliberately **no BLOCK trigger by default** — pattern selection is a design-quality concern, not a correctness/safety invariant. Three canonical-owner boundaries recorded in `standards-dry-policy.md` against `design-principles.md` §2, `project-design.md` §2 (architectural vs. tactical pattern selection), and `solid.md` §2 (OCP vs. which pattern implements the extension). Registered in `standards-quick-card.md`, `critical-friend.md`, `standards-loading.md`; linked from Architect, Planner, Implementer. New Reviewer Domain group **5d — Structural Patterns** (single-standard group — subagent 3 was already at the 5-standard cap and design-patterns.md belongs conceptually there, so it is dispatched conditionally instead). Refs: F87, Wave 20.

## 2.22.0 — 2026-09-17

### New standards — 2.22.0
- **`data-persistence.md`** (new, v1.0.0): the 19th standard — schema invariants enforced at the storage layer (§1), migrations that are reversible and backward-compatible across a rolling deploy (§2), transactional boundaries for multi-step writes (§3), referential integrity (§4), indexing driven by query patterns (§5), an explicit logical-vs-physical deletion decision (§6), and multi-tenant data isolation (§7). Three canonical-owner boundaries recorded in `standards-dry-policy.md`: `performance.md` §2 keeps the query-efficiency judgment, `security.md` §2 keeps tenant-data authorization, `concurrency.md` §3 keeps short-critical-section discipline generally — this standard owns the indexing that access patterns require, the schema/query mechanism enforcing tenant isolation, and the same discipline applied to database transactions. Registered in `standards-quick-card.md`, `critical-friend.md`, `standards-loading.md`; linked from the Reviewer's subagent 2 (renamed *Performance, Concurrency & Data*, now 4 standards under the 5-cap) and, per the plan, wired into `devflow-migrate` as its primary consumer (backward-compatibility check now cites `data-persistence.md §2` explicitly). Refs: F86, Wave 20.

## 2.21.0 — 2026-09-17

### New standards — 2.21.0
- **`integration-consumption.md`** (new, v1.0.0): the 18th standard — the client (consumer) side of calling an external service/API/integration the project does not control, distinct from `rest-api.md` (server side) and `event-driven-architecture.md` (async producer/consumer contracts): timeouts on every call (§1), cancellation propagation (§2), retries only on idempotent operations with bounded backoff (§3), observable loading/error states (§4), partial/paginated/stale response handling (§5), a degradation strategy (§6), typed contracts at the boundary (§7). Four canonical-owner boundaries recorded in `standards-dry-policy.md`: `concurrency.md` §5 keeps the idempotency mechanism, `error-handling.md` §8 keeps the general retry rule, `clean-architecture.md` keeps inner-layer isolation from the translated shape — this standard owns *when* a client retry is safe, the integration-boundary application of the retry rule, and *performing* the boundary translation. Registered in `standards-quick-card.md`, `critical-friend.md`, `standards-loading.md`. Reviewer's Domain group 5a — Interfaces extended to trigger on external integration calls, now carrying 3 standards (rest-api, event-driven-architecture, integration-consumption), under the 5-standard cap. Refs: F85, Wave 20.

## 2.20.0 — 2026-09-17

### New standards — 2.20.0
- **`state-lifecycle.md`** (new, v1.0.0): the 17th standard — ownership of state that outlives a single call (one writer per value), derived vs. stored state, invalidation on dependency change, context-scoped reset, subscription/timer/listener teardown, out-of-order async results (cross-linking `behavior-scenarios.md`'s Order and Change-while-in-flight Transition Prompts), work performed only when consumed, and cache key completeness. Transversal — applies whenever a change introduces or modifies state, not gated behind a project-type condition like the conditional standards. Three canonical-owner cross-references recorded in `standards-dry-policy.md`: server-side cache mechanics stay with `performance.md` §3, background-process lifecycle stays with `concurrency.md` §7, async throughput cost stays with `performance.md` §4 — this standard owns invalidation triggers, teardown-for-state, and async-result staleness respectively. Registered in `standards-quick-card.md`, `critical-friend.md`'s scan table, and `standards-loading.md`'s domain-signal table. Linked from Architect, Planner, Implementer, Debugger, Performance Agent, and the Reviewer's subagent 2 (renamed *Performance, Concurrency & State*, still within the 5-standard cap). Refs: F84, Wave 20.

## 2.19.0 — 2026-09-16

### Changed — 2.19.0
- **Phase sections in the remaining 8 standards** — `concurrency.md` (v1.3.0 → v1.4.0), `logging.md` (v1.3.0 → v1.4.0), `dependencies.md` (v1.2.1 → v1.3.0), `rest-api.md` (v2.3.2 → v2.4.0), `event-driven-architecture.md` (v1.0.0 → v1.1.0), `ui-design.md` (v2.5.0 → v2.6.0), `accessibility.md` (v1.2.2 → v1.3.0), `git-conventions.md` (v1.1.0 → v1.2.0). Same format as 2.18.0: **Design-Time Decisions** and **Implementation Self-Check** appended after the last section, no renumbering, every item citing the section it applies. All 16 standards now carry both. Refs: F79.

## 2.18.0 — 2026-09-16

### Changed — 2.18.0
- **Phase sections in the first 8 standards** — `design-principles.md` (v1.1.0 → v1.2.0), `solid.md` (v2.3.0 → v2.4.0), `clean-architecture.md` (v2.3.2 → v2.4.0), `project-design.md` (v2.3.1 → v2.4.0), `security.md` (v2.4.2 → v2.5.0), `error-handling.md` (v1.2.2 → v1.3.0), `testing.md` (v1.4.0 → v1.5.0), `performance.md` (v2.3.2 → v2.4.0). Each gains two sections **appended after its last section, with no renumbering** (every existing `§N` citation stays valid):
  - **Design-Time Decisions** — what the spec must decide and record for this domain, and in which spec section; every item cites the section whose rule it applies.
  - **Implementation Self-Check** — 5–6 checks the author confirms before marking a task done. Phrased as the author's own verification ("no query runs inside a loop over unbounded input"), not as a reviewer's checklist, and not a copy of the Code Review Checklist.
  Until now every standard was written for review only — its mandatory sections were Severity Classification, Code Review Checklist and Limited Scope — so a standard reached the code after the code existed. Refs: F79.

## 2.17.0 — 2026-09-16

### Changed — 2.17.0
- **`testing.md`** (v1.3.0 → v1.4.0): §9 *A minimal Green* clarifies that "no extra branches" means no branch without a failing test that demands it. A reachable case of the requested behavior that no test covers is a missing test — written, seen failing, then implemented — not an extra branch to avoid. Minimal Green limits how much code a test justifies; it never justifies leaving a known wrong behavior untested. Paired with `shared/behavior-scenarios.md` → Discovered During Implementation. Refs: F74.

## 2.16.0 — 2026-09-16

### Changed — 2.16.0
- **`ui-design.md`** (v2.4.2 → v2.5.0): §5 gains a DON'T — an overlay (modal, dialog, drawer) defined inline inside the component that opens it — and §16 gains the matching **WARN** trigger. The rule already existed, but only in `devflow-review/review-checklist.md`, which declared it a **BLOCK** on its own authority while this standard had no trigger for it at all. With the checklist no longer declaring severities, the rule had to live in its standard; it lands as WARN because it is a composition and maintainability concern — a behavioral defect it causes is classified separately by `rules.md` → Behavioral Impact Severity. Refs: F82.

### Fixed — 2.16.0
- **`standards-quick-card.md`**: the logging red flag "exception caught and silently swallowed" cited `logging.md §5`; since `logging.md` v1.3.0 (2.12.0) renumbered its sections, that rule is §6 (§5 is Business/Audit Event Logging). Refs: F82.

## 2.15.0 — 2026-09-09

### Changed — 2.15.0
- **`design-principles.md`** (v1.0.0 → v1.1.0): adds **§5 KISS — Keep It Simple**, the fifth transversal principle. Written to be genuinely distinct from its neighbours rather than a restatement of them: YAGNI (§2) governs *whether* to build a thing at all, KISS governs the *form* of what does get built — a required feature implemented through three layers of dynamic dispatch satisfies YAGNI and violates KISS. Judges simplicity by the cost of reading code cold, not by line count ("simple" is not "short" — a dense one-liner is the same complexity with the names removed), and separates essential complexity, inherent to the problem, from accidental complexity the solution introduced. Premature optimization is framed here as unjustified complexity, cross-linking `performance.md` §6 as the canonical owner of *how* to measure rather than restating its rules (per `standards-dry-policy.md`). Adds a checklist item, a WARN trigger (optimization with no profiling data or performance budget) and an INFO trigger (measurably more indirection than a simpler alternative, not yet causing harm), plus a Limited Scope constraint: simplifying code the task already changes is ordinary cleanup, rewriting an over-engineered module the task merely calls is a separate change that gets backlogged. Registered in `standards-quick-card.md` and `critical-friend.md`. §1-§4 were deliberately **not** renumbered — `event-driven-architecture.md` cites `design-principles.md` §2 and §4 in four places, and citation stability outweighs placing KISS next to YAGNI. Refs: F64.

## 2.14.0 — 2026-09-08

### New standards — 2.14.0
- **`event-driven-architecture.md`** (new, v1.0.0): the 16th standard — producers/consumers as a public contract, delivery guarantees (at-least-once by default; cross-links `concurrency.md` §5 for the idempotency mechanism this requires), event schema versioning, ordering (most transports don't guarantee it globally), dead-letter queues for poison messages, Event Sourcing vs. simple notification (pick the lightest pattern a stated requirement justifies), and CQRS (§7 — applied only with a concrete, current reason; explicitly flags the common failure mode of adopting it as a default "best practice" with no measured symptom driving it, cross-linking `design-principles.md` §2 YAGNI). Conditional standard ("apply only if the project uses events/queues/streams"), registered in `standards-quick-card.md` and `critical-friend.md`'s scan table alongside `rest-api.md`/`ui-design.md`. Linked from the agents that design or implement architecture (`devflow-architect`, `devflow-plan`, `devflow-implement`, `devflow-review`, `devflow-debug`, `devflow-perf`, and the standalone agents that already load `rest-api.md` conditionally). Was previously a single unexplained row in `project-design.md`'s pattern-selection table, with no actual rules — `project-design.md` (→ v2.3.1) now cross-links to it from that row instead of standing alone. Refs: F56, Wave 15.

## 2.13.0 — 2026-09-08

### New standards — 2.13.0
- **`design-principles.md`** (new, v1.0.0): DRY, YAGNI, Separation of Concerns, and Technology Agnosticism — the 4 transversal design principles that apply to every DevFlow cycle (lifecycle and standalone alike), unconditional on stack or feature type, unlike domain-specific standards. Registered as "Always — every request" in `standards-quick-card.md` and `critical-friend.md`'s scan table, and linked from every agent that writes or reviews code (10 standalone agents + `devflow-implement`, `devflow-plan`, `devflow-architect`, `devflow-review`, `devflow-debug`). Not linked from the 3 purely documentation-producing standalone agents (`devflow-docs`, `devflow-templates`, `devflow-tutorial`), which write no production code these principles apply to. Refs: F54, Wave 15.

## 2.12.0 — 2026-09-08

### Updated standards — 2.12.0
- **`logging.md`** (→ v1.3.0): new `## 5. Business/Audit Event Logging` — distinguishes business/audit events (what happened, to whom, when — for traceability and compliance) from technical/diagnostic logs. Requires logging successes as well as failures, keeping audit events independent of the general verbosity level, and append-only storage when the domain needs non-repudiation. Sections after it renumbered (Error Logging §6, Performance & Volume §7, Log Management §8, Code Review Checklist §9, Severity Classification §10, Limited Scope §11). Updated the 2 external citations to `logging.md §5` (now §6) in `error-handling.md` (→ v1.2.2) and `devflow-review/review-checklist.md`. Refs: F52, Wave 15.

## 2.11.1 — 2026-09-08

### Updated standards — 2.11.1
- **`testing.md`** (→ v1.3.0): §1 (Test Pyramid) now explicitly recognizes concurrency/load tests as orthogonal to the unit/integration/E2E pyramid, cross-linking `concurrency.md` §2 — a feature with a business-critical concurrency invariant needs this test budgeted separately, not treated as already covered by pyramid counts. Refs: F51, Wave 15.

## 2.11.0 — 2026-09-08

### Updated standards — 2.11.0
- **`concurrency.md`** (→ v1.3.0): §2 now requires empirical evidence for business-critical atomicity fixes (inventory, balance, unique allocation) — a sequential unit test is explicitly not sufficient; a real concurrency test (simultaneous operations racing for the same contended resource) is required. Reflected in the Code Review Checklist (§8, new item) and Severity Classification (§9, new WARN trigger). Found during the Wave 15 validation run: two full `/devflow` cycles both produced the correct fix, but nothing in the framework *required* the concurrency test that proved it — it existed only because the Planner chose to add one. Refs: F48, Wave 15.

## 2.10.2 — 2026-09-07

### Updated standards — 2.10.2
- **`security.md`** (→ v2.4.2), **`accessibility.md`** (→ v1.2.2), **`concurrency.md`** (→ v1.2.1), **`rest-api.md`** (→ v2.3.2), **`testing.md`** (→ v1.2.2), **`clean-architecture.md`** (→ v2.3.2): reworded 9 Severity-table triggers so each shares a real term with the section body it cites, closing the last warnings from the §12 lightweight semantic citation check (validate-framework.sh) — required for the plan's global Definition of Done (0 errors and 0 warnings on the final tree). No normative change; wording only. Part of the 4.6.0 release.

## 2.10.1 — 2026-09-07

### Updated standards — 2.10.1
- **`security.md`** (→ v2.4.1): §6 now names `error-handling.md §5` as the canonical citation for "stack trace exposed to an external caller"; §6 is the security-angle cross-reference only, avoiding the same finding logged under two section numbers.
- **`error-handling.md`** (→ v1.2.1): §5's Blocker note reciprocates — this section is canonical, `security.md §6` cross-references it.
- **`dependencies.md`** (→ v1.2.1): intro now states it owns the supply-chain depth (OWASP A08); `security.md` §5 covers the same topic at security-scan depth and links back.
- **`performance.md`** (→ v2.3.2): §4 now declares `concurrency.md` §4 the owner of fire-and-forget error handling and sync-over-async correctness hazards; performance.md keeps the throughput angle and links instead of duplicating the rule. Severity table's fire-and-forget BLOCK trigger now cites `concurrency.md §4` as canonical; `standards-quick-card.md`'s matching row updated to match.
- **`clean-architecture.md`** (→ v2.3.1) / **`testing.md`** (→ v1.2.1): §5 (Testing Requirements) and testing.md's intro now cross-link — clean-architecture.md owns per-layer architectural testability, testing.md owns test design depth (AAA, mocking, coverage).

Refs: F17, Wave 13.

## 2.10.0 — 2026-09-07

### Updated standards — 2.10.0
- **`security.md`** (→ v2.4.0): new `## 8. Additional OWASP Top 10 (2021) Coverage` — CSRF (tokens/`SameSite`), insecure deserialization, mass assignment/over-posting, and Insecure Design (A04, threat-modeling tie to the Validation Gate). §5 (Dependency Security) now cross-references `dependencies.md` as the standard that owns A08's supply-chain depth. Sections after the new one renumbered: Security Interactions §9, Code Review Checklist §10, Severity Classification §11, Limited Scope §12. New red flags registered in `standards-quick-card.md`.
- `devflow-reverse/SKILL.md` Step 8b and `reverse-template.md`'s Vulnerability Findings table: OWASP taxonomy updated from the 2017 list (Injection, Broken Auth, Sensitive Data Exposure, XXE, ...) to OWASP Top 10 (2021) A01–A10. Refs: F18, Wave 13.

## 2.9.5 — 2026-09-07

### Updated standards — 2.9.5
- **`rest-api.md`** (→ v2.3.1): added a precedence note to §4 (Response Structure) — RFC 9457 Problem Details (§7) governs error response bodies whenever adopted, prevailing over the success envelope's `errors` field; the two sections previously read as contradictory. Unified the nested-path threshold: §1's "more than 2–3 levels" and the Severity table's ">3 levels" now both read ">3 levels".
- **`accessibility.md`** (→ v1.2.1) / **`ui-design.md`** (→ v2.4.2): fixed a contradictory touch-target threshold — accessibility.md §7 now states the WCAG 2.2 AA floor (**24×24 CSS px**, 2.5.8) as the required minimum and the AAA recommendation (**44×44 CSS px**, 2.5.5, already ui-design.md's own default) as a separate, non-blocking preference. Both standards' Severity tables split the single "below 44×44" WARN into a 24×24 WARN (AA violation) and a 44×44 INFO (AAA gap). Refs: F25, F26, Wave 13.

## 2.9.4 — 2026-09-07

### Updated standards — 2.9.4
- **`testing.md`** (→ v1.2.0): new `## 9. The TDD Cycle (Red → Green → Refactor)` — what a valid Red is (fails for the right reason, not a plumbing error), what a minimal Green is, when to refactor, and the rule that a Green is never committed without a confirmed PASS. Code Review Checklist, Severity Classification, and Limited Scope renumbered to §10/§11/§12. `devflow-implement/tdd-procedure.md` now references this section as the standard it executes. Refs: F34, Wave 13.

## 2.9.3 — 2026-09-07

### Updated standards — 2.9.3
- **`logging.md`, `error-handling.md`, `concurrency.md`, `dependencies.md`, `accessibility.md`** (each → v1.2.0): gained a `Code Review Checklist` section (renumbering Severity Classification and Limited Scope by one), bringing all 14 standards to structural parity (Code Review Checklist + Severity Classification + Limited Scope). `git-conventions.md`'s Limited Scope gap was already closed in v2.9.0 — not repeated here.
- `devflow-review/review-checklist.md` gained matching **Error Handling**, **Concurrency**, **Logging**, **Dependencies** (Universal Checks) and **Accessibility** (UI-Specific) sections — the checklist sections `devflow-review/SKILL.md`'s subagent-3 dimension already assigned but that didn't exist in the file. Refs: F15, Wave 13.

## 2.9.2 — 2026-09-07

### Updated standards — 2.9.2
- **`performance.md`** (→ v2.3.1): Severity table's unbounded-collection BLOCK trigger cited `(§2, §6)`; §6 is *Measure Before Optimizing*, unrelated to pagination — corrected to `(§2)`.
- **`ui-design.md`** (→ v2.4.1): 4 stale citations in the Severity Classification table pointed at sections that no longer hold that content (renumbered by earlier standard restructuring): design-token citations `§4` → `§13` (Design Tokens & Consistency), responsive-behavior citation `§9` → `§3` (Visual Foundation), virtualization citation `§15` → `§11` (Performance). Refs: F16, Wave 13.

## 2.9.1 — 2026-09-07

### Updated standards — 2.9.1
- **`security.md`** (→ v2.3.1): fixed a duplicate `## 10.` — *Severity Classification* keeps §10, *Applying This Standard with a Limited Scope* is renumbered to §11. `security.md` is the most-cited standard in the framework; every `security.md §10` citation was ambiguous before this fix (a repo-wide sweep found none actually pointing at the scope block). Refs: F14, Wave 13.

## 2.9.0 — 2026-09-07

### Updated standards — 2.9.0
- **All 14 standards** (`accessibility.md` → v1.1.0, `clean-architecture.md` → v2.3.0, `concurrency.md` → v1.1.0, `dependencies.md` → v1.1.0, `error-handling.md` → v1.1.0, `git-conventions.md` → v1.1.0, `logging.md` → v1.1.0, `performance.md` → v2.3.0, `project-design.md` → v2.3.0, `rest-api.md` → v2.3.0, `security.md` → v2.3.0, `solid.md` → v2.3.0, `testing.md` → v1.1.0, `ui-design.md` → v2.4.0): "Applying This Standard with a Limited Scope" rewritten to align with the three-zone scope model (`rules.md` → Scope-Locking — Three Zones). Violations outside Core no longer default to a silent TODO/INFO comment; a fix in the Impact Zone with a closed coherence reason gets applied and recorded with `devflow-ctl scope justify`, everything else is deferred with `devflow-ctl backlog add` at `incomplete` or `info` severity. `git-conventions.md` gained a Limited Scope section (§8) for the first time, bringing all 14 standards to parity. Refs: F42, Wave 12.

### New standards — 2.8.0
- **`accessibility.md`** (new, v1.0.0): Accessibility (a11y) standard — extracted from `ui-design.md §10` into its own first-class standard. Covers Perceivable (text alternatives, no color-only meaning), color contrast (WCAG AA), keyboard operability, visible focus, semantics & ARIA (native-first, no `aria-hidden` on focusable elements), forms & errors, and dynamic content & motion (reduced-motion, 200% zoom, target size), with a Severity Classification and limited-scope guidance. Registered in `standards-quick-card.md`, the Critical Friend scan table, and linked from the Architect and the standalone agents' UI-conditional standard set. Part of Wave 3.

### Updated standards — 2.8.0
- **`ui-design.md`** (→ v2.3.0): §10 Accessibility is now a brief pointer to the dedicated `accessibility.md` (essentials retained, full rules moved). §16 Severity Classification accessibility triggers now cite `accessibility.md` (previously an incorrect `§8` self-reference); the touch-target trigger also points to `accessibility.md §7`.

---

## 2.7.0 — 2026-06-15

### New standards — 2.7.0
- **`dependencies.md`** (new, v1.0.0): Dependency Management & Supply Chain standard — minimize the dependency surface, pin versions & commit lockfiles, **vulnerability auditing** (critical/high = release blocker — backs the Finalizer's `Audit Command`), integrity & source trust (typosquatting/dependency confusion), license compliance, deliberate updates, and transitive footprint, with a Severity Classification and limited-scope guidance. Registered in `standards-quick-card.md`, the Critical Friend scan table, and linked from the Architect and the standalone agents' loadable standard set. Part of Wave 3.

---

## 2.6.0 — 2026-06-15

### New standards — 2.6.0
- **`concurrency.md`** (new, v1.0.0): Concurrency & Async standard — shared mutable state, atomicity & race conditions, locking discipline (deadlock avoidance), async discipline (no data-loss fire-and-forget, no sync-over-async), idempotency under at-least-once delivery, safe publication & memory visibility, background-task lifecycle, Severity Classification, and limited-scope guidance. Registered in `standards-quick-card.md`, the Critical Friend scan table, and linked from the Architect and the standalone agents' loadable standard set. Part of Wave 3.

---

## 2.5.0 — 2026-06-15

### New standards — 2.5.0
- **`error-handling.md`** (new, v1.0.0): Error Handling standard — fail fast, **never swallow errors**, catch specifically & preserve cause, translate at layer boundaries, **safe error surfaces** (no internal leaks to callers), resource cleanup & consistency, errors vs. control flow, retries & idempotency, Severity Classification, and limited-scope guidance. Complements `logging.md` (how errors are recorded). Registered in `standards-quick-card.md`, the Critical Friend scan table, and linked from the Architect and the standalone agents' loadable standard set. Part of Wave 3.

---

## 2.4.0 — 2026-06-15

### New standards — 2.4.0
- **`logging.md`** (new, v1.0.0): Logging & Observability standard — structured logging, log levels, sensitive-data redaction (no secrets/PII in logs), correlation/trace context, error logging (no silent swallowing), performance & volume, log management, Severity Classification, and limited-scope guidance. Registered in `standards-quick-card.md` and linked from the Architect and the standalone agents' loadable standard set. Part of Wave 3 of the framework improvement roadmap.

---

## 2.3.0 — 2026-06-10

### New standards — 2.3.0
- **`testing.md`** (new): Full testing standard with Test Pyramid, Arrange/Act/Assert, mock policy, coverage, regression tests, independence, naming, performance, checklist, Severity Classification, and scope guidance. Covers the TDD requirement that was previously undocumented.
- **`git-conventions.md`** (new): Conventional Commits format, branch naming policy, DevFlow commit checkpoints, PR rules, tagging, checklist, and Severity Classification. Replaces hardcoded commit formats scattered across skill files.

### Updated standards — 2.3.0
- **`security.md`**: Added password hashing (Argon2id/bcrypt), JWT pitfalls (`alg:none`, short expiry, no sensitive payload), and MFA guidance (§7).
- **`rest-api.md`**: Error format now recommends RFC 9457 Problem Details (`application/problem+json`) as the preferred format, with a fallback custom envelope (§7).

### Shared framework files — 2.3.0
- **`standards-quick-card.md`** (new): Fast-scan BLOCK-only reference card for the Critical Friend check. Agents load this first; if a red flag matches, they load the full standard. Reduces context consumption.
- **`critical-friend.md`**: Check 1 now references the quick card and adds `testing.md` to the standards table.
- **`devflow/SKILL.md`**: Validation Gate (Step 2) now archives report to `docs/devflow/validations/` immediately and records accepted risks with timestamp. Step 0 checkpoint (`git rev-parse HEAD`) is now auto-executed (read-only, safe in all modes) instead of asking the user.
- **`devflow-finalize/SKILL.md`**: Step 5 renamed to "Archive & Clean Session Memory". Added safeguard: Finalizer checks for archived validation report before deleting session copy.
- **`scripts/validate-framework.sh`** (new): Framework self-validation script. Checks: template variable integrity, broken cross-references, required SKILL.md sections, unreferenced shared files, version headers, Critical Friend step in standalone agents, artifact path consistency. Run with `npm run validate`.
- **`package.json`**: Added `validate` and `validate:fix` scripts.

---

## 2.2.0 — 2026-06-10

### All standards — 2.2.0
Added **Severity Classification** section to all 7 standards:

- Each standard now declares which violations are 🔴 BLOCK, 🟡 WARN, or 🟢 INFO.
- Severity tables cite specific section numbers so agents can reference them deterministically.
- Replaces discrecional judgment for the Reviewer and Validation Gate with explicit triggers.
- Standards updated: `solid`, `clean-architecture`, `security`, `performance`, `rest-api`, `project-design`, `ui-design`.

### shared — 2.2.0 (framework files)
- **`critical-friend.md`** (new): Shared step-by-step Critical Friend procedure for standalone agents. Includes 4 checks, output format with standard citations, and severity routing.
- **`rules.md`**: Fixed "NEVER auto-run tests" contradiction — now explicitly scoped to Pair mode and standalone agents (Standard mode and CI mode exceptions documented). Updated Critical Friend Principle to require standard citation per finding. Added reference to `critical-friend.md`.
- **`memory-conventions.md`**: Clarified lock scope — lock is per-cycle (Orchestrator), not per-agent; sub-agents in the same cycle do not need to re-acquire.
- **`artifact-checklist.md`**: Added explicit BLOCK and WARN trigger tables to Validation Gate section. "At least one assumption challenged" now allows "no fragile assumptions — justification: …" to prevent invented challenges. Added validation report archival path (`docs/devflow/validations/`).
- **`devflow/SKILL.md`**: Fixed duplicate iteration loop rows (merged into one 5↔6 row). Added Phase 4 gap explanation note. Added CI mode exception: BLOCK findings from Validation Gate fail the CI pipeline (not auto-accepted).
- **`devflow-refactor/SKILL.md`**: Added Step 1.5 (Critical Friend Check).
- **`devflow-perf/SKILL.md`**: Added Step 1.5 (Critical Friend Check).
- **`devflow-debug/SKILL.md`**: Added Step 1.5 (Critical Friend Check).
- **`devflow-migrate/SKILL.md`**: Added Step 1.5 (Critical Friend Check).

---

## 2.1.0 — 2026-05-22

### ui-design — 2.1.0
- Comprehensive expansion: 108 → 348 lines
- Added detailed design principles, interaction patterns, and trade-off analysis
- Enhanced checklist with accessibility and responsive design criteria

---

## 2.0.0 — 2026-04-29

### All standards — 2.0.0
Complete technology-agnostic rewrite across all 7 standards:

- **solid:** Generic pseudo-code examples, SOLID interactions & tensions, code review checklist, limited scope section
- **clean-architecture:** Technology-agnostic examples, dependency rule clarified, limited scope section
- **security:** Transport security, data protection at rest, rate limiting added, checklist, limited scope section
- **performance:** Async/resource/caching interactions, checklist, limited scope section
- **rest-api:** Idempotency, documentation, security & safety, checklist, limited scope section
- **project-design:** Architecture Spec documentation, checklist, limited scope section
- **ui-design:** Interactions & trade-offs, checklist, limited scope section

---

## 1.0.0 — 2026-04-20

### Initial release
- 7 standards created: SOLID, Clean Architecture, Security, Performance, REST API, Project Design, UI Design
- Strict DO/DON'T format
- Private Library approach: standards loaded exclusively by DevFlow agents
- Original technology-specific examples (later rewritten in 2.0.0)

---

## Version Policy

- **Major (X.0.0):** Breaking changes to standard rules or structure
- **Minor (X.Y.0):** New sections, expanded coverage, significant additions
- **Patch (X.Y.Z):** Clarifications, typo fixes, non-semantic adjustments
- Each standard may version independently when only one standard changes.
- All standards share a major version bump when a framework-wide rewrite occurs.
