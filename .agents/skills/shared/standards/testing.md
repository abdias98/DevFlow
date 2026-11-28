# DevFlow Engineering Standards: Testing (Technology-Agnostic)

> **Version:** 1.6.0 | **Last Updated:** 2026-11-26

> **Note on examples:** All tool names, directory names, and code fragments are illustrative. Replace them with the actual test runner, utilities, and conventions of the detected stack.

Apply these principles to all tests you design, generate, or review. TDD is non-negotiable in DevFlow — this standard defines what "good tests" means. For the architectural side of testability per layer (why Entities need zero mocks, Use Cases mock at the port boundary), see [clean-architecture.md](./clean-architecture.md) §5.

## 1. Test Pyramid

- **What:** The ratio of test types determines the speed and reliability of your test suite.
- **DO:**
  - Maintain a pyramid: many unit tests at the base, fewer integration tests in the middle, minimal E2E tests at the top.
  - Aim for unit tests to cover the majority of logic, integration tests to verify boundaries, and E2E tests to validate the critical user journey only.
  - Make unit tests the default. Reach for integration tests when verifying I/O boundaries (DB, HTTP, file system). Use E2E tests sparingly — they are slow and brittle.
- **DON'T:**
  - Invert the pyramid (many E2E, few unit tests) — it produces a slow, brittle, and expensive suite.
  - Skip unit tests in favor of integration tests "because they test more" — integration tests are slower and harder to isolate failures.
  - Write tests that depend on the order in which they run. Each test must be fully independent.
- **Concurrency/load tests are orthogonal to this pyramid, not a layer within it.** A feature with a business-critical concurrency invariant (see `concurrency.md` §2) needs a test that launches multiple simultaneous operations against the same contended resource — this is neither a unit test (it isn't sequential) nor a full E2E test (it isn't validating a user journey). Budget for it separately; do not skip it because "the pyramid is already covered" by unit/integration/E2E counts.

## 2. Test Anatomy — Arrange / Act / Assert

- **What:** Every test must have a clear, three-part structure.
- **DO:**
  - **Arrange:** Set up inputs, dependencies, and state. Use factories or builders for complex objects.
  - **Act:** Call the single unit under test. One action per test.
  - **Assert:** Verify the exact outcome expected. One logical assertion per test (multiple `.assert` calls on the same subject are fine; multiple unrelated assertions are not).
  - Name tests as: `{subject} — {scenario} — {expected outcome}`. Example: `createOrder — when stock is zero — should throw OutOfStockError`.
- **DON'T:**
  - Write tests that do many things ("test the whole flow in one test") — they produce unreadable failure messages.
  - Assert on implementation details (private methods, internal state, specific call counts unless required by the contract).
  - Use production data in tests. Generate realistic fake data with factories or fixtures.

## 3. What to Mock and What Not to

- **What:** Over-mocking produces tests that pass but do not verify real behavior.
- **DO:**
  - Mock external I/O: network calls, database queries, file system, time (`Date.now()`, `clock`), randomness.
  - Mock at the port/interface boundary (the abstraction defined in the application layer) — never mock a concrete implementation directly, except for the legacy/stdlib seam below.
  - Prefer test doubles (fakes, stubs) over full mock libraries for simple cases — a fake repository that stores data in memory is more reliable than a mock with fragile expectations.
  - Use the right double for the job: dummy (placeholder never exercised), stub (canned answers), spy (records calls for later verification), mock (verifies a specific interaction), fake (working in-memory implementation). Prefer stub/fake over mock where the interaction itself is not the requirement.
  - Exception — concrete seam in legacy or stdlib code: where no port exists yet (a legacy concrete collaborator, stdlib time/randomness such as `Date.now()`), substituting the concrete seam or a thin clock/random wrapper is acceptable. Introduce a proper port when the seam grows beyond time/randomness.
- **DON'T:**
  - Mock domain logic — test it directly with unit tests. If domain logic is hard to test without mocking, it is a design problem (missing abstraction, hidden dependency).
  - Mock everything by default. If you can use a real, fast, in-memory alternative (SQLite, in-process HTTP client, in-memory cache), prefer it.
  - Mock the unit under test itself. You are testing the unit — mocking it defeats the purpose.

## 4. Test Coverage

- **What:** Coverage is a lagging indicator — high coverage does not guarantee correctness.
- **DO:**
  - Require tests for every happy path, at least one edge case, and at least one failure/error scenario (as defined in DevFlow's plan template).
  - Use coverage as a floor, not a target. A test that merely executes a line without asserting anything is worse than no test.
  - Use coverage to find what is not tested, not to grade how well it is tested: across 31,000 suites, coverage correlated only low-to-moderately with fault-detection effectiveness once suite size was controlled (Inozemtseva & Holmes, ICSE 2014; Gopinath, Jensen & Groce, ICSE 2014, report a stronger link for statement coverage — the question is contested, so neither result makes coverage a quality target).
  - Prioritize coverage of: domain logic, use cases, error paths, and boundary conditions.
  - Cover boundary values explicitly (min-1 / min / max / max+1, empty / single / full, zero / negative) for every numeric, length, or range rule — "happy + 1 edge + 1 failure" alone is insufficient for branching logic.
  - Use decision tables for combinational rules (each condition combination maps to its expected outcome) so no branch hides behind line coverage.
  - Track branch coverage separately from line coverage — an executed line is not a verified branch — and use mutation score (mutants killed over total mutants) as the strength signal on critical logic; see §15 for the mutation-testing technique.
  - Track coverage trends over time. A drop in coverage on a new feature signals missing tests.
- **DON'T:**
  - Chase 100% coverage mechanically — trivial getters, generated code, and framework boilerplate do not need tests.
  - Write assertions that always pass (e.g., `assert true === true`) to inflate coverage.
  - Remove tests to fix a failing suite — fix the code or the test, never delete the signal.

## 5. Regression Tests

- **What:** A regression test proves a bug is fixed and cannot silently return.
- **DO:**
  - Write a failing reproduction test BEFORE applying any fix (Red → Green).
  - The reproduction test must fail with the original bug present and pass only after the fix.
  - Name it explicitly: `{subject} — regression — {bug description or ticket ID}`.
  - Keep regression tests in the suite permanently — they document history and prevent re-introduction.
- **DON'T:**
  - Fix a bug without a regression test. Without it, the bug will return.
  - Write a regression test after the fact from memory — the test may not actually catch the original defect.

## 6. Test Independence & Isolation

- **What:** Tests that depend on each other or on shared state are unreliable.
- **DO:**
  - Reset state between tests: use `beforeEach`/`setUp`/`teardown` to restore a clean baseline.
  - Use transactions that roll back, or in-memory stores that reset, for database-backed tests.
  - Run tests in parallel safely — no shared mutable state, no reliance on execution order.
  - For parallel runs against a shared database, isolate by schema or transaction per worker, or by unique identifiers per test — never mutate a single shared dataset in place.
  - Quarantine flaky or timing-dependent tests explicitly: control time with a mock clock, await asynchronous work deterministically (no fixed sleeps), and track a flaky test separately until its root cause is fixed — never retry a red suite until it turns green.
  - Use unique identifiers (UUIDs, random names) in integration tests to avoid collisions.
- **DON'T:**
  - Rely on test execution order. Randomize order periodically to surface hidden dependencies.
  - Share test fixtures across unrelated test files without explicit reset.
  - Allow a test to leave side effects (created files, DB records, running processes) that affect other tests.

## 7. Test Naming & Organization

- **What:** A failing test should communicate the problem without reading the code.
- **DO:**
  - Group tests by the unit they test (one test file per production file is a sensible default).
  - Use descriptive names: `should throw OutOfStockError when quantity exceeds available stock` over `test_1`.
  - Use nested `describe`/`context` blocks to group scenarios for the same subject.
  - Place tests in a mirror structure of the source: `src/orders/create-order.ts` → `tests/orders/create-order.test.ts`.
- **DON'T:**
  - Name tests after implementation details (`test_callsRepositorySave`) — name them after behavior.
  - Put multiple unrelated subjects in the same test file.
  - Use numbered test names (`test_1`, `test_2`) that require reading the code to understand.

## 8. Test Performance

- **What:** A slow test suite gets skipped.
- **DO:**
  - Keep the unit test suite under 30 seconds for a typical project.
  - Use in-memory alternatives to slow resources (in-memory DB, local file stubs) for unit and integration tests.
  - Tag slow tests (E2E, load tests) and run them separately in CI, not on every commit.
  - Exception — trunk-based delivery with ephemeral environments: when every change gets an isolated ephemeral environment with seed data, a small smoke subset of E2E may run per change; keep the full E2E suite gated on pre-release or nightly.
  - Parallelize independent test suites.
- **DON'T:**
  - Add real `sleep`/`delay` calls in tests. Control time with a mock clock.
  - Run the full E2E suite on every push — gate it on a pre-release or nightly pipeline (except for the ephemeral-environment smoke subset above).

## 9. The TDD Cycle (Red → Green → Refactor)

- **What:** TDD is non-negotiable in DevFlow (see the standard's opening line). This section defines what makes each phase of the cycle valid — [tdd-procedure.md](<{{SKILLS_DIR}}/devflow-implement/tdd-procedure.md>) is the concrete *execution* of this standard; this section is the *rule* it implements.
- **A valid Red:**
  - The test fails **for the right reason** — the assertion fails because the behavior doesn't exist yet, not because of a typo, a missing import, or a setup error. A Red that fails on a `ReferenceError`/`ImportError` is not a valid Red — fix the test's own plumbing first, then re-run it to see the *real* failure.
  - The test must be confirmed failing before any production code is written. Writing the implementation first and the test second is not TDD, even if the test happens to pass afterward.
- **A minimal Green:**
  - Write the smallest change that makes the failing assertion pass — no extra branches, no unrequested generalization, no unrelated cleanup folded into the same step.
  - A Green that also silently fixed a different failing test, or that changed behavior outside the task's declared files, may signal the task was mis-scoped — flag it rather than accepting the extra change quietly. File count alone is not the verdict: a minimal Green can legitimately touch several files (production code plus its test plus a factory), and scope is decided by `rules.md` → Scope-Locking, not by counting files.
  - "No extra branches" means no branch **without a failing test that demands it**. A reachable case of the requested behavior that no test covers is not an extra branch to avoid — it is a missing test: write it, see it fail, then add the branch. Minimal Green limits *how much* code a test justifies; it never justifies leaving a known wrong behavior untested.
- **When to refactor:** only after Green, only on the code just touched, and only if the full test suite for the affected area still passes afterward with no behavior change. Refactor-while-Green is not an excuse to skip the "minimal" rule above — the sequence is Red → Green → *then* Refactor, never interleaved.
- **The commit rule:** a Green phase is never committed on the strength of "it should pass now" — it must be committed only after a test-run output (auto-executed in Standard/CI mode, pasted by the user in Pair mode) actually confirms PASS. See `rules.md` → Implementation Modes for the mode-dependent execution rule this section assumes.

## 10. Code Review Checklist
When reviewing tests, verify:
- [ ] Each test has a clear Arrange / Act / Assert structure.
- [ ] Test names describe the scenario and expected outcome without reading the code.
- [ ] Happy path, at least one edge case, and at least one error scenario are covered per feature.
- [ ] Boundary values and decision-table combinations are covered for branching logic — branch coverage tracked separately from line coverage (§4).
- [ ] Mocks are at port/interface boundaries, not on concrete classes or the unit under test (legacy/stdlib time-randomness seam excepted, §3).
- [ ] Tests are independent — no shared mutable state, no execution-order dependency.
- [ ] Regression tests exist for any bug fix (fail before fix, pass after).
- [ ] No `sleep`/`delay` in tests; time is controlled via mock clock.
- [ ] Coverage is meaningful — assertions actually verify behavior, not just execute lines.
- [ ] Complementary techniques applied where decided: property-based, contract, or mutation testing for critical logic; snapshots used only with explicit expectations (§15).
- [ ] When a mutation gate is configured, its survivors on changed behavior-relevant lines are killed, deleted with the dead code, or recorded as equivalent (§15).

## 11. Severity Classification

Use when raising findings in code review or the Validation Gate. Always cite this file and section (e.g., `testing.md §5`).

| Severity | Triggers |
|----------|---------|
| 🔴 **BLOCK** | Bug fix applied with no regression test (§5); test has no real assertions — always passes regardless of code behavior (§4); test file missing for a new feature that modifies domain logic (§4) |
| 🟡 **WARN** | Test verifies implementation details instead of behavior (§2); multiple unrelated assertions in one test producing unreadable failures (§2); test relies on execution order — fails when run in isolation (§6); real `sleep`/`delay` in test body (§8); no edge case or error scenario covered for a feature (§4); branching logic covered only by line execution with no boundary values or decision-table combinations (§4); snapshot assertion with no explicit expectation that verifies change instead of correctness (§15); flaky timing-dependent test with no quarantine or deterministic async handling (§6); a mutant survives on changed logic that implements a DoD criterion or business rule (§15) |
| 🟢 **INFO** | Test name does not describe the scenario clearly (§7); test file not mirroring source structure (§7); in-memory alternative available but not used (test is slow but not blocking) (§8); other surviving mutants on changed code, or a mutation tool the project has but did not run on the change (§15) |

## 12. Applying This Standard with a Limited Scope

When reviewing or adding tests to a **specific set of files**, follow these constraints:

1. **Only create test files within the approved Core scope.** If existing tests for out-of-scope code are broken, apply the Impact Zone / backlog handling below rather than modifying them directly.
2. **Regression tests are always within scope** for any bug fix — they are a required deliverable, not an optional extra.
3. **If a test requires a factory or fixture that lives outside scope**, use the existing one (read-only) or create an inline minimal version within the test file. Do not modify shared test utilities unless they are in Core or justified as Impact Zone.
4. **Coverage tooling:** Do not modify coverage configuration files unless they are explicitly in scope.

**Handling violations outside the Core scope** (per [`rules.md`](../rules.md) → Scope-Locking — Three Zones): a file is either in the **Impact Zone** (a dependent or dependency of a file already in Core, discoverable via `devflow-ctl scope impact <file>`) or **Outside**.
- **Impact Zone + one of the six closed coherence reasons** (broken caller, broken import, contract violation, duplicated logic the task just introduced, a test that now fails, a type/schema that must change together): fix it, then record `devflow-ctl scope justify <file> "<reason>"`.
- **Impact Zone without a closed coherence reason, or Outside entirely:** do not edit it. Defer it instead: `devflow-ctl backlog add <file> "<reason>" --severity {incomplete|info}` — use `incomplete` if the in-scope change is functionally incoherent without that follow-up, `info` if it is a separate improvement.

## 13. Design-Time Decisions

The spec's **Test Architecture** and **State & Interaction Matrix** carry these decisions ([behavior-scenarios.md](../behavior-scenarios.md)); the plan turns them into tests.

- **Test level per behavior** — unit, integration or end-to-end, plus a concurrency test wherever a business-critical invariant is contended (§1).
- **Seams** — what is replaced at port boundaries and what runs against real or in-memory implementations (§3).
- **Scenarios** — happy path, edge cases and failures per task, plus the feature-level sequence scenarios derived from the matrix (§4).
- **Complementary techniques** — which critical behaviors need property-based, contract, or mutation testing beyond example-based tests, and which snapshots carry explicit expectations (§15).
- **Test data and isolation** — factories or fixtures, and how state is reset between tests (§6).
- **Regression coverage** — the reproduction test for each bug the change fixes (§5).

## 14. Implementation Self-Check

Before marking a task done:

- [ ] Each new test was seen failing for the right reason before the production code was written (§9).
- [ ] Assertions check observable outcomes, not internal calls — unless a call count is itself the requirement (§2).
- [ ] Mocks sit only at port boundaries, and the unit under test is never mocked (§3).
- [ ] Branching logic has boundary-value and decision-table coverage, and mutation score was considered for critical logic (§4).
- [ ] If the project has a mutation tool, it ran on the changed code and every survivor on a behavior-relevant line was killed, removed, or recorded as equivalent (§15).
- [ ] Tests pass in isolation and in any order, with no shared mutable state (§6).
- [ ] No real sleep or delay — time is controlled (§8).
- [ ] Every test name describes the behavior and scenario, readable without opening the code (§7).

## 15. Complementary Test Techniques

- **What:** Example-based tests alone miss property violations, weak assertions, contract drift, and false-confidence snapshots on critical logic.
- **DO:**
  - Use property-based testing (e.g., fast-check, Hypothesis, proptest) for invariant-heavy logic: declare properties that must hold over generated inputs (round-trips, idempotence, ordering), and let shrinking minimize the failing case.
  - Use mutation testing to judge assertion strength on critical logic: introduce small mutants and require the suite to kill them; track the mutation score (mutants killed over total mutants) alongside branch coverage from §4. Mutant detection correlates with real-fault detection independently of coverage (Just et al., *Are mutants a valid substitute for real faults in software testing?*, FSE 2014 — **strong**).
  - When the project has a mutation tool, run it on the **changed** code (its diff or incremental mode, or the changed files), not the whole project — the diff-based, review-time model reported in *State of Mutation Testing at Google* (Petrović & Ivanković, ICSE-SEIP 2018). Its result is evidence (`devflow-ctl evidence → mutation`).
  - For each surviving mutant on a behavior-relevant line, either add the test that kills it or delete the code if nothing needs it (`design-principles.md` §12). A survivor that cannot change observable behavior (an equivalent mutant) is recorded as such, not "killed" with a test that asserts implementation details (§2).
  - Use contract testing (e.g., Pact) for service boundaries: the consumer publishes its expectations as a contract the provider verifies, catching drift that unit tests on either side alone cannot see.
  - Treat snapshots as change detectors, not correctness proofs: keep snapshots small and curated, assert explicit expectations alongside them, and review every snapshot diff as a behavior change.
- **DON'T:**
  - Rely on large auto-generated snapshots with no explicit expectation — they verify that output changed, not that the changed output is correct.
  - Assume high line coverage means strong tests — an assertion-free suite can cover lines while killing no mutants.
  - Mutate the whole project inside a development cycle, or treat the mutation score as a pass/fail number the standard imposes — the threshold, if any, is the project's.

## 16. Test Data Builders & Parallel Isolation

- **What:** Readable test data setup and deterministic isolation decide whether a suite stays fast and trustworthy under parallel execution.
- **DO:**
  - Build complex test objects through builders or factories with sensible defaults, overriding only the fields the scenario cares about — so each test states its intent instead of repeating full construction.
  - Keep builders beside the test suite (or in the approved shared location) and compose them for nested structures rather than duplicating fixture literals.
  - Isolate parallel database tests by worker (separate schema, transaction rollback, or unique identifiers per test) so concurrent workers never mutate the same rows; see §6 for the quarantine and shared-database rules this section extends.
- **DON'T:**
  - Copy-paste full object literals with magic values across tests — a schema change then breaks dozens of unrelated tests.
  - Share one mutable dataset across parallel workers and hope ordering saves the suite.
