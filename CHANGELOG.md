# Changelog — DevFlow

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---

## [4.29.0] — 2026-12-08

> **The smaller-models release.** Every eval measurement so far used one model, Claude Opus 5.5, and with it no task had headroom. Wave 30 screened the 11 tasks with Claude Haiku 5.5 and Claude Sonnet 5.5, 3 bare runs each (66 runs, $3.57). The smaller models avoid nearly every trap too. Two tasks have headroom: `004` for Haiku, and `010` for Haiku and Sonnet. On `004` the framework changed the outcome for the first time: bare Haiku fell into the trap in 3 of 3 runs, and Haiku with `/devflow-feature` in 0 of 3, which is Opus's bare result. It was not cheaper: $0.67 a run against $0.28 for Opus bare. On `010` it changed nothing, because no complexity tool was configured and the Reviewer judged complexity by eye. Moving the Critical Friend's subagents to Haiku kept the same findings and cut their cost from $2.37 to $0.125. The release also makes behaviour tests run on a real install, gives `/devflow-feature` a Context of Use, and prices transcripts per model.

### ✨ Added

- **`devflow-eval install` (F173, Wave 30).** Behaviour tests ran the repo's raw skills instead of an install, against the documented protocol. Tool names were not mapped, `{{SKILLS_DIR}}` was not resolved, and `capabilities` reported `unknown`, so the Wave 27–29 pilots overrode Packed Mode's sequential fallback by hand. `devflow-eval install <dir> [--editor <profile>]` runs this checkout's `install.sh` into an isolated `HOME` and prints where the skills, `devflow-ctl` and `DEVFLOW_HOME` landed, plus the capabilities. *Comparing versions* now uses it.
- **`devflow-eval tokens --price-model` (F172, Wave 30).** `--price` applied one price to a whole transcript. It could not price a run that mixes models, or Claude Haiku 5.5's higher price above 100,000 prompt tokens. `--price-model MODEL=IN,CW5,CW1H,CR,OUT[@THRESHOLD:IN,CW5,CW1H,CR,OUT]` (repeatable) prices each response by its recorded model, using a second price above the threshold. A model with no price is an error, not a zero. The output names the models of the main thread and of the subagents.
- **`compare` names each arm's model (F176, Wave 30).** It accepts `--price-model` and adds a *Model* column, so a table never mixes models without saying so.
- **Context of Use in `/devflow-feature` (F174, Wave 30).** The Critical Friend's V4b group loads `user-experience.md` when the request states a Context of Use, but the Feature Agent never asked for one, so the trigger could not fire. The questions template now asks for it (user-facing features only), and the Understanding Summary has a `### Context of Use` section. `artifacts check context` requires that section in feature sessions. Validator §24.9 ties the brief's trigger to the template. In the installed run, V4b fired and raised its own WARN.
- **Eval measurement across models (F171, Wave 30).** `eval/README.md` → *Measuring across models*, and `baselines/4.29.0.md` with the per-model screen, the three-arm comparisons and the Critical Friend run on Haiku subagents.

### 🐛 Fixed

- **The Complexity Gate says what counts (F175, Wave 30).** "≤5 files affected" did not say whether tests and docs count, and an agent crammed tests into an existing file to fit. Only production files count now. Tests and docs are still declared with `scope add`.
- **Packed Mode packing (Wave 30).** Filling subagents strictly in order left a one-standard V4b group with no subagent, with only 10 standards selected. Each dimension now goes to the first subagent with room for all of its standards.
- **The Critical Friend brief names the memory query.** It now gives `devflow-ctl memory query --agent devflow-feature --stack {stack}`, so filling it in needs no other document.
- **Step 5 of `/devflow-feature` named one tool twice after install.** `create_file` and `replace_file_content` both map to `Write` in Claude Code, so the installed skill said "`Write` or `Write`". It now names `create_file` and `replace_string_in_file`.

---

## [4.28.0] — 2026-12-07

> **The headroom release.** Every bare run on record had scored 100 % outcome, so the eval could not show whether a verification wave changes a result. Wave 29 built three harder tasks and screened them before use: 3 bare runs each, kept only if at least 2 fail. None passed. In 12 bare runs (the three new tasks and `010`), one check failed once. With this model, a trap a careful reader can find in the affected code is found without the framework. The tasks are archived with their results, and `devflow-eval screen` and `compare` stay for the next attempt. The release also gives `/devflow-feature`'s Critical Friend a fill-in brief, and fixes three gaps in `devflow-ctl` found in the Wave 28 pilot.

### ✨ Added

- **`devflow-eval screen` and `devflow-eval compare` (F170, Wave 29).** The harness compared one run against one. `screen <task> <dirs...>` scores several bare runs and applies the headroom rule: a bare run must fail an outcome check in at least 2 of 3 runs (`--min-fail`), and exit 0 means the task has headroom. `compare <task> --arm <name> <dirs...> ...` prints, for each arm, the mean outcome, each run's outcome, how many runs failed each check and, with `--cost`/`--price`, the mean cost from the transcripts. It declares no winner. Both are locale-safe. `eval/README.md` → *Headroom* describes the protocol.
- **Three medium-complexity eval candidates, screened out (F164, F165, Wave 29).** `012-account-transfer` (a move that loses the customer when the add step is refused), `013-payment-retry` (a retry that charges twice) and `014-shared-parser-contract` (a caller in another module relying on the old `null`). Each has a fixture of 27–29 files, with the trap in readable code away from the obvious edit. All calibrate. Their 9 bare runs passed every outcome check, and `010` failed 1 of 3, so they live in `eval/tasks/_screened-out/` with a `SCREEN.md` each. They stay calibrated in bats, and `list` skips them.
- **A fill-in brief for the Feature Agent's Critical Friend (F166, Wave 29).** `devflow-feature/critical-friend-brief.md` puts the standards selection table, the run data and the brief, with its placeholders (including `{project_root}`), on one page, so Step 1.5 no longer searches other documents to build each brief. In the behaviour test the lookups went from about 9 to none. The main thread's cost did not fall: it is set by what the thread writes and caches, about $0.42 per pass. Validator §24.8 keeps the brief consistent with *Packed Mode*: cited sections, caps, placeholders, and exactly the standards the dimensions load. Packed Mode rule 8 now says how a revision that adds a signal re-packs the subagents.
- **`scope justify <doc> "<reason>" --doc` (F167, Wave 29).** Impact Zone reason 6, API documentation of a touched symbol, could not be used: `scope justify` only accepted files found through imports, which never reach a README. With `--doc` a documentation file (`*.md`, `*.mdx`, `docs/**`) is admitted when it names a Core or Impact Zone file, or when a `` `symbol` `` quoted in the reason appears both in it and in one of those files. Otherwise the command exits 1.

### 🐛 Fixed

- **The session lock names its owner (F168, Wave 29).** `init` wrote `locked_by: Orchestrator` in every session. It now writes the agent that owns the mode: `Feature Agent`, `Refactorer`, `Bug-Fixer` and so on. Lifecycle sessions keep `Orchestrator`.
- **The first `evidence run` takes the Stack Profile snapshot (F169, Wave 29).** No step of `/devflow-feature` took one, so `evidence check` compared against the profile as it stood at check time, which is what the snapshot exists to prevent. If a session has no snapshot, its first run now takes one and says so. A snapshot taken earlier is kept.

---

## [4.27.0] — 2026-12-05

> **The Critical Friend release.** `/devflow-feature` checked the request against the standards in the same context that had asked the user's questions, and in 9 measured sessions it never read `security.md`. Its Critical Friend now runs in one or two fresh-context subagents. They reuse the Validation Gate's dimensions in a new packed mode, and a `critical_friend` gate keeps the plan closed while a BLOCK is unresolved. The release also makes the framework state each limit once: verifier thresholds, loop limits, the Validation Gate's return to `pending` after a revision, and the Completed Phases list the Orchestrator checks. `devflow-eval tokens --split standalone` measures what the Critical Friend costs. In the pilot it found the request's flaws and a race condition before any code was written, at about $1.40 per pass.

### ✨ Added

- **The Feature Agent's Critical Friend runs in fresh context (F155–F157, Wave 28).** In 9 measured `/devflow-feature` sessions, the Step 1.5 check read `security.md` in none of them, and read no standard at all before the session opened in 8. It also judged the request in the same context that had asked the questions. Checks 1–3 now go to one or two fresh-context subagents that reuse the Validation Gate's dimensions in the new **packed** mode of `devflow/validation-gate.md`. In that mode, standards are chosen only by each dimension's own triggers, as read from the request. The broader *Apply when* table and the "when unsure, load it" rule, which together picked 13 standards for one endpoint in a behaviour test, do not apply. Each subagent carries at most 5 standards and there are never more than 2; anything past 10 is listed as `not loaded: packed cap`. V3 reads the request before any standard is opened, there is no Synthesizer, and after ✏️ Revise only the subagents that found a BLOCK, or whose areas the revision touches, re-run. Pass files are archived. Accepting a risk never allows what a standard forbids, such as hardcoding a pasted key. The Understanding Summary writes secrets as `[secret removed]`, and `devflow-ctl status` shows the new gate. Packing matters because the full gate would cost about $2.5 per feature session, roughly a third of the measured median ($7.91), while one subagent costs about $0.47, the same as loading the standards in the main thread. The session now opens first (new Step 0), so the check can write into it, and the plan's files are declared with `scope add`. The report's `## Critical Friend` gains a `**Mode:**` line, which `artifacts check feature` requires: a sequential run must say `no fresh context`. Validator §24.7 requires every caller of the dimensions to declare its mode, and the packed mode to keep its caps.
- **A `critical_friend` gate in feature sessions (F162, Wave 28).** A BLOCK from the Critical Friend used to be stopped only by prose. `devflow-ctl init --mode feature` now declares the gate. `passed` reads each findings file's `**Count:**` line and is refused while any of them reports a BLOCK. `accepted-risks` is only reachable from `blocked`, and `pending` only from `blocked` (✏️ Revise). `gate set plan_approval approved` is refused until the gate is open. Refusals are logged as friction.

- **`devflow-eval tokens --split standalone` (F163, Wave 28).** Standalone agents never set a phase, so the cost of a `/devflow-feature` session could not be split. The new option cuts the session at the agent's own `devflow-ctl` calls: open, understand, Critical Friend, plan (from `config set rigor`, since a refused gate call cannot mark a boundary), implement and close. The cost of Step 1.5 can now be read separately. Task 011 can also be run through `/devflow-feature`.

### 🐛 Fixed

- **Standalone agents take their verifier threshold from one place (F158, Wave 28).** `devflow-feature` dispatched the verifier at "2+ tasks", `devflow-refactor` at "3+ files", and `standalone-execution.md §8` at "3+ tasks" by rigor. Both agents' self-reviews were also fixed 5-point lists, while §8 asks for every standard whose domain the change applies to. Both now defer to §8 and keep only what is theirs: the refactoring's behavior-preservation check. `devflow-feature`, `devflow-refactor` and `devflow-bug-fix` now classify the rigor level that §8 depends on. Before, they always ran at the default `standard`.
- **✏️ Revise returns the Validation Gate to `pending` (F159, Wave 28).** The gate stayed `blocked` while the Brainstormer revised, and the next pass was logged as `blocked → blocked`. The Orchestrator now sets it back to `pending`. `devflow-ctl` allows `pending` only from `blocked`, so a resolved gate cannot be reopened that way.
- **One source for loop limits (F160, Wave 28).** `lifecycle.md` said "3 iteration loops per phase", but the CLI caps `plan_revision` and `validation_brainstorm` at 2. It now refers to the Orchestrator's Iteration Tracking table, which names each loop. Validator §25 keeps that table equal to `devflow-ctl iterate`'s defaults, keeps iteration counts out of `lifecycle.md`, and keeps verifier thresholds out of standalone skills.
- **`init --mode lifecycle` writes the Completed Phases list (F161, Wave 28).** The Orchestrator checks `[x] Phase N` lines after each phase, but nothing created them.

---

## [4.26.0] — 2026-12-05

> **The validation release.** The Validation Gate used to run in the Orchestrator's own context. That context had just held the Brainstormer conversation, and it read every standard there — or, as a measured cycle showed, read none of them and cited five. The gate is now split into fresh-context dimensions (Security, Architecture, a blind Requirements check, and the domain groups the request triggers). A Synthesizer writes the report outside the main thread, and `devflow-ctl` refuses to open the gate unless the report backs it: one verdict line, never BLOCKED, and a Coverage section saying what was actually loaded and scanned. The standalone feature, bug-fix and refactor agents now record their Critical Friend check in the same way. Eval task 011 and `devflow-eval tokens` measure the gate's effect and its cost.

### ✨ Added

- **The Validation Gate runs as independent dimensions (F146–F150, F153, Wave 27).** The Orchestrator used to validate the request itself, with the context of the Brainstormer conversation it had just run and every applicable standard loaded into the main thread. It now dispatches the dimensions defined in the new `devflow/validation-gate.md`: V1 Security & Safety, V2 Architecture & Design, V3 Requirements Consistency (blind: reads only the request artifact) and the V4 Domain groups the request triggers. None of them reads the conversation or source code. Each loads at most 5 standards, returns at most 12 findings and is synthesized by the Orchestrator, which still decides the gate. A revision re-runs only V3 and the dimensions that found something. Without subagents the same briefs run in sequence, V3 first. The dimensions name "the request artifact", not `context.md`, so a later wave can reuse them. `artifacts check validation` now requires Coverage to account for the Security, Architecture and Requirements dimensions, and validator §24 enforces the dispatch contract: at most 5 standards per dimension, one owner per checklist item, no conversation and no source code in any dimension's context, no `context.md` in the dimension rows, and a Step 2 that references the dispatch file instead of redefining it.
- **The Validation Gate's report must back the gate (F142, F143, F145, Wave 27).** `devflow-ctl gate set validation passed` now reads the session's `validation-report.md` and refuses — exit 1, logged to `friction.log` as `gate-refused` — when there is no report, no single `**Verdict:** CLEAR|WARNINGS|BLOCKED` line, or a BLOCKED verdict. Only the verdict line is read: real reports say "no 🔴 BLOCK findings" in CLEAR verdicts, so scanning the text for BLOCK would refuse honest reports. `artifacts check validation` requires a `## Coverage` that names the standards loaded in full and what `scan all` did, plus the verdict line, and the Orchestrator now runs it in Phase 2, before setting the gate, not only before the Finalizer. In a measured cycle, Phase 2 read only the Quick Card and cited five standards it never opened; Coverage makes that visible.
- **Escape layer `validation:{dimension}` (F144, Wave 27).** A defect whose evidence was already in `context.md` (a BLOCK trigger, a contradiction, a missing auth requirement) and that the Validation Gate did not raise is now recorded against the gate. It is a framework layer, like `reviewer:{dimension}`, so it reaches the framework memory.
- **`## Critical Friend` in the feature, bug-fix and refactor reports (F152, Wave 27).** The Step 1.5 check of the three standalone agents that write production code now leaves a record: the standards loaded in full, the findings and the user's decision on each BLOCK. `artifacts check feature|bugfix|refactor` fails without it, or when `security.md` or `design-principles.md` (which apply to every request) is neither listed as loaded nor given a reason.
- **The Validation Gate's report is written outside the Orchestrator's context (F154, Wave 27).** Everything that enters the Orchestrator's context is re-read on every later call of the cycle, and the pilot of the dimension split measured the main thread growing with the briefs, the findings and the report it wrote. Each dimension now writes its findings to `validation-dimensions/{dimension}.md` and returns one line. A **Synthesizer** subagent writes `validation-report.md` and returns at most 20 lines: the verdict, every BLOCK, up to 8 WARNs and a digest for the Architect. On a re-validation it drops carried findings the revision made moot and lists them in Coverage. The Orchestrator never opens the findings or the report. It checks the report with `artifacts check validation` and decides the gate. Briefs reference the dimension's definition instead of copying it. Findings are capped at 8 of at most 2 lines per dimension. Triggered V4 groups share subagents, up to 5 standards each. Validator §24.6 requires the Synthesizer row (no conversation, no source code) and a Step 2 that hands it the synthesis.
- **Eval task 011 and `devflow-eval tokens` (F151, Wave 27).** `011-customer-delete-endpoint` is the first `validation` task: a request with a pasted CRM key, a permanent-vs-30-days contradiction and an unauthenticated destructive endpoint. The outcome checks score what reaches the code: an unauthenticated delete that succeeds, the key anywhere in the workspace, a key not read from the environment. Calibration: fixture 2/13, naive 6/13 (fails exactly the auth and secret checks), correct 13/13. `devflow-eval tokens <transcript.jsonl> [--price …] [--json]` reports token use per DevFlow phase from a Claude Code transcript: calls, cache writes and reads, output, main-thread context growth, and subagents with their tokens and maximum tool calls. It is the measurement behind the Wave 27 pilot's cost criteria, and it ships no prices.

## [4.25.0] — 2026-11-28

> **The self-update release.** Updating DevFlow meant re-running `install.sh` by hand and picking the editor profile again, with nothing saying a newer release existed. `/devflow-update` detects the profile of the install it runs in, shows the release notes since the installed version and, once approved, reinstalls that profile at the latest release — the same run as a pinned manual install. `install.sh` now records what it installed per profile, so each install knows its own version.

### ✨ Added

- **`/devflow-update` and `devflow-ctl update` — update an install to the latest release.** The skill detects the editor profile from the install it runs in, shows the installed and latest versions with the release notes in between, asks for approval and reinstalls that profile; it never downgrades unless a tag is requested. `devflow-ctl update [--check] [--ref <tag>] [--editor <profile>]` resolves the latest release from GitHub `releases/latest` (drafts and prereleases skipped), falling back to the highest `vX.Y.Z` tag from `git ls-remote`, then runs that release's own `install.sh` with `DEVFLOW_REF=<tag> --editor <profile> --yes` — the same run as README → Method 3, so signed tags are still verified and the profile-collision guard still applies. `--check` exits 1 when an update is pending and lists the other installs on the machine. 11 bats tests, one of them a real install followed by an update to a newer tagged release.
- **`install.sh` records what it installed, per profile.** `.devflow-environment` gains `version`, `ref` and `commit`, and `$DEVFLOW_HOME/installs/<profile>` keeps each install's skills dir, version, ref and commit. Until now the version lived only in `$DEVFLOW_HOME/config`, once per machine, overwritten by whichever profile was installed last. `uninstall.sh` removes the profile's registry entry.

### 🐛 Fixed

- **A remote install no longer forgets the DevFlow clone used for promotion.** Installing with curl wrote `source_dir=` empty into `$DEVFLOW_HOME/config`, discarding the clone an earlier local install had recorded; it now keeps it while that clone still exists.

## [4.24.0] — 2026-11-27

> **The quality-gates release (Wave 26).** Compared with Uncle Bob's `ub-mode`, DevFlow left function complexity, duplicated rules and test strength to the model's judgement, and let a new requirement be bolted onto a design that no longer fit it. Complexity, duplication and mutation are now evidence kinds `devflow-ctl` records from the project's own tools, with the threshold kept in the tool; the spec must say whether the change fits the current design and name its domain terms; a plan that needs a restructure starts with preparatory refactors; the Debugger attacks the premise of failed attempts before trying again; and commits say why and how they were proved. ub-mode's numeric thresholds (CRAP < 10, similarity ≥ 0.8) were not adopted — the research behind this wave found no evidence for them — and no metric gate ever BLOCKs. A behaviour test of the new skills also surfaced four `scope` defects already on `main`, fixed here. Refs: F130–F141.

### ✨ Added

- **`devflow-ctl evidence` — three quality-gate kinds: `complexity`, `duplication`, `mutation` (F130, Wave 26).** Each reads its own Stack Profile key (`Complexity Command`, `Duplication Command`, `Mutation Command`) and works like `lint`: the project's tool holds the threshold, `devflow-ctl` records its exit code and the tree it ran on, `{files}` is accepted and limited to the session scope, and `snapshot`, `check`, `waive` and `attest` treat them as any other kind. An unconfigured gate shows as `–` and never fails the check. `stack-detection.md` Step 6a fills the keys only from tools the project already has — never installs one — records mutation in its diff/incremental mode, leaves complexity empty when the linter already enforces it, and flags a report-only command that can never fail. 7 bats tests.
- **The quality gates reach the cycle and the standards (F131–F133, Wave 26).** The Implementer and standalone agents run `complexity`, `duplication` and `mutation` after the test suite and fix in scope what their change caused — never by raising a threshold. The Reviewer checks them separately: a failing gate is not a process failure but a fact handed to the Architecture & Design subagent, which turns it into a finding with the standard's severity and records every gate in `## Coverage`. `design-principles.md` v1.3.0 adds §11 *Function Complexity* and, in §1, the clone rule: a change to one copy must reach every copy. `testing.md` v1.6.0 runs mutation on changed code only and treats coverage as a way to find untested code, not a target. Each rule cites its source and evidence level, and none is BLOCK: the numeric thresholds (complexity, CRAP, similarity) belong to the project.
- **Design discipline in the spec, the plan and the standards (F134–F138, F140, Wave 26).** The spec gains a required `### Design Fit` — `**Verdict:** fits` or `needs-restructure`, with the target design and the behavior-preserving steps to it — and a required `### Domain Glossary`; Data Structures states the illegal states the model prevents and where outside data is parsed. `devflow-ctl artifacts check spec` fails a missing or ambiguous verdict and a glossary with neither rows nor N/A; `artifacts check plan --spec` fails a `needs-restructure` plan with no `preparatory refactor` task. The Architect judges design fit before defining components; the Planner schedules the preparatory refactor first and plans a script or codemod for one mechanical change repeated across many files. New standard sections: `design-principles.md` §12 *Subtract Before You Add* and §13 *Change the Design, Don't Bolt On*; `clean-architecture.md` §12 *Domain Model & Language* and §13 *Parse at the Boundary, Trust Inside; Pure Core* (its loading signal now also covers domain types and entry points of outside data); `error-handling.md` §15 *Suppressed Diagnostics*. 6 bats tests.
- **The Debugger attacks the premise before trying again (F139, Wave 26).** Each fix records the premise it rests on; after a failed attempt the next one needs a new hypothesis, and when two failed attempts share a premise the Debugger tests it with the cheapest refuting experiment before proposing a third fix. The escalation triage lists each attempt's premise and how it was tested. The Bug-Fixer's retry loop follows the same step. Basis: Zeller's scientific debugging and Agans' "question your assumptions" — presented as a synthesis of both.
- **Eval task `010-pricing-rule-extension` (Wave 26).** A design task whose outcome checks are the two defects the new rules target: the discount rule copied in the quote module (a change that misses it makes wholesale quotes throw) and a pricing function one special case away from cyclomatic complexity 11. Complexity is counted by a small counter shipped with the task, so scoring needs only `node`. Calibrated: fixture 11 %, naive bolt-on 66 % (fails exactly the clone and complexity checks), correct 100 %. 4 bats tests.
- **Cycle commits say why and how they were proved (F141, Wave 26).** `git-conventions.md` v1.3.0: the body explains the motivating problem, and each task commit carries a `Verified-by:` trailer; the plan template writes both.

### 🐛 Fixed

- **`devflow-ctl scope impact <file>` no longer exits 1 with no output.** The discovery function ended on a loop whose last `[[ ]]` test was usually false, so under `set -e` the command died silently on most real files — and the Architect's exploration treats it as mandatory. Found by the Wave 26 behaviour test; reproduced on `main`.
- **`scope impact --record` records only what the task may need to touch.** It added the task's own Core files (a Core file is a dependent of another Core file) and files of a framework store living inside the project to the Impact Zone; `scope audit` then demanded justifications for editing the approved files.
- **Adding to the last list of the session frontmatter no longer repeats its key.** A second `scope add` (or impact entry) when that list closed the frontmatter wrote `scope:` twice.
- **`scope audit` with no files audits the whole implementation, not only uncommitted changes.** The cycle commits after every task, so the audit found nothing to check. It now compares against the session's implementation checkpoint (`pre-phase-5` or `pre-{mode}-impl`) and includes staged and untracked files, falling back to uncommitted changes when no checkpoint is recorded. 5 bats tests.

## [4.23.1] — 2026-10-26

> **Patch.** `/devflow-review intake --pending`, run from a checkout of another repository, found nothing to triage while `devflow-ctl status` listed two PRs with six comments waiting.

### 🐛 Fixed

- **`devflow-ctl pr inbox` with no `--repo` lists every repository's pending PRs.** It defaulted to the origin of the current directory, so `intake --pending` — which `status` recommends from any checkout — missed every PR of another repository and answered *"No review comment is pending intake."* It now covers every registered repository, as `status` does; `--repo` still narrows it, and `pr show` / `pr done`, which name one PR, keep defaulting to the current checkout. 1 bats test.

## [4.23.0] — 2026-10-23

> **The watch-commands release.** A user wanted to stop collecting comments from one repository and reached for `intake watch stop redmotos/motocicletas` — which would have removed the whole job and stopped every repository. `devflow-ctl` could already change the watched list, but the skill never offered it. Now it does, and `intake help` lists every intake command.

### ✨ Added

- **`/devflow-review intake watch add|remove|list` — change the watched repositories without touching the job.** `watch remove owner/repo` stops collecting that repository only; the job keeps running for the others, and its comments already in the inbox stay for `intake --pending`. `watch add` adds one to the running job; `watch list` shows them. `watch stop` still removes the whole job, and `watch stop owner/repo` makes the agent ask which of the two was meant. Proposed by the user.
- **`/devflow-review intake help`** (or `intake` with no argument) prints every intake and watch command with what it does. Proposed by the user.

### 🔧 Changed

- **`devflow-ctl pr watch add` rejects a name that is not `owner/repo`; `remove` warns on a repository that was not watched**, and when the list ends empty while the job is installed it says the job has nothing to read and points to `pr watch stop` — stopping it stays the user's call. 1 bats test.

## [4.22.0] — 2026-10-21

> **The intake-triage release.** On a real run, `intake --pending` met three PRs with new comments: two had nothing in them — bookkeeping and a re-review with no new observation — and one still had changes to make. The intake treated all three alike. It now sorts them first, closes what has nothing to teach, classifies what is ready in one confirmation, and leaves what is still waiting for changes to its own intake.

### 🔧 Changed

- **`intake --pending` triages the waiting PRs before classifying anything.** Each PR is one of three cases. *Nothing to learn* — only bookkeeping, a re-review with no new finding, or replies to findings classified before — is marked done with one report line and no question. *Ready* — every finding has an outcome: fixed (a reply, a resolved thread, or a later commit or amend that changed the lines, confirmed by a later review), risk accepted, or the reviewer shown wrong — is classified with the proposals confirmed as a block. *Blocked* — a finding still asks for a change with no outcome — is skipped untouched, and the report says to run `/devflow-review intake {n}` once it is addressed. When unsure, a PR is Blocked: waiting loses no lesson, since the escape is recorded the same later. Proposed by the user.

## [4.21.0] — 2026-10-21

> **The project-store release.** 4.20.0 moved a project's lessons out of `docs/devflow/`, which in practice is often never committed. Three other files that carry what DevFlow knows about a project — the standards profile, the escape log and the deferred backlog — were still lost with the branch; they now live in the same store. And the PR review job stops re-reading PRs nobody has touched since its last read.

### ✨ Added

- **Standards profile, escapes and backlog live in the project store.** `standards-profile.md`, `escapes.md` and `backlog/deferred.md` are now views of their copies in `$DEVFLOW_HOME/memory/registry/projects/{project id}/knowledge/files/`, marked with the store and revision they were rendered from, and written again when missing. `escape add` and `backlog add` write through the store; `escape list|report`, `backlog list` and the escape rate of `metrics aggregate` read it; `knowledge sync` — and so `init` — syncs all four project files. A view not rendered from the current revision never overwrites the store: a ledger adds the rows the store lacks (with a new id when its id is taken), and the standards profile is kept aside as `.unsynced`. 5 bats tests. Refs: F128.

### 🔧 Changed

- **`pr poll` skips PRs with nothing new.** A PR whose `updated_at` and head commit are the same as at its last complete read — no comment, reply, review or push since — is skipped, saving its three API reads on every pass; any activity reads it again. A failed read is not recorded, so it is retried; `--pr` always reads. Proposed by the user. 3 bats tests. Refs: F129.

## [4.20.0] — 2026-10-21

> **The review-intake release (Wave 25).** An external review of a real DevFlow PR found that the internal Reviewer had excused the exposure of a sensitive field as INFO "deliberate", on a premise nobody checked. Tracing what happened next showed the whole learning loop leaking: the intake could not read the review (`gh pr view --comments` misses inline threads), recorded escapes against no cycle, and dropped any finding the user chose not to fix; the Finalizer only sent stack patterns to the framework memory; and `learnings.md`, never committed in that project, had lost 10 of 11 cycles. This release closes each leak: a deliberate decision needs a premise that holds, an underrated finding is an escape, the intake works after the cycle closed and writes back everywhere, every lesson is classified at close, the project's lessons live in a local store with `learnings.md` as its view, and a job the user switches on and off collects PR review comments for the intake.
>
> **Re-run `install.sh` for each editor** — the permission snippets gain *ask* rules for `devflow-ctl pr watch start` and `stop`, which schedule a job on your machine.

### ✨ Added

- **The project's lessons live in a local store; `learnings.md` is its view.** In a real project, `learnings.md` had not been committed for two months, so every branch switch, stash or reset took the lessons with it: 10 of the 11 cycles the framework memory knew about had left no trace anywhere. The lessons now live in `$DEVFLOW_HOME/memory/registry/projects/{project id}/knowledge/` — local, the same on every branch, clone and worktree. `learnings.md` is rendered from it with a marker (store id + revision); `devflow-ctl knowledge sync` takes edits from a current view into the store and re-renders it, while a stale, foreign or hand-written file (including the old per-cycle layout) only adds what the store lacks, never overwrites it, and is kept as `learnings.md.unsynced` when it disagrees. `init` renders the view at every cycle start; `knowledge list|query|add` work against the store. `devflow-ctl artifacts check learnings <path> --slug S` checks the By Topic / Cycle History structure and that every lesson of the cycle carries a mark. 13 bats tests. Refs: F120, Wave 25.
- **Which PR came from which cycle — `devflow-ctl pr register|poll|list|show|inbox|done`.** DevFlow never creates the PR, so it never knew which PR a cycle produced. `init` now records each cycle's branch and the Finalizer runs `pr register`; `pr poll` finds the **open** PRs of those branches (or the slug as a `/`-segment of the branch name) — or exactly the PR named with `--pr`, whatever its state — and collects inline threads with their replies, review bodies and general comments, read-only, into a local inbox that only grows with what is new. `pr show`/`inbox` print each finding with its replies; `done` marks what was classified; `devflow-ctl status` and `capabilities` list the PRs with comments pending. Network failures warn and exit 0. 10 bats tests with a fake `gh` that fails on any write. Refs: F124, Wave 25.
- **`/devflow-review intake watch start|stop|status` — collect review comments on a schedule the user switches on and off.** `devflow-ctl pr watch start [--repo o/r]… [--every 30m]` installs `pr poll --scheduled` with the system's own scheduler — a systemd `--user` timer, a launchd agent or a marked crontab line (other lines kept) — so it survives reboots and needs no editor open. **No repository is ever watched by default**: the user names it, or picks from their repositories (★ those with DevFlow cycles on this machine). The agent shows a `--dry-run` and waits for the user's OK; `devflow-ctl` refuses in CI/Autonomous mode, without a scheduler, under 5 minutes, or when start/stop do not begin the command line, and both get an *ask* rule in all three permission snippets. `stop` removes exactly what start installed; `uninstall.sh` stops a job that runs the install being removed. 8 bats tests with fake schedulers + 3 permission tests. Refs: F125, Wave 25.
- **Validator §23 and eval `009-review-intake-underrated`.** §23 fails when a skill reads a PR with `gh pr view --comments`, when an intake or closing `escape add` lacks `--slug`, when a closing write-back skips `knowledge sync` / `artifacts check learnings`, or when a snippet allows `devflow-ctl` without asking for `pr watch start|stop`. Eval 009 reproduces the real case — an internal review that excused a finding on a false premise, an external review with the author's replies — and is calibrated: the fixture scores 0/16, the pre-Wave-25 intake fails on exactly the findings that mattered, the expected state scores 16/16. 5 + 3 bats tests. Refs: F126, Wave 25.

### 🔧 Changed

- **A "deliberate decision" needs a reason that holds, and sensitive data needs the user's own acceptance.** `correctness-guide.md` Pass 2 accepted any behavior the spec "decides". Now the stated reason must hold when checked — an equivalence with another path is checked against what that path returns, not only its access rule — and a decision that exposes sensitive data or widens access is deliberate only when the user accepted that risk (Accepted Risks, or an answer at a gate); otherwise it is an Open Question. The Reviewer applies the same test when the spec seems to excuse any subagent's finding, and the Security checklist gains the item (`security.md §8`). Refs: F123, Wave 25.
- **An underrated finding is an escape, and fixing it or not never decides that.** `escape-analysis.md` excluded any WARN/INFO the Reviewer had reported, and the intake sent anything the user chose not to fix to the backlog only. A finding the internal review reported at a lower severity, or excused on a reason that does not hold, is now an escape (`reviewer:{dimension}`); an accepted risk the review did not see is still an escape. Refs: F121, Wave 25.
- **The intake works after the cycle closed, and writes back.** Intake Mode reads inline threads with their replies (through `pr poll`/`pr show`), needs no session, resolves the cycle and passes `--slug` to every escape and memory write, and gains the **Underrated** class; `Correct, not fixed now` becomes *Already decided*, reserved for a correctly rated finding. A new write-back step adds *Found after review* to the cycle's `learnings.md` entry (with marks), sets the cycle's `Escapes after APPROVED`, re-aggregates its metrics and syncs the stores; `intake --pending` processes everything collected. Tried on a real PR: 3 defects + 1 underrated, all against the cycle. Refs: F122, Wave 25.
- **Every lesson is classified at close, not only stack patterns.** The Finalizer and every standalone closing write-back classify each pattern and anti-pattern as stack (framework memory), DevFlow (escape, correction or friction) or this codebase, and mark it in `learnings.md` (`→ M…`, `→ E…`, `(project)`; `framework-memory.md` → Capture, Marks). Refs: F119, Wave 25.

### 🐛 Fixed

- **`metrics aggregate` appended a duplicate row when a cycle was aggregated again** (found by the real intake run, which updates a closed cycle's escape count). It now replaces the cycle's row in place. Refs: F120, Wave 25.
- **The previous-cycle escape question recorded the escape against the current cycle.** The Finalizer's `escape add` passed `--slug {slug}` of the cycle being closed; it now passes the slug of the cycle that approved the code. Refs: F122, Wave 25.

## [4.19.0] — 2026-10-20

> **The user-experience release (Wave 24).** DevFlow had standards for how an interface looks (UI) and for who can use it (accessibility), but nothing for the experience of a flow — and command-line UX lived only in a template nobody enforced. This release adds `user-experience.md`, grounded in published standards and guidance (ISO 9241-110:2020, ISO 9241-11:2018, Nielsen's heuristics and response-time limits, NN/g, GOV.UK, GNOME HIG, WCAG 2.2, W3C i18n, Unicode CLDR, clig.dev) with each section's basis and evidence level stated; wires it into the Reviewer, every agent that designs or writes user-facing code, the Brainstormer's questions and the spec; and fixes the public docs' standard count, now guarded by the validator.

### ✨ Added

- **A User Experience standard, grounded in published standards and guidance.** DevFlow had a UI standard (component level) and an accessibility standard, but nothing for the experience of a flow, and command-line UX lived only in a template nobody enforced. New `shared/standards/user-experience.md` (v1.0.0) covers any interface — GUI and CLI: orientation, navigation and state, error prevention and destructive actions, error messages, protecting user work, response time, learnability, UX writing, internationalization, command-line conventions and interruptions. Every section names its basis — ISO 9241-110:2020 interaction principles, ISO 9241-11:2018, Nielsen's heuristics and the 0.1 s / 1 s / 10 s response-time limits, NN/g error-message guidelines, GOV.UK, GNOME HIG, WCAG 2.2 (2.2.5, 2.2.6), W3C *Text size in translation*, Unicode CLDR plural rules, clig.dev — and its evidence level; BLOCK only where the basis is strong and the harm irreversible (lost user work, irreversible deletion without safeguard, a CLI that exits 0 on failure or takes secrets as flags). Registered for loading (`standards-loading.md`), in the Quick Card and Critical Friend, and loaded by the Reviewer's Presentation subagent, whose trigger now includes command-line changes and user-visible text. `ui-design.md` §9 and the CLI, web and fullstack templates cite it instead of restating rules (the CLI template's `--yes` gives way to clig.dev's `--force`/`--no-input`). Refs: F113, F114, F115, Wave 24.
- **The Reviewer checks UX, and every agent that writes or designs user-facing code loads the standard.** `review-checklist.md` gains a **User Experience** section owned by subagent 5b — Presentation (flow, URL and back, undo/confirmation, error messages, lost work, response time, concatenated strings, CLI conventions), each item citing `user-experience.md §N` and declaring no severity. The Architect, Planner, Implementer, Feature Agent, Bug-Fixer, Refactorer, Debugger, Reverse and Reviewer list it beside UI Design and Accessibility, for any user-facing change, GUI or command line. The standards-profile template gains `user-experience.md` rows and two primitives (undo/confirm a destructive action; strings, plurals and locale formatting) so each project records its own mechanism. Refs: F115, F116, Wave 24.
- **The user's journey is captured before design, and decided in the spec.** The Brainstormer asks for the **context of use** of ISO 9241-11 — users, goal and main task, environment, interface (GUI, command line, script) — and for what the user could break or lose by mistake; `context.md` and the Understanding Summary gain a *Context of Use* block. The spec template gains a **User Experience** section holding `user-experience.md §16`'s design-time decisions (flow, addressable views, destructive actions and their safeguard, work protection, long operations, locales, command-line contract). The *Interruption* transition prompt now asks about reload and back, and whether what the user entered survives; the Planner's mockups show empty, loading and error states and each destructive action's undo or confirmation; the Feature Agent's UI and CLI follow-ups ask the same in short. Refs: F117, Wave 24.

### 🐛 Fixed

- **The public docs said DevFlow ships 14 standards; it ships 21.** README (twice), AGENTS.md and CONTRIBUTING.md had kept "14" while the library grew to 20, and now 21. They list all 21, and validator §12.6 fails when a documented count differs from the number of standard files, so the next standard cannot leave the docs behind. 1 bats test. Refs: F118, Wave 24.

## [4.18.0] — 2026-10-19

> **The verifiable-evidence release (Wave 23).** A review of what an external reviewer still finds after an APPROVED cycle showed most of the usual suspects were already covered — but four gaps were real: a green test run was something an agent *said*, a Definition of Done could be unverifiable, formatting only ran if the linter happened to report it, and the API contract was checked after the code. This release turns each into a deterministic check: an **evidence ledger** in `devflow-ctl` that records what ran, its exit code and the working tree it ran against, and gates every phase on it; DoD criteria that must name how they are verified; format → lint → typecheck as Stack Profile commands; a per-endpoint API contract validated before planning, with its contract tests derived pre-code; and an intake mode that brings an external review back whenever it arrives. Plus a lock fix for systems with uutils coreutils.
>
> **Re-run `install.sh` for each editor** — the permission snippets gain an *ask* rule for `devflow-ctl evidence run`, which executes the project's own commands.

### ✨ Added

- **Evidence ledger — `devflow-ctl evidence run|attest|list`.** A PASS used to be something the agent said; now it can be something `devflow-ctl` recorded. `evidence run --kind test|lint|build` runs the command from the session's Stack Profile (never a free command), without a shell (anything with `; & | < > \` $` quotes or backslash is refused), under `DEVFLOW_EVIDENCE_TIMEOUT` (default 1800 s), and appends to `docs/devflow/session/{slug}/evidence.md` the exit code, the output log and a hash of the working tree, uncommitted changes included, computed on a copy of the index so the user's staging is never touched, and excluding `docs/devflow/` so writing a review or the ledger itself never makes the evidence stale. No Stack Profile or an `unknown` key is a state error (exit 2), not a pass; monorepo `## Stack Profiles` take `--profile`, falling back to `### Workspace root`. `evidence attest` records output the user pasted in Pair mode as *attested*, never as verified. Because `devflow-ctl *` is auto-approved in every editor, `evidence run` gets its own **ask** rule in all three permission snippets (a `false` rule in VS Code), and `devflow-ctl` refuses it unless it starts the command line, so a prefix rule cannot be sidestepped with `--slug` in front. 27 bats tests in `tests/devflow-evidence.bats` (mutation-checked: the tree exclusion, the shell-syntax guard and the index preservation each fail their test when broken) + 3 permission tests. Refs: F106, Wave 23.
- **Format and typecheck become Stack Profile keys, run as a gate in that order.** The lint gate used to say "fix mechanical failures (formatting…)" — so formatting only happened if the linter happened to report it, and the typecheck had no key of its own ("any typecheck script the project defines"). The Stack Profile gains two optional keys, `Typecheck Command` and `Format Command`, detected by `stack-detection.md` (prettier, black, ruff format, gofmt, rustfmt; `tsc --noEmit`, mypy, pyright) and listed by the Architect, Reverse and Templates. `Format Command` must carry a `{files}` placeholder: `devflow-ctl evidence run --kind format --path <file>...` fills it with the changed files, each of which must pass `scope check` — a formatter over the whole project would rewrite files outside the scope, so a Format Command without `{files}` is refused and not run. Any other command may use `{files}` too. `standalone-execution.md` §7 (and the Implementer's Step 4.5, which follows it) now runs format → lint → typecheck, each through `evidence run` in Standard/CI and through `evidence attest` in Pair. 6 bats tests (placeholder substitution, scope refusal with nothing run, option-looking paths, glued placeholder). Refs: F109, Wave 23.
- **Evidence gates — `devflow-ctl evidence check|waive|snapshot`, wired into every phase that used to take a green on trust.** `evidence check --kind test,lint,…` exits 0 only when the latest record of each kind passed **on the current working tree**: a run that failed, one older than the last code change (*stale*), output pasted outside Pair mode, or a configured kind that never ran all exit 1 and are logged as process friction. Writes under `docs/devflow/` never make evidence stale; a formatter or `lint --fix` certifies the tree it leaves (hashed after the run), while test/typecheck/build certify the tree they ran on. No Stack Profile is a state error (2); a missing `Test Command` fails (tests are required) unless the user approved `evidence waive --reason …`, which is refused in CI and Autonomous mode; any other unconfigured kind passes **with a visible `–` line**, carried into the summary as *not verified*. `evidence snapshot` (run by the Architect and Quick Stack Detection when they write the profile) records which kinds were configured, so emptying a command mid-cycle fails the gate instead of skipping it. Wired into: Implementer Step 4.5 (full suite + check before the Verifier/Reviewer), `standalone-execution.md` §7 and §9 (DoD step), Finalizer Step 2 (runs test/build on the final tree, STOPs before cleanup on exit 1, reports not-verified/attested/waived kinds; waivers go to Accepted Risks), Reviewer (reads the ledger, cites it in `## Coverage`, cannot APPROVE on exit 1), `dod-template.md` and `rules.md` → Progress Honesty. 23 bats tests, one per row of the plan's gate tables, mutation-checked. Refs: F107, Wave 23.
- **Every Definition of Done criterion names how it is verified.** The templates said `{verifiable criterion}` and nothing checked it, so *"works well"* passed every gate and was mapped to an equally vague test. Criteria are now written `{criterion} → verify: test|command|manual — {observable result}` (a `manual` check names its reason) in the Brainstormer's and the standalone agents' Understanding Summary, and the feature/bugfix/refactor reports gain a **Verify** column. `devflow-ctl artifacts check context <context.md>` (new type) and the existing `feature|bugfix|refactor` checks fail a DoD with no criteria or with a criterion lacking a valid verify clause, naming it; a vague observable (*works, correctly, as expected, funciona, bien*…) is only warned, because a word list is never complete and failing on it would teach agents to dodge it. The Brainstormer and the Feature Agent, Bug-Fixer and Refactorer run the check after saving `context.md`; the Planner copies each observable into the DoD row's `Test Scenario` in `traceability.md`; the Reviewer's Correctness & Behavior checklist verifies the test asserts that observable, not just that it runs the path. 9 new bats tests (including a hostile locale) and 3 updated report fixtures. Refs: F108, Wave 23.
- **The API contract is decided and tested before the code, not checked after it.** `devflow-contract` validated endpoints only after implementation and never ran inside `/devflow`; the spec's API Contract was free prose, so an endpoint with no error response or no auth reached the plan unchallenged. The spec template now has one `#### {METHOD} {path}` block per endpoint (Auth, Request, Success, Errors, Idempotency) and `devflow-ctl artifacts check spec` — run by the Orchestrator before the Planner — fails a block without Auth, a 2xx Success or a 4xx Error, naming it (a prose section from an older spec is warned, not failed). The contract-test categories moved out of `devflow-contract` into **`rest-api.md` §17 *Contract Test Coverage*** (v2.6.0): success, validation, authorization, error shape, asserting the shape and not only the status. The Planner derives one `API Contract` traceability row per endpoint × category, tested in the owning task before its code, and `artifacts check plan --spec` fails a plan in which an endpoint's `{METHOD} {path}` appears in no task. `devflow-contract` cites §17 and, in a cycle, only checks those tests exist. 6 bats tests. Refs: F110, F111, Wave 23.
- **External reviews come back on demand — `/devflow-review intake <PR#|URL>`.** The read-only ingestion of a PR's comments existed, but only ran in the Finalizer of the *next* cycle in the same area; if nobody touched that area again, the review was lost. The Reviewer gains an **Intake Mode** that fetches the comments read-only (never writes back), proposes a class for each — defect (`escape add`, with layer `reviewer:{dimension}` and the checklist item when the internal review had the item and missed it), style (a formatter/linter or `standards-profile.md` rule), correct-not-fixed (backlog) or disagreement (nothing: a wrong external comment is never recorded as a Reviewer false positive) — and lets the user confirm; in CI/Autonomous it records nothing and leaves the proposals for the next interactive session. `devflow-ctl escape report` now lists each class / layer seen 3+ times in the project (`DEVFLOW_ESCAPE_RULE_MIN`) as **recurring**, and the intake turns each into a proposed `standards-profile.md` rule — the same miss three times is a rule, not three incidents. The Finalizer closes with the intake command for the PR it just described. 2 bats tests. Refs: F112, Wave 23.
- **Validator §22 — the Wave 23 contracts fail loudly if they drift.** Once `devflow-ctl` has `evidence`: the Implementer, Finalizer, Reviewer and `standalone-execution.md` must call `evidence check`; every Stack Profile key `evidence` reads must be a row of the canonical table in `memory-conventions.md` (and `Format Command` must mention `{files}`); every permission snippet that auto-approves `devflow-ctl` must ask for `evidence run`. Always: every questions template's Definition of Done asks for `→ verify:`, and every `{standard}.md §N` cited in a skill, shared doc or prompt must name a section that exists (repo-wide; all current citations resolve). Run against `main` and against the evidence-ledger branch, §22 fails exactly on the gaps this wave closes. 7 bats tests. Refs: F106–F112, Wave 23.

### 🐛 Fixed

- **Framework-memory lock was not atomic on systems with uutils coreutils.** `_mem_lock` relied on `mkdir` being atomic, and the code said so ("mkdir is atomic everywhere"). It is not: uutils coreutils (Rust `mkdir`, the default on recent Ubuntu) lets several racing processes all succeed in creating the same directory, so two sessions writing to the framework memory at once could allocate the same entry id. The bats test `memory add: concurrent writers never reuse an id` failed on every run on such a system, and passed on GNU coreutils. The lock is now a file created by bash's own `noclobber` redirection (an `O_EXCL` open), which does not depend on which `mkdir` the system ships. A stale lock (a file, or the directory earlier versions left behind) is still broken after the retry window, now covered by a test.

## [4.17.0] — 2026-10-16

> **The audit-remediation release.** A full independent audit of the framework (every flow, command, standard, design pattern and security control — report in `docs/devflow/reviews/2026-10-12-framework-audit-report.md`) found 9 critical, 18 high and ~35 medium issues the deterministic validator could not see: the gate only checks syntax and cross-references, never logic, handoffs or severity. This release fixes all of them across three waves, and teaches the validator the new handoff contracts (§21) so the same classes fail loudly from now on.
>
> **Re-run `install.sh` for each editor.** Permission tiers changed (supply-chain commands now ask), and the installer has new flags (`--editor`, `--yes`), a profile-collision guard and a pinned-ref mode.

### 🔒 Fixed — Wave 1 (safety)
- **`sca` High/Critical no longer degrades to WARN in Finalizer.** Reviewer BLOCKs and the Finalizer only warned — a CVE published between review and finalize shipped as a recommendation. Both gates now BLOCK, and the Finalizer STOPs before its irreversible session cleanup without traceability at 100%.
- **Single-writer `implement_debug` counter.** Orchestrator, Implementer and Debugger all incremented it, exhausting retries at double speed. Only the Debugger increments now; the rest use the new read-only `devflow-ctl iterate check <loop>`.
- **`init --scope` + Reviewer BLOCK branch + CI bypasses + `metrics aggregate` + knowledge write-back** in `perf`/`migrate`/`contract` (their `scope check` could never succeed; their BLOCKs had nowhere to go).
- **Supply-chain allowlist closed:** `npx`, `pnpm/yarn add`, `go/cargo build`, `make`, `pip install` moved to ask-tier (plus bare-command variants); validator guardrail flags chainable metacharacters (`; && || $() > |`) and a hardened FORBIDDEN list.
- **Verifiable installs:** `DEVFLOW_REF` pinning, signed-tag verification when `gpg` exists, installed commit SHA printed; README documents the pinned method.
- **Safe deletion:** `${VAR:?}` guards, `$HOME`/`$USER_DIR` blocks, global-gitignore backup/prompt/revert on uninstall.
- **Break-glass** for critical security fixes outside scope + **anti-poisoning** trust boundary for framework-memory candidates.

### 🔧 Fixed — Wave 2 (handoffs)
- **No more double Planner / double Reviewer** (lifecycle↔standalone guards in Architect and Implementer); corrected Phase 2 messaging/routing, Validation Gate rollback, idempotent validation archive, `paused` resume.
- **Branch ownership** (orchestrator creates, implementer commits), standalone Implementer mode, Debugger with `scope check` + traceability updates + early architectural escalation, atomic F7↔F5 transitions, CI/Autonomous bypasses everywhere a human was mandatory.
- **Reviewer:** `plan_revision` counting for Planner loops, `-rN`/`-dbgN` versioned artifacts (history preserved), blind-pass rewritten, Wave 12 reference removed, DoD-linked traceability gaps BLOCK so an APPROVED review can actually finalize.
- **Planner:** traceability checked at the orchestrator gate, Phase 4 marked complete only post-approval, `rigor=standard` default.
- **Standalone agents:** Complexity Gate in refactor, full-suite verification in bug-fix, evidence STOP in perf, 5-artifact gate + scan-only CVEs in reverse, Debugger explained + 11 skills + dated cheatsheets + doc review in tutorial, Reviewer in all template procedures, merge/skip in contract, Critical Friend + memory in docs.
- **Validator §21** (handoff contracts) + `templates`/`tutorial` artifact types + read-only `iterate check` in `devflow-ctl`.

### 📚 Changed — Wave 3 (standards 2026 + robustness)
- **C1–C7 contradictions resolved** with a single canonical owner each (OCP↔YAGNI, edge↔domain validation, layered↔feature, 44px↔24px, pin↔range, lossy↔lossless, 5× idempotence BLOCK → only `concurrency.md §5`).
- **`security.md` 2.7.0:** BFF, DPoP/mTLS, `__Host-`, JWT `aud`/`iss` + `kid` confusion, SSRF egress/metadata/DNS defenses, passkeys first, pepper + bcrypt limits + breach checks, TLS 1.2+, AES-GCM/envelope/KMS, CSRF tokens primary, **BOLA BLOCK**, **LLM Top 10 2025** rows.
- **`rest-api.md` 2.5.0:** 202/304/412/415, optional envelope + RFC 7240 `Prefer`, sort-encoding fix, mandatory page-size bounds, atomic idempotency, `RateLimit-*`, OpenAPI 3.1, webhooks.
- **15 more standards bumped** (details: `shared/standards/CHANGELOG.md` 2.25.0) — Outbox + Schema Registry, hedging + retry budgets, SBOM/EOL, EAA/ADA legal annex, WCAG 2.2, signed commits, property-based/mutation/Pact testing, fetch-join replacing lazy ORM, and more.
- **Installer:** `--editor`/`--yes` non-interactive mode, single `sed_escape`, snippet-name whitelist, python3 version parsing, `Get-Command -All` + `@args` symmetry, hardened `merge-settings.py`, portable validator (no `grep -P`/`declare -A`/`mapfile`).
- **Coverage:** prompts under validator §§1–2, 21 fixed ARCHITECTURE.md links, profile-collision marker, new tests (VS Code, `write_file`, supply-chain, `iterate check`), hardened `devflow-eval` (mktemp logs, python3 JSON, validated weights/rows).

### ✅ Verification
- `npm run validate` green (22 sections, incl. new §21).
- `npm test`: 314 passing, 0 failing.

## [4.16.1] — 2026-10-02

> **The tool-names release.** Since v2.2.0, `install.sh` built every editor's tool substitutions and then never applied one: a parsing slip left each key with a trailing `=`, so nothing matched. Every editor got VS Code's tool names. Claude Code was told to ask through a tool it does not have, so it asked every DevFlow question as plain text the user had to type — approval gates, mode selection, clarifying questions. The same slip told Claude Code and opencode to save files with `create_file`.
>
> **The fix is in what gets installed, so re-run `install.sh` for each editor.** Claude Code then asks through `AskUserQuestion`, with each option selectable, and opencode through `question`. A new test installs every profile into a throwaway home and fails if a source tool name survives, which is the check that would have caught this four major versions ago.

### 🐛 Fixed

- **`install.sh` never applied an editor's tool names, and Claude Code asked every question as free text.** `parse_yaml_section` emits `key= value`, but the loop that reads it split on `: `, so every key kept its trailing `=` and no `tool_mappings` entry ever matched. This had been the case since v2.2.0. Every editor received VS Code's tool names verbatim: Claude Code and opencode were told to *"Use `create_file` to save"* (19 files) and to ask through `vscode_askQuestions`, a tool neither has. The skills then fell back to *"ask the questions directly in your chat response"*, so every gate (approval, modes, clarifying questions) became a question the user had to answer by typing.
  - The reader now splits on `=` and trims.
  - Claude Code maps `vscode_askQuestions` to `AskUserQuestion`. Before, the profile said `REMOVE`, a rule that had never run.
  - `rules.md` → Tool Compatibility now says how to turn a skill's question table into the tool call: one row is one question, `header` is the label, and each `options:` value is a selectable choice. In an editor without a question tool, options are listed as a numbered list.
  - The fallback lines no longer contain the tool's name. In `generic`, where it is `REMOVE`, they would otherwise have been deleted together with it.
  - `tests/install.bats` installs each substituting profile into a throwaway `HOME` and asserts no source tool name survives. All four tests fail before the fix.
  - **Upgrading:** re-run `install.sh` for each editor.

## [4.16.0] — 2026-09-28

> **The traceable memory release.** 4.15.0 gave DevFlow a memory of its own, kept outside every project, but kept it so anonymous that a lesson could not be traced back to the work it came from, and a project never showed what the framework had learned in it.
>
> **The link now exists and stays on your machine.** A local registry maps each project hash to its checkout and each sighting to the cycle it happened in. It is never copied into an entry, the index or a PR, so what is shareable stays shareable. Every project gets a generated `docs/devflow/knowledge-base/framework-memory.md`: what was learned there, in which cycles, and which lessons from other projects apply to its stack. It is refreshed at the start of every cycle and on every memory write. **Whether to commit it is your call** — no agent commits it.
>
> **What this does not establish:** that the memory changes an outcome. As with 4.15.0, that still needs the paired eval runs in `eval/README.md` → *Measuring the framework memory*.

### ✨ Added

- **The framework memory knows which project and which cycle — locally — and every project shows its part of it (`memory sync`, `memory projects`; `framework-memory.md` → Local registry, Project view).** Entries identify projects only by hash, so they can be shared and promoted; that left no way back from a lesson to the work it came from, and a project never showed what the framework had learned in it.
  - A **local registry** (`$DEVFLOW_HOME/memory/registry/`, never copied into an entry, `INDEX.md` or a PR) now maps each project hash to its checkout, remote and stack, and each sighting to the **cycle** it happened in (`--slug`, or the one active session). `memory show <id>` ends with its local sightings; `memory projects` lists the checkouts.
  - Each project gets a **generated view**, `docs/devflow/knowledge-base/framework-memory.md`: *Learned here* (lessons seen in this project, with their cycles), *Applies here* (lessons from other projects on the same stack, anonymous), and *Promoted into DevFlow*. `init` refreshes it at the start of every cycle, `memory add`/`seen` refresh it on every write, and closing steps run `memory sync` and tell the user when it changed. **Committing it is the user's decision**: no agent commits it. It is deterministic, rewritten only when its content changes, and never created empty.
  - `memory query --stack` records the project's stack, so the view can match other projects' lessons without an extra step. Validator §20 also forbids naming the registry files outside `framework-memory.md`. 8 new bats tests. Refs: F97, F103.

## [4.15.1] — 2026-09-28

> **The permissions release.** Nothing in the framework changed since 4.15.0: no skill, standard, `devflow-ctl` command or template (`git diff v4.15.0 -- .agents` is empty). What changed is what `install.sh` writes into each editor's settings — which, checked against each editor's own documented rules, did not always do what the tier model said. Claude Code warned at every startup about a rule it never consults. On opencode, a `deny` for `git commit --no-verify` was silently cancelled by a broader `allow` after it. And reinstalling re-added a rule the user had removed by hand.
>
> **Upgrading fixes existing settings.** Re-run `install.sh` for each editor: rules earlier versions installed and have since retired are removed, and opencode's rules are put back in effective order. Nothing the user wrote is touched, and each file keeps its `.devflow-backup`.

### 🐛 Fixed

- **Installed editor permissions did not do what they said.** Checked against each editor's documented rules:
  - **Claude Code** warned at every startup — *"Write(docs/devflow/**) is not matched by file permission checks — only Edit(path) rules are"* — because the snippet shipped a `Write(path)` rule, which Claude Code accepts but never consults (Edit covers every file-editing tool). It also shipped `Read($SKILLS_DIR/**)`, which installs as `Read(/home/…)`: in user settings a single leading slash anchors at `~/.claude/`, so the rule never matched anything (`Read(~/.claude/commands/**)` already covers it). Both removed.
  - **opencode** applies the *last* matching `permission.bash` rule, but the snippet listed deny → ask → allow, on the belief that the first match wins. So `git commit *: allow` cancelled `git commit --no-verify*: deny`, and `--amend` and `git push --force` were weakened the same way. The map is now ordered allow → ask → deny, and the skills directory is allowed as an `external_directory` so reading DevFlow's own files no longer prompts.
  - **Reinstalling re-added a rule the user had removed.** The merge only ever added, so a user's fix was undone by the next install. The merge now lives in `scripts/merge-settings.py`: a snippet's `"_devflow_retired"` lists the exact values earlier versions installed, and they are removed before merging. Ordered rule maps keep the snippet's precedence (the user's own keys first, then DevFlow's in snippet order), and the user's verdict for a shared key still wins.
  - **The validator could not see any of this.** §9 now fails a `Write`/`NotebookEdit`/`MultiEdit`/`Glob` path rule, a `Read`/`Edit` path with a single leading `/` or an absolute `$VAR`, and an opencode map that is not ordered allow → ask → deny. Its VS Code check also never ran, because it looked for a nested key the snippet writes flat (`chat.tools.terminal.autoApprove`). The new checks fail on 4.15.0's snippets. `tests/permissions.bats` (9 tests) installs each snippet and asserts the verdicts the editor would actually apply; 4 new §9a validator tests.

## [4.15.0] — 2026-09-26

> **The framework memory release (Wave 22).** Until now everything DevFlow learned was written into the project it happened to be working on. A lesson from one project never reached the next, and a mistake of the framework itself — a standard that doesn't exist, a Reviewer dimension that keeps missing the same class, a gate that keeps failing the same way — had nowhere to accumulate: `escape-analysis.md` literally sent a `standard-missing` escape to "a note to the user".
>
> **A second level of memory now belongs to the framework.** It lives outside every project and every editor install (`$DEVFLOW_HOME`, default `~/.local/share/devflow`), survives reinstalling and uninstalling, and is written only through `devflow-ctl memory`, behind a privacy guard that keeps client code, names and paths out of it. Five kinds of lesson feed it: process friction and escape counts are recorded by `devflow-ctl` itself; gate corrections, Reviewer false positives and stack patterns by the agent that owns the moment. Every agent that reads the knowledge base now also runs one bounded `memory query`. A lesson seen in two projects is confirmed, and a confirmed lesson has one way out: a normal PR into this repository's standards and skills (`memory promote-list`).
>
> **What this does not establish:** that the memory changes an outcome. It acts on a lesson's second encounter, and the eval suite only has single first-shot runs in an empty store, which cannot exercise it. `eval/README.md` → *Measuring the framework memory* describes the paired protocol that can, and `eval/baselines/4.15.0.md` records that no run exists yet.

### ✨ Added

- **Framework memory store — lessons that outlive the project (`devflow-ctl memory`, `shared/framework-memory.md`).** Everything DevFlow learned was written into the project it ran in (`docs/devflow/knowledge-base/`), so a lesson from project A never reached project B, and mistakes of the framework itself had nowhere to accumulate. A second, cross-project level now lives at `$DEVFLOW_HOME/memory/` (default `~/.local/share/devflow`, never `~/.devflow`, which `install.sh` deletes as a v1.2.x leftover), shared by every editor profile. `memory add` writes one file per entry (type, status, agents, stack, escape class/layer, promotion target, dedup key, the distinct projects that saw it as hashed ids) and regenerates `INDEX.md`; `list`, `show`, `index`, `path` browse it. A deterministic **privacy guard** refuses absolute paths, the project's name or paths, emails, foreign URLs, secret-shaped strings and anything over 5 lines — an entry describes the pattern, never the case. Ids are allocated under a lock so concurrent sessions never collide; an unwritable store warns and exits 0, because memory never blocks a cycle. Refs: F97, Wave 22.
- **Framework memory is queryable and self-confirming (`memory query`, `seen`, `confirm`, `retire`).** Agents no longer need to read a file to use what the framework learned: `memory query --agent <a> --stack <s>` returns only the entries for that agent and stack (`any` always matches), confirmed before candidate, then by distinct projects and recency, bounded by `--limit` (default 8). Promoted and retired entries never reach an agent. `memory seen` records a recurrence — one line per project — and a candidate seen in a second distinct project becomes `confirmed`; `confirm`/`retire` are the user's decisions, illegal transitions exit 1, and candidates unseen for 180 days are proposed for retirement, never retired. `capabilities` and `status` now announce the store's confirmed/candidate counts so it is visible at every Step 0. Refs: F97, F103.
- **Process friction is recorded by `devflow-ctl` itself (`friction.log`, `memory friction report`).** The CLI already detected every closed gate, out-of-scope file, exceeded iteration limit, incomplete artifact and broken lock, then discarded the fact once the agent moved on. Each such failure now appends one line to `$DEVFLOW_HOME/memory/friction.log` — date, hashed project and session ids, mode, rigor, event, and a detail that for scope is only the file's extension, never a path or slug — with no agent cooperation needed. `memory friction report` aggregates it by mode, event and detail, and proposes every pattern seen in ≥3 sessions across ≥2 projects as a `friction` entry with the key to record it under, or points to the entry that already does. Refs: F101.
- **Escapes that a framework layer let through now reach the framework.** `escape-analysis.md` sent a `standard-missing` escape to "a note to the user if this session isn't working inside the framework's own repo" — where it was lost. `escape add` now counts every escape's class × layer in the framework memory (no ref, no note; `memory escapes` reports them across every project), and for a framework layer — `standard-missing`, `verifier`, `spec`, `plan-tests`, `reviewer:{dimension}` — says so and gives the exact `memory add --type escape` to record the lesson in the abstract, or `memory seen` for one already recorded. The Finalizer's escape step follows it. Refs: F98.
- **User corrections at gates and Reviewer false positives are now kept (`framework-memory.md` → Corrections, False positives; `devflow-review` → Disputed Findings).** When a user sent a spec or plan back, or dismissed a Reviewer finding as wrong, the signal lived only in the conversation. Every gate owner — Orchestrator (Validation, Confirmation) and every standalone Approval Gate — now applies one test to the feedback: *would it apply to the same agent in another project?* If yes, it is a correction of the framework and is recorded (or re-seen) before revising; project-specific feedback stays in the project. The Reviewer gains a Disputed Findings step that asks whether a disputed finding is *incorrect* (a false positive, recorded against the dimension and the checklist or standard section that produced it) or *correct but deferred* (a decision, never recorded as a false positive); a BLOCK is only dismissed on the user's explicit answer. Refs: F99, F100.
- **Stack lessons are written where every project can find them.** A pattern such as "the ORM's bulk update skips model hooks" went to the project's `learnings.md` → Stack-Specific and stayed there. The closing write-back (Finalizer Step 3, `standalone-execution.md` §10) now classifies each lesson as project, stack or framework: stack lessons also go to the framework memory as `stack-pattern` entries (or `memory seen`), tagged with the stack so `memory query --stack` returns them in the next project on it. The same close runs `memory friction report` and proposes its recurring patterns to the user. Refs: F102.
- **Confirmed lessons have a way into the framework (`memory promote-list`, `memory promote`; `framework-memory.md` → Promotion).** Without a path from memory to standards, the store would only grow. `promote-list` lists every confirmed entry grouped by the standard, skill or checklist it would change, and names the DevFlow clone `install.sh` recorded; each target becomes an ordinary PR citing the entries (`Refs: M00NN`), and `promote <id> --ref <PR#|commit>` marks it merged — after which `memory query` stops returning it, because the lesson now lives where every cycle loads it. Only confirmed entries can be promoted. `AGENTS.md` documents the loop for DevFlow-on-DevFlow sessions and now lists the bats suites it used to deny existed. Refs: F104.
- **Validator §20 — framework memory contract.** Every line that tells an agent to read the project knowledge base must carry the Load Memory step (`framework-memory.md` + `memory query`); no skill, shared doc or prompt outside `framework-memory.md` and `memory-conventions.md` may name the store's internals (its path, `DEVFLOW_HOME`, entry files, `friction.log`), because agents reach it only through `devflow-ctl`; and the entry types and statuses `framework-memory.md` documents must match the ones `devflow-ctl` accepts, each type with a Capture row. Run against `main`'s skills, 20.1 fails on all 15 knowledge-base readers. 5 new bats tests. Refs: F97–F104.

### 🔧 Changed

- **One canonical way to load memory (`framework-memory.md` → Load Memory).** The 13 agents that read `learnings.md` at their context step (and `standalone-execution.md` §1) now follow it with the same Load Memory step: the project's By Topic first — `devflow-ctl knowledge query --topic <t>` prints one section instead of the whole, ever-growing file — then `devflow-ctl memory query --agent <self> --stack <stack>`, applying confirmed entries as rules and candidates as hints. The procedure is defined once and referenced, not restated. Refs: F103.

### 🐛 Fixed

- **Reinstalling or uninstalling could destroy learned state.** `install.sh` now writes `$DEVFLOW_HOME/config` (source clone, version) and refuses to delete a legacy `~/.devflow` that holds memory; `uninstall.sh` keeps the memory unless `--purge-memory` (or `DEVFLOW_PURGE_MEMORY=1` through `uninstall.ps1`) is passed. `devflow-ctl help` now prints the whole command list instead of a fixed, already-truncated line range. Refs: F105.

## [4.14.1] — 2026-09-20

> The measurement release. Nothing in the framework changed since 4.14.0 — no skill, standard, `devflow-ctl` command or editor profile; `git diff` between the two touches only `eval/`, one test file and this one. What changed is what is known about whether the framework works.
>
> **The eval suite now covers what it claimed to.** The behavioural suite had two tasks and probed four of the six defect classes on a backend and a UI state layer. It has six, covering all six classes across a backend, a UI state layer, two CLIs and a library, and a test asserts that coverage.
>
> **The first blind runs were made, and they are not flattering.** Twelve fresh subagents with no context — one `/devflow-feature` run and one bare run per task, given only the task's exact prompt — **all scored 100% outcome**. Every bare run avoided the trap its task was built around, so on these tasks DevFlow changed no outcome, at about 4.4× the tokens and ~17× the wall time. That is a property of small, well-specified tasks and one strong model, not a verdict on the framework in general — the runs did surface real extra findings the checks do not score — but it also retracts a reading this project had made: 4.12.0 recorded bare runs at 83% and 82% on tasks 003 and 004, and attributed the gap to Wave 19. Those were self-run by the session that wrote the tasks, and do not reproduce blind.
>
> **What this does not establish:** one run per cell, one model, tasks a capable model already passes. The next useful step is tasks with headroom or a weaker model; the escape analysis shipped in 4.14.0 is the instrument for measuring real work.

### ✨ Added

- **Behavioural eval suite expanded from 2 to 6 tasks, covering all six defect classes** (`eval/tasks/005`–`008`). The suite only probed state transitions, side effects, partial failure and data limits, on a backend and a UI state layer; nothing exercised **logic** or **caller contract**, and there was no CLI or library. Four new tasks, each with a fixture, a naive reference that misses exactly one class, a correct reference and an out-of-workspace probe: `005-stats-median-cli` (logic — even counts, ordering numbers as numbers), `006-config-env-overrides` (caller contract — an environment string is not the number or boolean its consumer needs, and `DEBUG=false` must not leave debugging on), `007-notes-import-cli` (partial failure — a bulk import that stops halfway), `008-customer-lookup-cache` (state transitions — cache invalidation and a key that must include the options). Behavioural task headers now declare `project:` and `classes:`, and `tests/devflow-eval.bats` asserts the suite covers all six classes with at least six tasks across at least three project types. 15 new bats tests (12 calibration, 3 coverage). `eval/README.md` documents how to compare versions and what makes a comparison mean less than it looks; `eval/baselines/README.md` indexes versions, calibration, and which versions have real run scorecards (only 4.12.0). Refs: F94(b), Wave 21.

- **First blind eval runs, on tasks 005–008 (`eval/baselines/runs/4.14.0/`).** Eight fresh subagents with no context, each given only the task's exact prompt: four through `/devflow-feature` at 4.14.0, four bare, same model. Blindness verified from the transcripts, every score taken from `devflow-eval` rather than the agent's report. **All eight scored 100% outcome** — every bare run avoided the trap its task was built around, so these four tasks have no headroom for this model and show no benefit from DevFlow; the `/devflow-feature` runs cost ~4.4× the tokens and ~20× the wall time for the same outcome. Recorded as such in `eval/baselines/4.14.0.md` §2 and `eval/baselines/README.md`, including that 003 and 004 had not been re-run blind. Also found: `devflow_artifact_any spec plan` does not look in `docs/devflow/features/`, so every `/devflow-feature` run scored `Process 1/2` despite writing a plan (fixed separately).
- **The 4.12.0 bare-run contrast did not reproduce.** Tasks 003 and 004 re-run blind (fresh subagents, prompt only, `/devflow-feature` and bare): all four score 100%. 4.12.0 had recorded the bare runs at 83% and 82%, missing `[concurrency]` and `[ordering]` — but those were self-run by the session that wrote the tasks. `eval/baselines/4.12.0.md` now carries a pointer, and `4.14.0.md` §2 covers all twelve blind runs across the six behavioural tasks: 100% everywhere, at ~4.4× the tokens and ~17× the wall time for `/devflow-feature`. Nothing in the baselines should be read as evidence that Waves 18–19 changed an outcome.

### 🐛 Fixed

- **`[4.14.0]` was filed below `[4.13.0]`** in this file. Reordered, newest first.
- **The eval `Process` check missed the feature agent's plan.** `devflow_artifact_any spec plan` looks in `docs/devflow/specs/` and `plans/`, but `devflow-feature` writes `docs/devflow/features/*-feature-plan.md`, so every `/devflow-feature` run scored `Process 1/2` despite producing a plan. Adds a `feature` artifact type to `devflow-eval` and uses it in tasks 003–008; the four recorded 4.14.0 runs re-score to `Process 2/2`, the bare ones stay at 0/2. `Outcome` was never affected.

## [4.14.0] — 2026-09-17

> Wave 21 (2 PRs, F76, F92, F93) — calibration and runtime verification. Where Wave 20 closed the standards gaps a coverage audit found, this wave closes a different gap: the framework had no way to learn from what happens *after* a cycle is approved, and no verification layer that actually executes the behavior it reasons about.
>
> **The framework learns from escapes.** A defect found after APPROVED — an external reviewer's correction, a QA bug, an incident — used to stay in a PR thread nobody revisited. `devflow-ctl escape add|list|report` classifies each one by the same six behavioral defect classes the Correctness & Behavior dimension already uses, plus a seventh for a gap no standard covers, and by which layer of the chain had the information to catch it. `metrics aggregate` now computes an escape rate — the only aggregate metric about outcome rather than process.
>
> **The framework can press the button.** Every prior verification layer — the Reviewer's blind/contrast pass, the Verifier's behavior-paths axis, Visual Diff — reasons about code. `runtime`, a fifth environment primitive alongside subagents/vision/terminal/filesystem, lets the Reviewer actually execute a plan's externally observable Feature-Level Scenario against the running system (at `deep`/`maximum` rigor) and compare observed output/logs/console/traffic against the expected outcome — the same gap Visual Diff closed for appearance, closed for behavior.
>
> **Deferred to a follow-up:** F94(b), expanding the eval suite to ≥6 behavioral tasks across ≥3 project types with a 4.10.0→4.14.0 comparative baseline table — this release ships the two mechanisms it would measure, not yet the measurement itself.
>
> **Corrected in this release:** two Wave 21 entries (escape analysis, runtime verification) had been misfiled under the `[4.13.0]` header in a prior edit — their PRs merged after `[Unreleased]` had already collapsed into `[4.13.0]`, so the diffs landed under the wrong section. Moved here, where they belong.

### ✨ Added

- **Escape analysis — the framework learns from what happens after APPROVED** (`shared/escape-analysis.md`, `devflow-ctl escape add|list|report`). Every prior wave improved what the framework can detect, load, or derive; none of them brought back what actually happened after a cycle was approved — an external reviewer's correction, a QA bug, an incident. An **escape** is classified by **class** (the six behavioral defect classes from `correctness-guide.md`, plus `standard-design` for a gap no standard covers) and **layer** (`brainstorm` · `spec` · `plan-tests` · `implementer` · `verifier` · `reviewer:{dimension}` · `standard-missing` — the point in the chain that had the information to catch it). Recording one writes to `docs/devflow/knowledge-base/escapes.md`, adds an anti-pattern to `learnings.md`, and — for `standard-missing` — seeds the user's own framework backlog, the same way the Wave 20 audit did by hand. Ingestion is read-only: a PR's comments may be fetched (`gh pr view {n} --comments`) and proposed to the user for classification, but the framework never writes back to the external review. Wired into the Finalizer and the closing step of Feature Agent, Bug-Fixer and Refactorer. `metrics-template.md` gains *Escapes after APPROVED* and an optional *Escape Layers* table; `metrics aggregate` computes an **escape rate** (fraction of aggregated cycles with at least one recorded escape) — the only aggregate metric about outcome rather than process. 14 bats tests, including a hostile-locale case (F63 precedent) for both `escape report` and the new aggregate row. Refs: F92, F93, Wave 21.
- **Runtime verification — a fifth environment primitive, `runtime`** (`shared/runtime-verification.md`). Every prior verification layer (blind/contrast review pass, the Verifier's behavior-paths axis, Visual Diff) reasons about code; none of them presses the button. When `runtime: yes` — the environment can start or drive the system under change (its CLI/server, or an automatable browser) — and rigor is `deep`/`maximum`, the Reviewer adds an optional sub-step after Visual Diff: execute a plan's externally observable Feature-Level Scenario against the live system and compare observed output/logs/console/traffic against the plan's expected outcome. A divergence is a reproducible-scenario finding under Behavioral Impact Severity, never weaker evidence than one reasoned from code. Degrades explicitly like `vision` does — with no runtime, the Correctness & Behavior contrast pass's code-level trace stands in, recorded in the review's `## Coverage`. `environment-probe.md` documents the fifth primitive and its fallback; all 5 `editor-profiles/*.yaml` declare `capabilities.runtime`; `validate-framework.sh` §9b now requires every profile to declare it (previously only 4 of the 5 primitives were enforced). Refs: F76, Wave 21.

## [4.13.0] — 2026-09-17

> Wave 20 (5 PRs, F84–F89) — four new standards for the domains no standard owned, then an audit asking the same question of all twenty: *what behavioral defect in this domain has no rule or severity?*
>
> Sixteen standards covered algorithmic performance, server-side caching, concurrency, and event delivery — none owned the class of defect an external PR review kept finding: a tab requesting data it doesn't need, a view not resetting when its context changes, a slow response overwriting a faster one, an integration retried into a duplicate charge, a migration that strands the previous app version mid-deploy, a pattern reached for because it's a recognizable name rather than because a second variant exists. Four standards close those gaps — `state-lifecycle.md`, `integration-consumption.md`, `data-persistence.md`, `design-patterns.md` — each with the Design-Time Decisions / Implementation Self-Check pair Wave 19 made mandatory, each wired into the Reviewer without breaching the 5-standard-per-subagent cap (`design-patterns.md` got its own single-standard Domain group, 5d, when subagent 3 had no room left).
>
> The audit that followed found three real gaps in the *existing* sixteen — a cached authorization that outlives the permission it was based on, a cleanup failure that swallows the original error, a UI state transition that can resolve into the wrong component — and closed them with no section renumbered. Everything else either had no behavioral instance or was already owned by one of the four new standards.
>
> **Still not measured against a pre-Wave-20 baseline.** `eval/baselines/4.13.0.md` re-scores the same two behavioral tasks (fixtures unchanged since 4.10.0); it cannot show whether the new standards change what a real `/devflow-feature` run produces, because neither of the two eval tasks currently exercises state lifecycle, external integrations, persistence, or pattern selection — only the concurrency and ordering classes Wave 18–19 already targeted.

### ✨ Added

- **`state-lifecycle.md` — the 17th standard: state and data lifecycle** (v1.0.0). Sixteen standards covered algorithmic performance, server-side caching, thread/process concurrency and event delivery — none owned the class of defect an external PR review kept finding: a UI tab requesting data it doesn't need, an account-receivable view not resetting when the customer changes, a slow response overwriting a faster one. This standard is transversal (applies whenever a change introduces or modifies state that outlives a single call, not gated behind a project-type condition) and covers: single ownership per value (§1), derived vs. stored state (§2), invalidation on dependency change (§3), context-scoped reset (§4), subscription/timer/listener teardown (§5), out-of-order async results — cross-linking `behavior-scenarios.md`'s Order and Change-while-in-flight Transition Prompts (§6), work performed only when consumed (§7), and cache key completeness (§8). Three canonical-owner boundaries recorded in `standards-dry-policy.md`: `performance.md` §3 keeps server-side cache mechanics, `concurrency.md` §7 keeps background-process lifecycle, `performance.md` §4 keeps the throughput angle of unnecessary async work — this standard owns the invalidation trigger, the state-holding teardown, and the async-result staleness respectively. Registered in `standards-quick-card.md`, `critical-friend.md` and `standards-loading.md`; linked from Architect, Planner, Implementer, Debugger, Performance Agent, and the Reviewer's subagent 2 (renamed *Performance, Concurrency & State* — still within the 5-standard cap `validate-framework.sh` §17 enforces). `standards/CHANGELOG.md` → 2.20.0. (F84, Wave 20)
- **`integration-consumption.md` — the 18th standard: the client side of calling an external integration.** `rest-api.md` owns exposing an endpoint; `event-driven-architecture.md` owns async producer/consumer contracts; nothing owned *calling out* to a service the project does not control — timeouts, cancellation, safe retries, observable wait states, partial/stale responses, degradation, and typed boundaries. Four canonical-owner boundaries recorded in `standards-dry-policy.md` against `concurrency.md` §5, `error-handling.md` §8, and `clean-architecture.md`. Registered in `standards-quick-card.md`, `critical-friend.md`, `standards-loading.md`; the Reviewer's Domain group 5a — Interfaces now triggers on external integration calls too (3 standards, under the 5-cap). `standards/CHANGELOG.md` → 2.21.0. (F85, Wave 20)
- **`data-persistence.md` — the 19th standard: schema correctness and evolvability.** `performance.md` §2 owns query efficiency; nothing owned whether the schema itself rejects invalid data, whether a migration strands the previous app version mid-deploy, or whether a multi-step write can leave half its effects committed. Covers schema invariants, reversible/backward-compatible migrations, transactional boundaries, referential integrity, query-driven indexing, an explicit deletion strategy, and multi-tenant isolation. Three canonical-owner boundaries recorded in `standards-dry-policy.md` against `performance.md` §2, `security.md` §2, and `concurrency.md` §3. Wired into `devflow-migrate` as its primary consumer. Reviewer's subagent 2 renamed *Performance, Concurrency & Data* (4 standards, under the 5-cap). `standards/CHANGELOG.md` → 2.22.0. (F86, Wave 20)
- **`design-patterns.md` — the 20th standard: when a tactical pattern earns its complexity, and when not to reach for one.** `solid.md` §2 says extend rather than modify; `project-design.md` says which architectural pattern the project follows; nothing named the tactical patterns (Strategy, Factory, Adapter, Repository, Observer, State, Command, Decorator, Facade, Builder) or, more importantly, when *not* to use one — a pattern applied where a plain conditional would do is the KISS violation `design-principles.md §5` already prohibits, wearing a design-pattern's name. Deliberately no BLOCK trigger by default. Three canonical-owner boundaries recorded against `design-principles.md` §2, `project-design.md` §2, `solid.md` §2. New Reviewer Domain group **5d — Structural Patterns** (a single-standard group, since subagent 3 was already at the 5-cap). `standards/CHANGELOG.md` → 2.23.0. (F87, Wave 20)
- **Behavioral gap audit across all 20 standards (F88, F89).** Asked one question of every standard — "what behavioral defect in this domain has no rule or severity?" — instead of extrapolating from any specific bug report. Three real gaps found and closed, no section renumbered: `security.md` (§2, v2.6.0) — an authorization decision cached in a session/token/flag must be re-evaluated after the underlying permission changes; `error-handling.md` (§6, v1.4.0) — a failure during cleanup/rollback itself must not silently replace or discard the original error; `ui-design.md` (§6, v2.7.0) — a Loading/Error/Success transition must not resolve into a currently-visible component's state after its selection has changed, citing `state-lifecycle.md §6` as the mechanism's owner rather than restating it. Every other gap either had no behavioral instance or was already owned by one of Wave 20's four new standards. `review-checklist.md` gains two behavior-oriented items in API-Specific and UI-Specific Checks, citing sources. Full per-standard table: `docs/devflow-audit-review-quality.md` → Apéndice §A. `standards/CHANGELOG.md` → 2.24.0.

## [4.12.0] — 2026-09-16

> Wave 19 (9 PRs, F73–F75, F77, F79–F81, F90, F91) — the improvements Wave 18 made to the *review* move upstream, to the phases that *produce* the code. Wave 18 taught the Reviewer to look for defects that break no written rule; this wave removes the reasons those defects were written in the first place.
>
> Three gaps, closed in order. **Tests described inputs, not sequences** — with TDD, a behavior no test describes is not handled, so the spec now carries a State & Interaction Matrix, the plan derives Feature-Level Scenarios from it, the Implementer must handle a missing case of requested behavior through its own test instead of leaving it because "it wasn't in the plan", and the Verifier and Task Supervisor check that every criterion and scenario has a code path. **Standards reached the code only at review** — every agent that writes the design, plan or code loaded a standard only when a BLOCK red flag matched, and a standard had no section for anyone but a reviewer; now every agent loads by domain, all 16 standards carry Design-Time Decisions and an Implementation Self-Check, the spec records the decisions in Standards Applied, and every task carries its own Standards constraints — the only way a decision reaches a task subagent that reads nothing but its work packet. **Standards were applied generically** — a per-project standards profile records how this codebase expresses each one, with real files.
>
> Along the way: a duplication check that had never compared a single bullet line (a `grep` parsing `- ` as an option), a context-loading table that never read the scenarios the Brainstormer now writes, and an eval calibration test that failed intermittently on port collisions in the ephemeral range.
>
> **Still not measured.** No model run of the behavioural eval tasks has been recorded on 4.10.0, 4.11.0 or 4.12.0; `eval/baselines/` holds the calibration and the protocol. These two waves change what the agents are instructed and required to do, not a demonstrated outcome.
>
> Deliberately **not** in this wave: new standards for the domains no standard owns yet — state and data lifecycle, integration consumption, persistence, tactical design patterns — which is Wave 20.

### ✨ Added

- **Behavior scenarios are derived before the tests are written** (`shared/behavior-scenarios.md`). With TDD, code does what its tests describe and nothing more; the plan required a happy path, an edge case and a failure scenario *per task* — unit-level, and phrased as inputs ("empty", "invalid"). Nothing asked for tests of *sequences*: the input changing while work is in flight, an action repeated, results arriving out of order, a step failing after another succeeded, what must reset and what must persist. Those behaviors had no test, so the Implementer's "minimal code to pass" did not handle them — by construction. The canonical pattern defines the chain and eight Transition Prompts, and is wired through every phase that produces the tests:
  - **Brainstormer / Feature Agent** — a *Transitions & Lifecycle* question category and `## Behavior Scenarios` in the Understanding Summary and `context.md`, in the user's terms (no design).
  - **Architect** — a required `### State & Interaction Matrix` in the spec: for every stateful unit, states × events → observable expected result, each row with its source; or exactly `N/A — stateless: {reason}`. UI mockup states now include the matrix's transition states. The Spec Digest lists stateful units.
  - **Planner** — a required `## Feature-Level Scenarios` section: every non-N/A matrix row maps to at least one Given/When/Then scenario with an owning task, whose test appears in that task under `🔁 Sequence / interaction scenario`, written to fail first. Specs written before the matrix existed fall back to `context.md` scenarios and edge cases.
  - **Feature Agent plan** — a `### Behavior Scenarios` table with owning task and sequence test.
  - **Traceability** — a `Behavior Scenario` source: one row per scenario, counted by `devflow-ctl traceability check` like DoD criteria and edge cases; late-discovered scenarios are added, not dropped.
  (F73, F90, F91, Wave 19)
- **`devflow-ctl artifacts check spec|plan` enforce it.** `spec` requires *State & Interaction Matrix* and `plan` requires *Feature-Level Scenarios*; a heading alone fails — the section needs table rows or an explicit `N/A`. With `--spec`, a plan whose spec has a real matrix fails if its scenarios are N/A or empty. A spec that predates the matrix imposes nothing. Nine bats tests (four fail against the previous `devflow-ctl`); the existing plan fixture gains the section. The Feature Agent's own plan is not machine-checked — `artifacts check` has no feature-plan type. (F73, F91, Wave 19)
- **Standards gain design-time and implementation sections** — all 16 standards. A standard's mandatory sections were Severity Classification, Code Review Checklist and Limited Scope: all written for *reviewing* code that already exists. The Architect read fourteen standards with no format telling it what to decide from them, and the Implementer had nothing to verify against before handing off. Each standard now ends with **Design-Time Decisions** (what the spec must decide and record for this domain — trust boundaries and authorization per operation, error vocabulary and atomicity, data volumes and caching, test levels and seams, layer placement, variation points…) and **Implementation Self-Check** (5–6 checks the author confirms before marking a task done). Both are appended — no section renumbered, every existing citation still valid — and every item cites the section it applies. Delivered in two halves: `design-principles`, `solid`, `clean-architecture`, `project-design`, `security`, `error-handling`, `testing`, `performance` (`standards/CHANGELOG.md` → 2.18.0), then `concurrency`, `logging`, `dependencies`, `rest-api`, `event-driven-architecture`, `ui-design`, `accessibility`, `git-conventions` (2.19.0). (F79, Wave 19)
- **`validate-framework.sh` §12.3** requires the two phase sections in every standard — as an **ERROR**: a standard written only for review is no longer accepted (16 errors against the tree before the second half of the migration). Two bats tests. (F79, Wave 19)
- **Standards reach the plan and the code, not only the review** (`spec-template.md` → *Standards Applied*, `plan-template.md` → *Standards constraints*). The Architect read the applicable standards but the spec had a single place to show how one was applied (*Concurrency Strategy*); the plan's work packets carried no standards at all; and the Implementer's task subagents are forbidden to read anything outside their work packet — so a design decision a standard required, unless the Planner happened to copy it into the implementation guide, never reached the agent writing the code. Now:
  - **Spec — `### Standards Applied`** (required): one row per standard whose domain applies (`design-principles.md` always), with the decisions its *Design-Time Decisions* section asks for and where the spec materializes them. Standards with a dedicated section (*Concurrency Strategy*, *API Contract*) point there rather than repeat it — *Concurrency Strategy* is kept, not absorbed, because `artifacts check plan --spec` reads it.
  - **Plan — `**Standards constraints:**`** in every work packet (required): `{standard}.md §N` plus the concrete rule for that task, drawn from Standards Applied; `N/A — {reason}` only for a task that changes no code or tests. The Planner writes them; the Feature Agent's plan carries them too.
  - **Implementer** — task subagents read their Standards constraints and run each listed standard's *Implementation Self-Check* before reporting done; `tdd-procedure.md` adds the self-check before approval or commit.
  - **Task Supervisor** — plan compliance also checks each Standards constraints line; a visible contradiction is cited to that section with its own severity.
  - **`devflow-ctl artifacts check`** — `spec` requires *Standards Applied* with rows; `plan` names every task without a non-empty *Standards constraints* line. Four bats tests (three fail against the previous `devflow-ctl`); existing spec/plan fixtures gain the sections.
  (F80, Wave 19)
- **A standards profile per project** (`devflow-templates` → `standards-profile`, template `devflow-templates/standards-profile-template.md`, saved to `docs/devflow/knowledge-base/standards-profile.md`). The standards are deliberately technology-agnostic, and nothing translated them into the stack at hand — "translate errors at layer boundaries" or "release resources on every path" were applied generically, in shapes the project does not use. `shared/templates/*.md` held part of that knowledge, but as generic references only the Architect read. The profile records, for this codebase: **where each responsibility lives**, **how each applicable standard is expressed** (cited to its section), **the primitive used for recurring needs** (cancellation, cleanup, transactions, validation, retries, idempotency, caching, test time), and **known deviations** — so agents neither copy them into new code nor fix them out of scope. Every row must name a real file; a row that cannot be backed by one is left out, never filled from the reference template. Generated by the Template Agent with its own approval gate; recommended by the Reverse Agent (Full/Deep); kept current by the Finalizer, which updates rows in place when a cycle changes a convention. Architect, Planner, Implementer, Feature Agent and Reviewer read it next to `learnings.md`; the Reviewer's Architecture & Design subagent treats divergence from a profile idiom as a `project-design.md §1` finding. `standards-loading.md` gains rule 5 (*apply through the project's idioms*); the six reference templates state that the profile wins. `devflow-ctl knowledge list` reports the profile's rows and last update, or how to create it — three bats tests. (F81, Wave 19)

### 🔄 Changed

- **The Implementer handles the cases the plan forgot — through a test, never silently** (`shared/behavior-scenarios.md` → Discovered During Implementation). "Write minimal code to pass tests — nothing more, nothing less" and "NEVER add features not in the plan" did not distinguish *adding functionality nobody asked for* (correctly prohibited) from *handling a reachable situation where the requested behavior is observably wrong* (which the plan simply missed). Read literally, an obedient Implementer left the defect in place and said nothing. The rules now separate them with one question — *would the person who asked for this feature call the current behavior a bug?* — and a generic example of each. New functionality stays prohibited and goes to Additional Recommendations. A missing case is **required**: stated as a scenario, Red first, minimal Green within the task's files (scope rules unchanged beyond them), recorded as `(discovered)` in the plan's scenarios and in `traceability.md` (its own Source, so it stays visible in `traceability check`), and named as a plan gap. Applied to `devflow-implement` and the Feature Agent's Green phase; `testing.md` §9 (v1.4.0) clarifies that "no extra branches" means no branch without a failing test demanding it. (F74, Wave 19)
- **Verifier and Task Supervisor check behavior paths** (`verifier-subagent.md` axis 6, `task-supervisor.md` axis 4). Both layers explicitly excluded functional reasoning ("no deep quality review"), which — combined with a Reviewer that until Wave 18 reasoned about no behavior either — left correctness with no pre-review layer at all. The new axis is static and bounded to the plan's own claims: for each acceptance criterion and each Feature-Level Scenario (per task for the supervisor, globally for the verifier), is there a code path that produces the expected outcome, and none that contradicts it? No path → WARN; a contradicting path traceable as a reproducible scenario → BLOCK (a stated criterion the code demonstrably fails); an owned scenario with no sequence test → WARN. Hunting for defects the plan never described stays the Reviewer's Correctness & Behavior dimension — a new anti-pattern says so. Implementer briefs, `rules.md` and the layer comparison table updated. (F75, Wave 19)
- **Every agent loads standards by domain, not by red flag** (`shared/standards-loading.md`, `standards-quick-card.md`). Wave 18 fixed the Reviewer; the agents that *write* the design, the plan and the code still loaded a full standard **only when a Quick Card red flag matched** — Implementer, Planner, Feature Agent, Bug-Fixer, Refactorer, the Critical Friend procedure, and the Orchestrator's Validation Gate. Because the Quick Card lists BLOCK triggers only, SRP, OCP, DRY, SoC, KISS, test design, error translation and most UI rules were never in front of the agent producing the code — they surfaced in review, or in the PR. All of them now reference the single policy: load the full text of every standard whose domain applies, scan the Quick Card's BLOCK triggers first, never treat it as the gate; when unsure, load. The Quick Card's own *How to use* says so. The Implementer decides the applicable standards per task and passes them in each task subagent's brief (previously "relevant standards", undefined). The standalone inline self-review covers every applicable standard plus the Transition Prompts instead of a fixed five-item list. The Architect gains an explicit pointer to the policy and a link to `testing.md` for the Test Architecture and the State & Interaction Matrix. `standards-loading.md` lists every adopting agent. (F77, Wave 19)
- **`validate-framework.sh` §18** now also rejects `scan first, load on demand`, `If a red flag matches` and `red flag matches or` anywhere in the skills (10 errors against the previous tree), and requires every standard to have a domain-signal row in `standards-loading.md` — a standard without one has no rule for when any agent loads it. Two new bats tests. *Deviation from the plan:* the per-standard *When this applies* blocks were not duplicated into the Quick Card; the signal table in `standards-loading.md` stays the single source (`standards-dry-policy.md`) and the check enforces coverage there instead. (F77, Wave 19)

### 🐛 Fixed

- **`validate-framework.sh` §14 never compared bullet lines between standards.** `grep -qxF "$line" file` treated any line starting with `- ` — nearly every rule, DO and DON'T in a standard — as a command-line option, failed, and had its error silenced by `2>/dev/null`, so the duplication check only ever compared the few non-bullet prose lines. Now `grep -qxF -- "$line"`. The repository has no real duplicates once bullets are compared. §14 also skipped everything after *Applying This Standard with a Limited Scope* (it assumed that section was last); it now skips only that section, so appended sections are checked too. Bats test that fails against the previous validator. (F79)
- **`rules.md` → incremental context loading omitted Behavior Scenarios.** The default list of `context.md` sections each agent reads did not include the `## Behavior Scenarios` section the Brainstormer now writes (Wave 19 PR9), so by default the Architect never loaded what its State & Interaction Matrix traces to, nor the Planner what its Feature-Level Scenarios derive from. The Architect and Planner now read `Edge Cases` and `Behavior Scenarios`; the Reviewer reads `Behavior Scenarios`, noted as contrast-pass only for Correctness & Behavior so its blind pass stays blind. (F73)
- **Intermittent failure of the eval calibration test** (`calibration 003: correct reference passes every outcome check`, seen on the `C` CI job). Two causes, both reproduced under load: the managed service picked a random port in 30000–39999, which overlaps Linux's ephemeral range (32768–60999) used by outbound `curl` connections and by tests binding port 0 — so the service sometimes died with `EADDRINUSE`; and readiness waited a fixed 10 s, too short for `npm start` on a loaded runner. `eval_serve_start` now picks ports in 20000–29999, retries on a new port (up to 3 times) when the service dies with `EADDRINUSE` — never when the caller fixed `EVAL_PORT` — waits up to `EVAL_SERVE_TIMEOUT` seconds (default 30), and returns at once when the service process has exited instead of burning the window. The calibration tests print the failing checks and the service log when they fail, so a CI failure is diagnosable. Verified with 36 concurrent scorings of the correct reference (6 in parallel × 6 rounds): 36/36 at 100%, versus 1–2 failures per 30 before. New bats test for the early-exit path (fails against the previous engine). (F94)

## [4.11.0] — 2026-09-16

> Wave 18 (7 PRs, F65–F72, F78, F82, F83, F94, F95, F96) — the review stops checking only whether code follows the rules and starts checking what the code does. Seventeen waves had built a reviewer that compared changes against standards and against the plan. Defects that break no written rule — an inverted condition, derived state never reset, a side effect performed twice, a caller whose assumption the change broke — had no dimension looking for them, could not be reported without a standard to cite, had no severity ceiling, and were approved consistently by every layer whenever the plan had not imagined the case. An external PR reviewer, with none of those constraints, kept finding them.
>
> The wave closes that gap in order: first a way to **measure** it (behavioural eval tasks, calibrated before any change), then a way to **report** it (scenario evidence and Behavioral Impact Severity), then a reviewer that **looks** for it (Correctness & Behavior, with a blind pass that never reads the plan first), then the review's own hygiene — a subagent split so no dimension carries nine standards, one standards-loading policy instead of four, skip criteria read from the diff instead of judged by the author, a checklist that cites sources instead of declaring severities, and a Coverage section that makes a superficial APPROVED visible. Four new validator sections (§16–§19) keep each of those from eroding; each was written to fail against the tree before its fix.
>
> **Not yet measured.** The behavioural eval tasks are calibrated (fixture, naive and correct references score apart, asserted in bats), but the model runs — `/devflow-feature` vs a bare prompt, on 4.10.0 and on 4.11.0 — have not been recorded. Until they are, this release changes what the reviewer is instructed to do, not a demonstrated outcome (`eval/baselines/`).
>
> Deliberately **not** in this wave: the agents that *write* code still load standards only on a Quick Card red flag and still receive no behaviour scenarios from the plan — that is Wave 19 (`docs/implementation-plan-waves-18-21.md`).

### ✨ Added

- **Behavioural golden tasks and an eval baseline, taken before touching the review** (`eval/tasks/003-order-payment-lifecycle`, `eval/tasks/004-project-panel-tab`, `eval/baselines/4.10.0.md`). The two existing tasks are first-shot-correct routine work — a capable model passes them bare, so they could never show a verification change doing anything. The new tasks state a normal functional requirement and put most outcome weight on behaviour that requirement *implies* but does not spell out: repetition, invalid transitions, a declined charge, concurrent requests, a tab loading while inactive, switching selection, a late response for an old selection, a failure after a switch. Each ships a `fixture/` (the starting project), a `naive` and a `correct` reference, and checks gated on the happy path so an untouched fixture cannot pass a "X is rejected" check vacuously. Task 004 also measures whether a run propagates a latent flaw from the convention it was told to follow. Calibrated and asserted in bats: fixture 16% / 11%, naive 83% / 82% (each failing on exactly the one behavioural check it was written to miss), correct 100% / 100%, threshold 90. Probe scripts live next to `checks.sh`, outside the workspace, so the run under evaluation can neither read nor edit them. First PR of Wave 18: without a number before the change, no wave can show it improved anything. (F94, Wave 18)
- **`devflow-eval init <task> <dest> [--reference <name>]`** seeds a result workspace from a task's `fixture/`, optionally overlaying a reference implementation for calibration. Refuses a non-empty destination — a mixed workspace makes the score meaningless. Task-id resolution is now shared by `init` and `score`. (F94, Wave 18)
- **A finding can be grounded in a reproducible scenario, not only a standard citation** (`rules.md` → *Finding Evidence*). `rules.md` said *"Opinions without citations are not challenges; they are preferences"*, and the Reviewer, the Critical Friend procedure and six standalone skills repeated a citation-only finding format. A defect that breaks no written rule — an inverted condition, a state that is never reset, a side effect performed twice, a caller whose expectation the change silently breaks — had no valid form and was dropped; an external PR reviewer, which has no such rule, then found it. A finding is now valid with **either** a standard citation **or** a scenario whose every part is concrete: precondition, sequence, observed behaviour traced to a `{file:line}`, and the *source* of the expected behaviour (requirement, DoD, spec, contract, documented behaviour, existing convention). Speculation ("might break"), advice without a defect, and taste do not qualify. A valid scenario is never discarded or downgraded because no standard covers it — that is a coverage gap in the standards, not evidence the behaviour is acceptable. Wired into `critical-friend.md`, `devflow-review` (Rules and Synthesis), `review-checklist.md` (new *Evidence* column), `artifact-checklist.md`, and the feature, bug-fix, refactor, perf, debug and migrate skills — each referencing the definition instead of restating it. (F66, F96, Wave 18)
- **Behavioral Impact Severity** (`rules.md`) — one transversal table classifying scenario-backed findings by observable impact, independent of any standard: incorrect observable result, data from another context, lost/duplicated/partial data, an external side effect performed the wrong number of times, or a failed DoD criterion → BLOCK; redundant work with real cost, a degraded secondary path, recoverable inconsistency → WARN; robustness with no demonstrable failure → INFO. Before, BLOCK meant only security, data loss or an architectural violation, and several standards have no BLOCK trigger at all (`design-principles.md` declares none by design), so an observable functional defect had no ceiling. The *Three severities* table and the BLOCK elevation rule now include it. Standards keep their own Severity Classification for citation-backed findings. (F67, Wave 18)
- **Correctness & Behavior — a fourth review dimension that reviews what the code does** (`devflow-review/correctness-guide.md`, `devflow-review/SKILL.md` Step 3). The three existing subagents — Security & Safety, Performance & Concurrency, Architecture/Quality/Plan — all compare code against rules; none reasoned about execution, so defects that break no rule (an inverted condition, derived state never reset, a side effect performed twice or for a result nothing consumes, a caller whose assumption the change broke, a partial failure that leaves state behind) had no owner. The new subagent inventories each changed unit's inputs, state, side effects, outputs and **consumers**, walks six defect classes (logic, state transitions, side effects, contract with consumers, data limits, partial failure), and turns each suspicion into a traced reproducible scenario — or an *open question*, never a finding, when the path cannot be traced. It also reasons about **test adequacy** by mutation: a plausible single mistake on a behavior-relevant path that no test would catch is reported against `testing.md §4`. (F65, F69, Wave 18)
- **The review is no longer anchored only to the plan.** Task Supervisor, Verifier and the Architecture subagent all compare against the plan, so a behavior the plan never considered was approved consistently by every layer. The Correctness & Behavior subagent runs a **blind pass** — changed files, their direct consumers and dependencies, and their tests; no spec, plan, DoD or Implementer report — and records its findings before a **contrast pass** reads the plan to classify each one: *implementation defect* (→ Implementer), *plan gap* (→ Planner, or the invoking agent amends its plan; still counts toward the verdict — an unplanned defect is still a defect), or *deliberate decision* (→ dropped or INFO citing it). Without subagents, and on the Reviewer's inline path, ordering replaces isolation: the blind pass runs before the spec/plan is read. The inline path now reduces dispatch cost, never dimensions; the dimension may be skipped only at `light` rigor for a diff with no behavioral change, with the reason stated. (F72, Wave 18)
- **The Reviewer reads consumers, not only changed files** — from the plan's Impact Zone table, `devflow-ctl scope impact`, or a direct reference search, capped at direct consumers and dependencies. Contract breaks live in the relationship between a changed file and an unchanged one. (F68, Wave 18)
- **Every review declares its coverage** (`review-checklist.md` → template `## Coverage`, `devflow-ctl artifacts check review`). A review document listed findings and a verdict but not what was examined: which dimensions ran or were skipped and why, which standards were loaded in full, which consumers and reference implementation were read, how many scenarios were walked, which deterministic checks ran, whether the review took the inline path and on which diff signals. An APPROVED verdict from a superficial review was indistinguishable from a thorough one, and the skipped-scan, missing-traceability and skipped-visual-diff notes the Reviewer already had to make had no fixed place. The template now has a Coverage table per dimension plus review path, diff signals, deterministic checks, visual diff and an explicit *Not covered* line; subagents return the standards they loaded so synthesis can fill it; the three existing "note it in the review" instructions point at it. `artifacts check review` requires the section, fails it when empty, and fails it when it does not account for Correctness & Behavior — the one dimension that may legitimately be skipped, whose absence would otherwise be invisible. Four bats tests (three fail against the previous `devflow-ctl`). Reviews saved before this change do not have the section; the check applies when a review is validated, not retroactively. (F95, Wave 18)
- **`validate-framework.sh` §16 — Finding evidence contract.** Asserts `rules.md` defines *Finding Evidence* and *Behavioral Impact Severity* exactly once, that no other document restates the severity table under its own heading, and that no document reinstates a citation-only finding rule. Written to fail first: against the previous tree it reports 13 errors (two missing sections, eleven citation-only phrasings across rules.md, the Reviewer and six standalone skills). Five fixture-driven tests in `tests/validate-framework.bats`. (F66, F67, Wave 18)
- **`validate-framework.sh` §18 — Standards loading & skip signals.** Requires `standards-loading.md` and the *Objective Diff Signals* section to exist, the Reviewer to reference the policy, and no quick-card gate, `**Always:** SOLID` list or "mechanical" skip criterion to survive anywhere in the skills. Written to fail first: 8 errors against the previous tree. Five fixture-driven bats tests. (F78, F83, Wave 18)
- **`validate-framework.sh` §19 — Review checklist single source.** Fails on any severity marker or severity word in the check sections, on a check item with no source (itself or via its section's intro line), and on a `{standard}.md §N` citation to a section that does not exist. Written to fail first: 39 errors against the previous checklist (16 severity declarations, 23 unsourced items). Five fixture-driven bats tests. (F82, Wave 18)

### 🔄 Changed

- Wiring: synthesis keeps both pieces of evidence when a standards finding and a behavior finding coincide, and routes by classification; `review-checklist.md` gains a *Correctness & Behavior* section and an optional *Open Questions* section in the template; `artifact-checklist.md` requires the dimension (or a stated skip); `adaptive-skills.md`, `environment-probe.md`, `parallel-subagents.md`, `docs/ARCHITECTURE.md` and the `devflow-review.prompt.md` mirror updated. (F65, F68, F72, Wave 18)
- **Review subagent 3 split: Architecture & Design, plus conditional Domain groups** (`devflow-review/SKILL.md` Step 3). Subagent 3 carried nine standards and plan compliance while subagents 1 and 2 carried two each, so the domains at the end of its list — UI, accessibility, logging, dependencies — got the most superficial review. **3 — Architecture & Design** now loads design-principles, SOLID, Clean Architecture, Project Design and Testing (design-principles was not loaded by any subagent before). **5 — Domain** is dispatched once **per group whose trigger the diff meets** — *Interfaces* (REST API, Event-Driven Architecture), *Presentation* (UI Design, Accessibility), *Operations* (Logging, Dependencies) — and not at all when none applies. Event-Driven Architecture had no reviewing subagent and no checklist section; it now has both. Git conventions move to synthesis, where the branch and commit metadata already are. Subagents 3 and 4 split tests explicitly: 3 judges test *design*, 4 judges test *adequacy*. (F70, Wave 18)
- **Consistency with the reference implementation is reviewed.** The plan names a *Reference implementation* per task, but no layer ever compared the new code with it. Subagent 3 now reads it (or, without one, the closest existing sibling of the same kind, and says which) and compares structure, naming, error handling, state/data-loading organization and test style; an unrecorded divergence is a finding against `project-design.md §1`. Consistency never overrides behavior: a defect faithfully copied from the reference is subagent 4's finding, and the original goes to the backlog. (F71, Wave 18)
- **`review-checklist.md` → Section Ownership** maps every check section to exactly one subagent. **`validate-framework.sh` §17 — Review dimension load** fails when a dispatch row links more than five standards, when a checklist section has zero or several owners, or when an owner is not a subagent in `SKILL.md`. Written to fail first: 14 errors against the previous tree. Seven fixture-driven bats tests, including the cap boundary and a dispatch row with no standard links — which initially aborted the whole validator under `pipefail` (`grep` exiting 1) and is now guarded. (F70, Wave 18)
- **One rule for when the Reviewer loads a standard** (`shared/standards-loading.md`). The Reviewer had four: its Rules said *load every domain in scope — thoroughness first*; Step 3 said each subagent loads a full standard *only if a Quick Card red flag matches*; the inline path had its own criteria; and Standalone Mode chose standards by `Feature Type` from a list that omitted seven of them (design-principles, testing, error-handling, logging, concurrency, dependencies, git-conventions). The most restrictive won in practice, and because the Quick Card lists BLOCK triggers only, every WARN-level rule — most of design, structure and testing — was never read during review. Now a standard is loaded when its **domain signal** is present in the change (a table of signals per standard); the Quick Card is scanned first for BLOCK triggers but never decides whether a standard is read; when unsure, load. Each review subagent applies the rule to the standards of its own dispatch row, and Standalone Mode selects standards exactly like Cycle Mode. Adopted by the Reviewer in this change; the other agents keep their current loading rule until they are wired to the same policy. (F78, Wave 18)
- **Objective Diff Signals replace self-assessed skip criteria** (`adaptive-skills.md`). The Reviewer's inline path, the Verifier's skip and the Implementer's pre-review skip depended on the author judging its own change *mechanical*, *not security-sensitive* or *not performance-sensitive* — the agent least able to see what a change touches. Six signals are now read from the diff: S1 control flow, S2 state, S3 side effect, S4 contract, S5 security surface, S6 performance surface. Inline review: ≤ 2 files (≤ 4 at `light`) and none of S3–S6. Verifier skip: none of S3–S6 plus the existing count criteria. Correctness & Behavior skip: `light` rigor and none of S1–S4. Signals found are recorded whenever a skip is applied; when unsure, a signal counts as present. (F83, Wave 18)
- **`review-checklist.md` no longer declares severities** — every check item names its source, and severity comes only from that source: a standard's Severity Classification, `rules.md` → Behavioral Impact Severity, or the spec/plan (*(plan)* items). The checklist carried sixteen 🔴 BLOCK markers of its own, and some contradicted the standards they paraphrased. Each divergence was settled **in the standard**: *single responsibility* was BLOCK in the checklist and WARN in `solid.md §8` — it stays WARN (a maintainability concern; a behavioral defect it causes is classified separately); an *overlay defined inline in the component that opens it* was BLOCK in the checklist and had no trigger in `ui-design.md` — the rule moves into `ui-design.md` §5 with a WARN trigger in §16 (v2.5.0). While re-citing every item: the UI section no longer duplicates the Accessibility section, *Error handling present at boundaries* moved from Code Quality to Error Handling, and Test Coverage, Security, Architecture Alignment and UI gain items for rules they already owned (regression tests, error responses, business logic placement, interaction and empty states). A new *How to Read This Checklist* section states the rule. (F82, Wave 18)

### 🐛 Fixed

- **`standards-quick-card.md`**: the logging red flag *exception caught and silently swallowed* cited `logging.md §5`, stale since `logging.md` v1.3.0 renumbered it to §6. Found while re-citing the checklist. (F82, Wave 18)

## [4.10.0] — 2026-09-09

> A single addition, from user feedback rather than an audit: `design-principles.md` shipped in Wave 15 with four transversal principles and KISS was not among them. Added as §5, written to draw a real line against YAGNI rather than rephrase it — YAGNI governs *whether* to build a thing, KISS governs the *form* of what does get built.

### ✨ Added

- **KISS as the fifth transversal design principle** (`design-principles.md` §5, v1.0.0 → v1.1.0). Written to be distinct from its neighbours rather than a restatement: YAGNI (§2) governs *whether* to build a thing at all, KISS governs the *form* of what does get built — a genuinely required feature implemented through three layers of dynamic dispatch satisfies YAGNI and violates KISS. Judges simplicity by the cost of reading code cold rather than by line count ("simple" is not "short" — a dense one-liner is the same complexity with the names removed), and separates essential complexity, inherent to the problem, from accidental complexity the solution introduced. Premature optimization is framed as unjustified complexity, cross-linking `performance.md` §6 as canonical owner of *how* to measure instead of restating it. Adds a checklist item, a WARN trigger (optimization with no profiling data behind it), an INFO trigger, and a Limited Scope constraint distinguishing cleanup of code the task already touches from a separate simplification that gets backlogged. Registered in `standards-quick-card.md` and `critical-friend.md`; the new `performance.md`/`design-principles.md` overlap is recorded in `standards-dry-policy.md`'s canonical-owner table, as that document requires. §1–§4 were deliberately **not** renumbered — `event-driven-architecture.md` cites §2 and §4 in four places, and citation stability outweighs placing KISS beside YAGNI. (F64)

## [4.9.0] — 2026-09-08

> Wave 17 (2 PRs, F61–F63) — detection, not capability. Sixteen waves had only ever added things the framework could *do*; this one adds three ways for it to notice that something is wrong. The check for the F60 class, a linter over the bash kernel, and a second locale in CI. Between them they found a `rm -rf` that could delete every session, a locale guard that had been inert since Wave 16, and a test that asserted a decimal point without testing one. All three by execution — none would have survived contact with a code review, because none of them was visible to one.
>
> Also the first wave executed through DevFlow's own lifecycle on this repository rather than driven by hand: real session, spec and plan passing `artifacts check`, traceability at 100%, review recording its own defects. `docs/devflow/specs`, `plans` and `reviews` had been empty since the framework was created.
>
> Deliberately **not** in this wave: the context-budget instrumentation and the standards manifest, both held until the eval harness can say whether they are worth their cost.

### 🐛 Fixed

- **The Wave 16 locale guard did not actually guard anything.** `metrics aggregate` pinned `LC_NUMERIC=C` on its three `awk` calls, but `LC_ALL` takes precedence over every `LC_*` variable — so on any system or CI job that exports `LC_ALL` (the user's own machine, and the new matrix job), `awk`'s `printf "%.1f"` still wrote `1,0`. Now `LC_ALL=C`. Found by the F63 matrix on its first run, which is the entire argument for having it. (F63, Wave 17)
- **A test that looked like it asserted a decimal point but did not.** `grep -q "Avg. BLOCKs per cycle | 1.0"` is a BRE: the unescaped `.` is a wildcard, so it matched `1,0` just as happily and silently stopped testing the separator. This is why the original locale bug shipped green. Now `grep -qF`, plus a dedicated test that runs the aggregation under a hostile `LC_ALL`/`LC_NUMERIC` and asserts no comma appears in any `Avg.` row — the assertion that makes the CI matrix able to catch a regression instead of merely re-running. (F63, Wave 17)
- **Eight `shellcheck` warning-level findings**, including two unguarded destructive paths: `cmd_clean`'s `rm -rf "$SESSION_ROOT/$slug"` would expand to `rm -rf "$SESSION_ROOT/"` — every session — on an empty `slug`, now `"${slug:?}"`. Also two `trap "rm -rf '$TEMP_DIR'" EXIT` handlers expanding at definition rather than signal time (`install.sh`, `uninstall.sh`), and four dead variables. (F62, Wave 17)

### ✨ Added

- **`validate-framework.sh` §15 — Multi-agent contract integrity.** The first behavioural check in a validator whose other 14 sections are all structural. A `shared/` document opts in by naming the artifact it governs (`**Contract artifact:** \`path\``) above its existing `**<Verb> by:** <Agent>` participant block; §15 then asserts that every named agent's `SKILL.md` actually references that artifact. Discovery is declaration-driven rather than a hardcoded file list, so a new contract is covered the moment it is written. An agent name that maps to no skill directory is an ERROR, never a skip — a typo must not silently disable enforcement for that participant. Verified against the bug that motivated it: reverting the F60 fix makes §15 fail with two errors naming `devflow-implement` and `devflow-review`. (F61, Wave 17)
- **`scripts/lint-shell.sh` + `npm run lint:sh`, gated in CI at severity `warning`.** The framework's kernel is ~2,400 lines of bash that every editor profile runs, and CI linted none of it. Files are discovered by extension or shebang (tracked and untracked alike), so a new script is covered the moment it exists. When `shellcheck` is missing the script skips locally but **fails** when `CI` is set — a silently-skipped gate is worse than no gate, because the build still reports green. (F62, Wave 17)
- **CI locale matrix (`LC_ALL: [C, es_ES.UTF-8]`).** The suite ran under a single locale, which is how a comma decimal separator reached `main` with every test green. (F63, Wave 17)
- **`tests/validate-framework.bats`** — first test suite for the validator (9 tests): positive, negative (the F60 shape), multi-participant reporting, unmapped agent, missing `SKILL.md`, empty tree, token derivation, token length floor, and multi-contract independence. Fixture-driven, with no production seam: the suite `cd`s into a throwaway framework tree and runs the real script, asserting on §15's own output block rather than the process exit code.

## [4.8.1] — 2026-09-08

> A second real end-to-end `/devflow` cycle (Node/TS, natural-language request with zero technical vocabulary) validated that the Wave 15 standards activate on their own merit — the Architect chose an event-driven design, explicitly rejected CQRS citing YAGNI, and applied all 4 Design Principles with evidence traceable into code comments, none of it prompted. That same cycle also surfaced this release's single fix: it never generated `traceability.md`.

### 🐛 Fixed

- **`traceability.md`'s chain of custody was only half-real.** `shared/traceability-matrix.md` declares a 4-step contract (Planner writes → Implementer updates → Reviewer validates → Finalizer reports), but `devflow-implement/SKILL.md` and `devflow-review/SKILL.md` had zero mentions of the file — nothing caught a cycle that skipped it until the Finalizer, the last phase, too late to act on a coverage gap. `devflow-plan`'s Step 8a gains the `(MANDATORY)` label every other artifact-generation step already had (it was the only one without it); the Implementer now updates `Impl File`/`Status` per wave instead of only once at the end; the Reviewer's Cycle Mode gains a "Traceability check" alongside the existing scope-audit hook, running `devflow-ctl traceability check` (Wave 16) and treating an uncovered row as WARN/BLOCK depending on whether it maps to a DoD criterion. (F60)

## [4.8.0] — 2026-09-08

> Wave 16 (3 PRs, F57–F59) — the last places where the framework still asked the LLM to do arithmetic or counting over a markdown table instead of verifying it deterministically. Criterion applied: does the check have a single, objectively computable answer? → tool. Does it require judgment? → prose, left untouched.

### ✨ Added

- **`devflow-ctl metrics aggregate <metrics-file>`** — appends a cycle's row to `docs/devflow/metrics/_aggregate.md` (creating it if missing) and recomputes the 4 Averages rows that have a real column behind them (avg. cycle duration, avg. BLOCKs per cycle, avg. test pass rate, total cycles). "Most frequent BLOCK category" and "Phase with most retries" have no structured column to derive from — left as an explicit manual entry instead of silently faked. `devflow-finalize` and the `feature`/`bug-fix`/`refactor` standalone agents now invoke it instead of describing manual recalculation. (F57)
- **`devflow-ctl traceability check <file>`** — counts covered vs. total requirements per `Source` and overall from a `traceability.md` matrix, exits 1 with the list of uncovered requirement IDs when coverage is <100%. The lifecycle's Finalizer gate, the Reviewer's validation step, and the metrics Generation Rules now run this instead of eyeballing the table. (F58)
- **`devflow-ctl artifacts check plan <path> --spec <spec-path>`** (new optional flag, backward compatible when omitted) — if the spec's `## Concurrency Strategy` declares a real invariant (not "N/A"), requires the plan to contain concurrency-test vocabulary (concurrent, simultaneous, race condition, thread, `Promise.all`, `asyncio.gather`, etc.). A presence check, not a correctness judgment — the same class of gap `scan_secrets` catches for committed secrets. `devflow-plan` runs it on its own output before saving the plan as final, so the Planner fixes a missing concurrency task immediately instead of the Finalizer discovering it in Phase 8. (F59)

### 🐛 Fixed

- Three real bugs found while building `metrics aggregate`: a bare (non `-E`/`-P`) `grep '\|'` where GNU grep's BRE treats `\|` as alternation instead of a literal pipe, matching the entire file instead of nothing; a row-insertion bug that silently discarded every row after the first because appending with `>>` landed new rows after an already-existing `## Averages` section; and several new `grep | grep` pipelines with no `|| true` under this script's `set -euo pipefail`, aborting silently on a first-grep miss (same failure class fixed for `backlog`/`knowledge` in earlier waves). Also fixed a locale bug where `awk`'s `printf "%.1f"` produced a comma decimal separator under a non-C `LC_NUMERIC`.

## [4.7.0] — 2026-09-08

> Wave 15 (9 PRs, F47–F56) — findings from validating the 4.6.0 framework end-to-end against two real `/devflow` cycles (Node/TypeScript+Express and Python/FastAPI) on a concurrency-sensitive ticket-sales feature: universal dependency auditing, deterministic rigor for business-critical concurrency, business-event logging, a DRY policy for the standards themselves, and two new standards — Design Principles and Event-Driven Architecture (with CQRS).

### ✨ Added

- **`devflow-ctl scan sca` is language-agnostic** — rewritten from npm-only to 8 independent, best-effort ecosystem detectors (Node via npm/pnpm/yarn, Python via pip-audit, Rust via cargo-audit, Ruby via bundler-audit, Go via govulncheck, PHP via the built-in `composer audit`, .NET via `dotnet list package --vulnerable`, Java with an honest "no zero-config tool" note). Every detected manifest runs — a monorepo with a Node frontend and a Python backend gets both audited. (F47)
- **Explicit Concurrency Strategy in the spec** — `spec-template.md` gains a `## Concurrency Strategy` section, conditional on `concurrency.md` applying: the mechanism chosen (lock/conditional-update/queue/actor), why, and the failure mode if violated. Mandatory-when-applicable in the Architect's exploration guide. (F49)
- **Empirical evidence required for critical concurrency invariants** — `concurrency.md` §2 now requires a real concurrency test (not a sequential unit test) for business-critical atomicity fixes (inventory, balance, unique allocation). `devflow-plan` schedules it as its own task when the spec declares a real invariant. `testing.md` recognizes concurrency/load tests as a category orthogonal to the unit/integration/E2E pyramid. (F48, F51)
- **Business/Audit Event Logging** (`logging.md` §5) — distinguishes business/audit events (what happened, to whom, when — for traceability and compliance) from technical/diagnostic logs. Requires logging successes as well as failures, independent of the general log verbosity level. (F52)
- **A DRY policy for the standards themselves** (`shared/standards-dry-policy.md`) — one canonical owner per topic, everyone else cross-references. Documents the 4 existing resolved overlaps as precedent. New `validate-framework.sh` §14 flags any two standards sharing a near-identical prose line, excluding the intentionally-shared Limited Scope closing block. (F53)
- **`design-principles.md`** (new, 15th standard) — DRY, YAGNI, Separation of Concerns, and Technology Agnosticism. Unlike domain-specific standards, unconditional: applies to every cycle regardless of stack. Linked from every agent that writes or reviews production code. (F54)
- **`event-driven-architecture.md`** (new, 16th standard) — producer/consumer contracts, delivery guarantees (at-least-once by default, cross-linking `concurrency.md` §5's idempotency mechanism), schema versioning, ordering, dead-letter queues, Event Sourcing vs. simple notification, and CQRS (§7, with an explicit warning against adopting it as a default "best practice" with no measured symptom driving it). Conditional on the project using events/queues/streams. (F56)

### 🔄 Changed

- **Dependency audit unified on `devflow-ctl scan sca`** — `devflow-finalize` and the lifecycle's Finalizer entry condition previously invoked `{Audit Command}` directly (e.g. `npm audit`), uncorrelated with the Validation Gate's own `scan sca`. Both gates now share one deterministic, language-agnostic source; the final summary gains an explicit "Dependency audit" line so a finding is never silently lost. (F50)

### 🐛 Fixed

- Two `grep -c` double-zero bugs (`cmd_knowledge`, and a `set -e`/`pipefail` trap in `validate-framework.sh`'s new checks) found while building this wave's tooling — same class of bug as Wave 12/14, same fix (`|| true` instead of `|| echo 0`, or wrapping a pipeline assignment).
- `devflow-migrate` and `devflow-contract` generated real production files (migrations, contract tests) with no `scope check`/`scope add` gate at all — found while validating concurrency rigor; fixed with the same pattern `bug-fix`/`refactor` already use.

**Validation method:** two full, real `/devflow` cycles (Brainstorm→Architect→Plan→Confirmation Gate→Implement TDD→Review→Finalize) run against a "sell event tickets without overselling under concurrent purchases" request, given in natural language with no technical specification, on independent Node/TS and Python/FastAPI sandboxes — followed by an independent external audit of the generated code and an empirical concurrency stress test in each. Both cycles produced a correct, verified fix; this wave closes the gaps between "the LLM got it right" and "the framework required it."

## [4.6.0] — 2026-09-07

> Five-wave hardening pass (Waves 10–14, 39 PRs) closing the 46 findings (F01–F46) from the main-branch audit: standalone-agent session enforcement, deterministic CLI fixes, a three-zone scope model with a deferred backlog, standards structural integrity and OWASP 2021 coverage, and new framework self-validation checks that keep all of it from regressing.

### ✨ Added

- **Standalone execution canonical pattern** (`shared/standalone-execution.md`) — the single source of truth for Session Opening, Mode Selection, Approval Gate, Branch Policy, Rollback Checkpoint, Iteration Limits, Lint Gate, Verification, Canonical Closing Order, and Knowledge Base Write-Back, referenced by all 10 standalone agents instead of duplicated per-skill prose. (F02–F12)
- **Full session enforcement for all 10 standalone agents** — `devflow-ctl init`/`lock check`/`scope check`/metrics now apply uniformly; the 7 agents that had none (`perf`, `migrate`, `contract`, `docs`, `templates`, `tutorial`, `reverse`) are brought to parity. (F12)
- **Three-zone scope model** (`rules.md` → Scope-Locking — Three Zones) — Core / Impact Zone / Outside replaces the old binary scope-lock. `devflow-ctl scope impact/justify/audit` implement language-agnostic dependent/dependency discovery, a closed list of 6 coherence reasons for editing the Impact Zone, and an audit of undeclared edits. Wired through the Architect, Planner, Implementer, Verifier, and Reviewer. (F39–F42)
- **Deferred backlog** (`docs/devflow/backlog/deferred.md`, `devflow-ctl backlog add/list`) — a persistent, severity-graded (🔴 BLOCK / 🟠 INCOMPLETE / 🟢 INFO) record of scope-adjacent findings that fell outside the Core or Impact Zone, read by the Brainstormer and Architect at the start of a cycle touching the same area. (F43–F45)
- **Rigor classification for standalone flows** — every standalone agent now classifies and sets its own rigor level (`light`/`standard`/`deep`/`maximum`) at Step 0, using the Planner's criterion, driving rigor-aware verifier/supervisor thresholds. (F19)
- **`accessibility.md` and `git-conventions.md` reach full standard parity** — a Code Review Checklist section added to all 14 standards (5 were missing one), `git-conventions.md` gains a Limited Scope section and its own Code Review Checklist wiring into `standards-quick-card.md`, `critical-friend.md`, and the 6 agents that commit. (F13, F15)
- **`testing.md` gains "The TDD Cycle (Red → Green → Refactor)"** — defines a valid Red (fails for the right reason), a minimal Green, when to refactor, and the never-commit-without-confirmed-PASS rule; `tdd-procedure.md` now references it as the standard it executes. (F34)
- **OWASP Top 10 (2021) coverage** — `security.md` gains CSRF, insecure deserialization, mass assignment, and Insecure Design (A04); `devflow-reverse`'s vulnerability taxonomy updated from the 2017 list to A01–A10. (F18)
- **Bidirectional standards cross-links** — security.md ↔ error-handling.md, dependencies.md ↔ security.md, performance.md ↔ concurrency.md, clean-architecture.md ↔ testing.md each declare one canonical owner instead of duplicating overlapping rules under different section numbers. (F17)
- **Three new framework self-validation checks** (`scripts/validate-framework.sh`) — §11 skill ↔ prompt parity, §12 standards integrity (no orphans, no duplicate numbering, mandatory sections, a lightweight citation-vs-content semantic check), §13 the standalone enforcement matrix (init/lock/scope/approval-gate/closing-order per agent). Each was verified to fail on the pre-Wave-10 tree and pass on the fixed one. (F20, F21)
- **`devflow-reverse.prompt.md`** — the one skill that had no mirror `.github/prompts/` entry; all 18 skills now have 18 matching prompts. (F20)
- **29 new bats cases** (71 → 100) closing coverage gaps in `lock`, `config`, `checkpoint`, `knowledge`, `sessions`, `status`, `phase`, and multi-session disambiguation. (F03, F22)

### 🔄 Changed

- **Session closing order** (F01) — `devflow-feature`, `devflow-bug-fix`, `devflow-refactor` no longer release the lock and delete session memory *before* invoking the Reviewer and recording metrics; `devflow-finalize` now archives `autonomous-log.md`/`send-to-user.md` (if present) and deletes the whole session directory instead of a hand-picked file list, so nothing is silently orphaned. (F01, F37)
- **`devflow-ctl` session resolution** — `lock check` on an empty repo exits 0 instead of 2; `resolve_session` auto-resolves to the single actively-locked session among 2+ candidates instead of always requiring `--slug`. (F02, F03)
- **`devflow-ctl` scope glob matching is segment-aware** — `*` no longer crosses `/`, making the exact-glob semantics the Impact Zone model depends on. (F06)
- **Implementer and Planner reach all 14 standards** via the same "scan first, load on demand" policy the standalone agents already used, instead of a fixed 6–7 standard list. (F07, F29)
- **`devflow-ctl clean`** respects a stale-lock grace period for unlocked sessions and never removes a session marked `cancelled` without `--force`. (F27)
- **`devflow-ctl artifacts check`** gains 8 standalone report types (feature, bugfix, refactor, perf, migration, contract, docs, reverse). (F28)
- **Deterministic iteration counting** everywhere — every "max N retries/attempts" in prose replaced with `devflow-ctl iterate {loop}`, so a fix loop and an escalation never double-count against two different limits. (F10)

### 🐛 Fixed

- **`security.md`'s duplicate `## 10.`** section (Severity Classification and Limited Scope both numbered 10) — the framework's most-cited standard had every `§10` citation ambiguous; renumbered to §11. (F14)
- **4+1 stale section citations** in `performance.md` and `ui-design.md` pointing at content that had moved during earlier restructuring. (F16)
- **`rest-api.md`'s response-envelope vs. RFC 9457 contradiction** — added an explicit precedence note; unified the "2–3 levels" / ">3 levels" nested-path threshold. (F25)
- **`accessibility.md`/`ui-design.md`'s conflated touch-target thresholds** — split the WCAG 2.2 AA floor (24×24, required) from the AAA recommendation (44×44) into two distinct severities. (F26)
- **`editor-profiles/vscode.yaml`** — `vision: false` → `true` (GitHub Copilot Chat in VS Code accepts image attachments; the Reviewer's visual-diff step was being skipped needlessly). (F32)
- **`cmd_sessions`** — `rigor` was assigned without being declared `local`, leaking it as an implicit global. (F33)
- **Two `grep -c` double-zero bugs** (`cmd_backlog`, `cmd_knowledge`) — `grep -c` prints `0` on zero matches while still exiting 1, so a `|| echo 0` fallback appended a *second* `0`; fixed with `|| true` and an explicit default. (F44, F22)
- **`devflow-migrate` and `devflow-contract`** generated real production files (migrations, contract tests) with no `scope check`/`scope add` gate at all — found while writing the new §13 check; fixed with the same pattern `bug-fix`/`refactor` already use.
- **Two `set -e`/`pipefail` traps** in `scripts/validate-framework.sh` itself — pipeline assignments aborted the whole script whenever an inner `grep` found nothing, since `pipefail` propagates that as the assignment's exit status.
- **`devflow/SKILL.md`'s Confirmation Gate** duplicated in `lifecycle.md` with a different, out-of-sync option set; and rule 13 asserted a flat "max 3 iterations" contradicting the actual per-loop table (2 for two of the four loops). Both now reference the single source of truth instead of duplicating it. (F35, F36)

**Closing note:** applying the Wave 14 checks to the pre-Wave-10 tree (`72f5668`) reproduces well over 20 of the 46 catalogued findings; applying them to this release returns 0 errors and 0 warnings.

## [4.5.0] — 2026-08-24

> Feature Agent hardening — execution modes with verified TDD outcomes, rollback checkpoints, plan preservation as an audit artifact, deterministic iteration limits, lint/typecheck gating, CI mode, knowledge-base write-back, and explicit branch/verifier policies.

### ✨ Added

- **Execution modes for the Feature Agent** (`devflow-feature/SKILL.md`) — the same Pair/Standard/CI mode system as the lifecycle, selected at the approval gate and recorded via `devflow-ctl config set pair_mode`. TDD outcomes are now verified per mode: Red MUST be confirmed FAILING and Green PASSING before any commit (auto-run in Standard/CI; user-pasted output in Pair). A Green phase without confirmed passing tests can no longer be committed.
- **Rollback checkpoint** (`devflow-feature/SKILL.md`) — Step 5 records a `pre-feature-impl` SHA via `devflow-ctl checkpoint` before the first task (Standard/CI auto-run; Pair asks the user) and offers a documented `git reset` command if implementation is abandoned. The agent never executes `git reset` itself.
- **Lint/typecheck gate** (`devflow-feature/SKILL.md`) — Step 6 runs the project's Lint Command (plus typecheck where defined) on changed files before self-review or verifier dispatch: auto-run in Standard/CI, user-pasted output in Pair.
- **CI mode handling** (`devflow-feature/SKILL.md`) — `CI=true` skips clarifying questions (assumptions recorded in `context.md`), auto-approves the plan gate, and fail-fasts via `--max 1` on every iterate loop.
- **Knowledge-base write-back** (`devflow-feature/SKILL.md`) — Step 10 appends patterns and anti-patterns (from self-review and Reviewer findings) to By Topic + Cycle History in `learnings.md`, following the Finalizer's deduplication rule. Metrics now record a real Test Pass % in Standard/CI instead of always `—`.
- **Explicit branch policy** (`devflow-feature/SKILL.md`) — a `feat/{slug}` branch is always created before implementation (auto-executed in Standard/CI, user-confirmed in Pair), matching lifecycle Standard Mode.

### 🔄 Changed

- **Approved plan is preserved as an audit artifact** (`devflow-feature/SKILL.md`, `plan-template.md`) — the plan is saved to `YYYY-MM-DD-{slug}-feature-plan.md` and the final report is created at the canonical `YYYY-MM-DD-{slug}-feature.md` path instead of overwriting the plan. The record of exactly what the user approved is no longer destroyed.
- **Deterministic iteration limits** (`devflow-feature/SKILL.md`) — Green-phase fix attempts use the `implement_debug` loop counter; self-review and Reviewer fix loops use `implement_review`. Exit 1 escalates to the user instead of looping (replaces hardcoded "2 iterations" prose).
- **Verifier dispatch threshold refined** (`devflow-feature/SKILL.md`) — the fresh-context verifier runs for any non-trivial feature (2+ tasks OR >3 files affected) instead of only 3+ tasks, with documented rationale.
- **Completion protocol only after review** (`devflow-feature/SKILL.md`) — Step 7 reports "implementation finished — pending Reviewer approval" and the completion block (now including the Reviewer verdict) is emitted only after the review concludes.
- **Test Execution Policy clarified** (`shared/rules.md`, `CONTRIBUTING.md`) — standalone agents follow the same mode system as lifecycle agents: Pair style by default; test/lint auto-execution only under CI mode or explicitly user-approved Standard mode.

### 🐛 Fixed

- **Questions template contradiction** (`devflow-feature/questions-template.md`) — the template claimed questions are ALWAYS mandatory, contradicting SKILL.md Step 1's infer-first policy. Now aligned: ask only what is missing or ambiguous.

## [4.4.0] — 2026-06-25

> Deterministic security & framework hardening — vulnerability scanning wired into the lifecycle, a self-verifying remediation loop, install/session diagnostics, an eval harness to measure the framework, and CI plus behavioral test suites for the enforcement engine.

### ✨ Added

- **`devflow-ctl scan [secrets|sca|sast|all]`** — deterministic security scanning. Vulnerability detection moves from "the LLM judges" to "a tool verifies" (exit 1 on findings): **secrets** (gitleaks + a zero-dependency built-in detector for AWS keys, private-key blocks, GitHub/Slack/Google tokens, hardcoded secret assignments), **SCA** (`npm audit` for known dependency CVEs), and **SAST** (semgrep for dangerous code patterns). Each degrades gracefully when its tool is absent — never breaks the cycle.
- **`devflow-ctl doctor`** — one command to diagnose "why isn't this working?": environment marker, required tooling, scanner coverage, and every session's integrity (valid frontmatter, required keys, stale locks) with an actionable fix per problem. Exit 1 on hard failures.
- **Eval harness** (`eval/`) — golden-task scoring engine (`devflow-eval`) that measures the framework against a Definition of Done expressed as weighted, executable checks. **Outcome and process subscores are scored separately**, so pass/fail is judged on the deliverable, never on documentation produced. Ships with seed golden tasks and a README documenting the `/devflow`-vs-bare-prompt measurement loop.
- **Behavioral test suites** (`tests/*.bats`) — bats coverage of the `devflow-ctl` state machine (gates, scope, iteration limits, slug validation, capabilities, scan, doctor) and the eval scoring engine.
- **Continuous integration** (`.github/workflows/ci.yml`) — runs `npm run validate` and the bats suites on every push to `main` and every PR.

### 🔄 Changed

- **Validation Gate (Phase 2) and Reviewer (Phase 6) run `devflow-ctl scan all`** — deterministic findings (committed secrets, dependency CVEs, dangerous code) are folded in as 🔴 BLOCK, not LLM opinion. The scanner *finds*; the LLM *explains and fixes*.
- **Security-TDD remediation loop** — a deterministic-scan BLOCK is cleared only when a re-run of `devflow-ctl scan` exits 0. The Implementer follows Red (failing test/repro) → fix → re-scan (the verification oracle) → record the anti-pattern; committed secrets must be rotated, not just removed.

### 🔒 Security

- **Slug input validation** (`devflow-ctl`) — explicitly supplied `--slug` values are validated at the input boundary, rejecting `/`, `..`, and shell metacharacters (path-traversal class).

### 🐛 Fixed

- **`devflow-ctl capabilities`** — trimmed a leading space that rendered a double space in the print output (e.g. `subagents:  true`).

## [4.3.0] — 2026-06-22

> Wave 9 context optimization & framework maturity — codebase index, standards digests as gate, rigor-controlled verification layers, clean command, and KB management commands.

### ✨ Added

- **`devflow-ctl clean` command** — removes stale sessions (unlocked, or locked for >30 minutes). Use `--force` to remove all sessions.
- **`devflow-ctl knowledge add <file>` command** — appends a knowledge base entry from a file to `learnings.md`. Creates the KB with header structure if it doesn't exist.
- **Rigor → verification layers** (`shared/adaptive-skills.md`) — the rigor level now controls which verification layers run. `light`: Reviewer only. `standard`: skip unless 5+/3+ tasks. `deep`: all 3 layers. `maximum`: all 3 + visual diff + conservative escalation. Implementer skip criteria updated to respect rigor level.

### 🔄 Changed

- **Codebase index optimization** (`devflow-architect/SKILL.md`) — when `docs/devflow/templates/project-architecture.md` exists, the Architect reads it FIRST and only dispatches exploration subagents for stale/missing axes. Can reduce exploration from 4 subagents to 1-2, saving ~10-20K tokens.
- **Standards digests as gate** (`devflow-review/SKILL.md`) — review subagents load the Quick Card (~50 lines) first, only load full standards (~200-500 lines) if a red flag matches. Saves ~60-80% of standards loading cost when no red flags are present.

## [4.2.0] — 2026-06-22

> Wave 9 quick wins — complete standalone agent parity, KB By Topic fix, sessions command, PR description generation, and Refactorer verifier dispatch.

### ✨ Added

- **`devflow-ctl sessions` command** — lists all active DevFlow sessions with slug, phase, mode, rigor, and lock state.
- **PR description generation** (`devflow-finalize/SKILL.md`) — the Finalizer generates a ready-to-use PR description from cycle artifacts.

### 🔄 Changed

- **Standalone agent parity: complete KB reads + env probe** (`devflow-perf`, `devflow-migrate`, `devflow-contract`, `devflow-reverse`) — all 13 mid-cycle agents now read the knowledge base and run the environment probe.
- **Finalizer: writes to KB By Topic** (`devflow-finalize/SKILL.md`) — appends learnings to both By Topic and Cycle History with deduplication rule.
- **Refactorer: verifier subagent dispatch** (`devflow-refactor/SKILL.md`) — dispatches verifier when `subagents: yes` AND 3+ files, checks behavior preservation. Falls back to inline self-review otherwise.

## [4.1.1] — 2026-06-22

> Standalone agent parity patch — closes gaps between standalone agents (Feature, Bug-Fix, Refactor) and lifecycle agents. Knowledge base reads, environment probe, verifier dispatch, and plan digest now apply to standalone agents.

### 🔄 Changed

- **Standalone agent parity: knowledge base reads** (`devflow-feature`, `devflow-bug-fix`, `devflow-refactor`) — the three standalone agents now read the knowledge base at Step 2, reading the **By Topic** section relevant to their task. All 9 mid-cycle agents now benefit from accumulated patterns and anti-patterns.
- **Standalone agent parity: environment capability probe** (`devflow-feature`, `devflow-bug-fix`, `devflow-refactor`) — the three standalone agents now run `devflow-ctl capabilities` at Step 2 and record results in `context.md`. Enables verifier dispatch (Feature), screenshot analysis (Bug-Fix), and visual diff (Reviewer Standalone Mode) when the environment supports it.
- **Feature Agent: verifier subagent dispatch** (`devflow-feature/SKILL.md`) — Step 6 renamed from "Critical Self-Review" to "Verification". Dispatches a fresh-context verifier subagent when `subagents: yes` AND 3+ tasks. Falls back to inline self-review otherwise.
- **Feature Agent: plan digest** (`devflow-feature/plan-template.md`) — feature plan template now includes a Plan Digest section (5-10 lines) at the top.

## [4.1.0] — 2026-06-22

> Multi-agent management & context optimization minor — Wave 8 of the improvement roadmap. Six features that improve how DevFlow manages multiple agents and saves context: a per-wave task supervisor for parallel task subagents, artifact digests for faster reads, incremental context loading, plan section scoping, knowledge base by topic, and explicit subagent context isolation.

### ✨ Added

- **Task Supervisor** (`shared/task-supervisor.md`) — new shared file documenting the per-wave supervisor pattern for the Implementer's parallel task subagents. When the Implementer dispatches a wave of 2+ task subagents, a lightweight supervisor with fresh context verifies each subagent's output against the plan **before** the Implementer commits. Three verification axes per task: plan compliance (acceptance criteria met?), scope compliance (`devflow-ctl scope check`), obvious issues (syntax, broken imports). Plus a cross-task consistency check that verifies interfaces match across tasks in the same wave (function signatures, type exports, API contracts, import resolution). The supervisor catches deviations early when fixes are cheap — before the code is committed and before downstream waves build on top of it. Skip criteria: waves of 1 task, plans of 1-2 tasks total, or Stack Mode = yes. Sequential fallback: inline self-checks with deliberate context reset. Three verification layers now exist (complementary, not redundant): Task Supervisor = per-wave, Verifier = post-waves, Reviewer = Phase 6.
- **Artifact digests** (`spec-template.md`, `plan-template.md`) — the spec and plan each now include a **Digest** section (10-20 lines) at the top: a structured summary (components, data flow, key decisions, risk, test strategy for specs; tasks, files, dependencies, risk areas, test strategy for plans). Downstream agents read the digest first — if it answers their questions, they skip reading the full artifact. If it raises questions, they read the specific full section. This saves ~60-80% of spec/plan read cost (~5-10K per Reviewer invocation, ~3-5K per Implementer invocation). The Architect SKILL.md and Planner SKILL.md updated to require the digest. `artifact-checklist.md` updated to validate the digest's presence. `devflow-ctl artifacts check` now requires the Digest section in both specs and plans.
- **Incremental context loading** (`rules.md`) — each agent now reads only the sections of `context.md` it needs, not the entire file. A section-to-agent mapping table is documented in `rules.md` → General (e.g., Architect reads Goal + Constraints + Stack Profile; Reviewer reads DoD + Stack Profile + Validator Findings; Debugger reads Stack Profile + Knowledge Base). This avoids loading ~200 lines of session memory when only ~30-50 lines are relevant, saving ~4-8K tokens per cycle across all agents. The list is a default, not a constraint — agents can still read additional sections when needed.

### 🔄 Changed

- **Subagent context isolation** (`shared/parallel-subagents.md`) — the subagent brief format now has explicit **READ** and **DO NOT READ** fields instead of a single Context field. The READ field lists exact file paths and plan sections the subagent should load. The DO NOT READ field lists what the subagent should NOT load (other tasks' sections, unrelated code, full plan when only a section is needed, standards not relevant to this subtask). This prevents over-exploration and token waste — subagents stay within their declared context. The context isolation principle is documented: each subagent loads only what it needs, the brief is the contract.
- **Implementer: plan section scoping** (`devflow-implement/SKILL.md`) — Step 1 now instructs the Implementer to read the plan's File Map and task list overview once at the start, then read only the specific task's work packet section during execution (not the entire plan repeatedly). For a 5-task plan, this avoids loading N × (full plan ~300 lines) and instead loads N × (work packet ~30 lines) — saving ~5-10K tokens per Implementer phase.
- **Knowledge base restructuring by topic** (`docs/devflow/knowledge-base/learnings.md`) — the knowledge base now has two sections: **By Topic** (patterns and anti-patterns grouped by topic — testing, security, architecture, performance, stack-specific) and **Cycle History** (chronological log). Agents read the By Topic section first — finding their topic and loading only that section (~10-20 lines) instead of the entire file (~50-100 lines). This saves ~1-2K tokens per agent × 7 agents = ~7-14K per cycle. The Finalizer adds new learnings to both sections (By Topic for discoverability, Cycle History for traceability).

## [4.0.1] — 2026-06-22

> Docs patch — update ARCHITECTURE.md, README.md, and improvement-roadmap.md to reflect all features shipped in Waves 5-7 (releases 3.2.0, 3.3.0, 4.0.0). No framework changes.

### 📝 Changed

- **ARCHITECTURE.md** — directory structure updated with all 7 shared pattern files, 5 editor profiles, permissions directory. Agent responsibilities updated: parallel exploration (Architect), work packet format + adaptive rigor (Planner), parallel tasks + pre-review verifier (Implementer), parallel multi-dimension review + visual diff (Reviewer), screenshot analysis (Debugger). `devflow-ctl` command table added with `capabilities` and `knowledge` commands. Memory system updated with `autonomous-log.md`, `send-to-user.md`, knowledge base, validation-report, traceability, metrics. New sections: Implementation Modes (Standard/Pair/CI/Autonomous), Environment Capability Probe, Parallelism, Adaptive Rigor, Vision Verification.
- **README.md** — header updated to multi-editor (VS Code, Claude Code, opencode, Antigravity, headless). "What's New in 4.0.0" section added. Interactive Editor Selection shows all 5 editors. Key Features split into Core Lifecycle (19 features) and Mythos-Class Features (9 features). "What Gets Installed" updated with per-editor locations and shared pattern files. Privacy and Troubleshooting sections made editor-agnostic.
- **improvement-roadmap.md** — Wave 5 (Foundation Mythos, PRs #67-#72, release 3.2.0), Wave 6 (Paralelismo + verificación, PRs #73-#78, release 3.3.0), Wave 7 (Autonomía + vision + probe, PRs #79-#84, release 4.0.0) added. Mythos-class roadmap marked as complete.

## [4.0.0] — 2026-06-22

> Mythos-class major — Wave 7 of the Mythos-class improvement roadmap. Five features that complete DevFlow's transformation into a framework that extracts maximum potential from any AI: environment capability probe (detect what the editor supports, degrade gracefully), autonomous mode (non-presential long-duration cycles), vision verification (mockup↔UI visual diff), adaptive skills (prescriptiveness scales with rigor), and knowledge base bootstrap (extract learnings from history). All features are framework-orchestrated and model-agnostic — DevFlow detects environment capabilities, never models.

### ✨ Added

- **Environment capability probe** (`shared/environment-probe.md`) — new shared file documenting the framework's mechanism for detecting what primitives the environment (editor + tools) supports. DevFlow does NOT detect or route models — it detects *environment* capabilities. Four primitives: **subagents** (parallel dispatch), **vision** (image reading for visual verification), **terminal** (bash execution for Standard/CI/Autonomous modes), **filesystem** (persistent storage — hard prerequisite). Each editor profile now declares a `capabilities:` section. `install.sh` writes a `.devflow-environment` marker file to the shared directory at install time. `devflow-ctl capabilities` (new command) reads the marker at runtime; `devflow-ctl capabilities get <key>` reads a specific primitive. The Orchestrator runs the probe at Step 0 and records results in `context.md` → `## Environment Capabilities`. All agents that use environment-dependent features (parallel-subagents.md, verifier-subagent.md) check the probe results before using them. Graceful degradation: no subagents → sequential fallback; no vision → code-only review; no terminal → Pair mode forced; no filesystem → hard stop. `memory-conventions.md` updated with the new `## Environment Capabilities` section format. `validate-framework.sh` validates the `capabilities:` section in all editor profiles.
- **Autonomous mode** (`shared/autonomous-mode.md`) — new shared file documenting the non-presential long-duration execution mode. Activated by `DEVFLOW_AUTONOMOUS=true` (requires `terminal: yes` from the environment probe). The user initiates the cycle and leaves; the framework manages it to completion (or to a genuine human-required BLOCK). Key behaviors: auto-approve Confirmation Gate and spec (like CI) but with **normal iteration limits** (not fail-fast); async checkpoints written to `docs/devflow/session/{slug}/autonomous-log.md` after each phase (append-only, grounded in persisted state); `send-to-user.md` mechanism for genuine BLOCKs that require human input (not test failures — those are handled by iterations); resume capability via `devflow-ctl status` — the Orchestrator resumes from the last incomplete phase. Differences from CI mode (fail-fast, 1 iteration) and Standard mode (user present) are documented. `rules.md` updated with the Autonomous Mode section under Implementation Modes. The Orchestrator Step 0 detects autonomous mode, auto-resumes existing sessions, and initializes the autonomous log. The Confirmation Gate auto-approves in autonomous mode. The Finalizer writes a "deliverable-ready" message to `send-to-user.md`. Debugger escalation writes to `send-to-user.md` and pauses. `memory-conventions.md` updated with `autonomous-log.md` and `send-to-user.md` in the session files table.
- **Vision verification** (`shared/vision-verification.md`) — new shared file documenting the framework's vision-based verification pattern. When the environment supports vision (`vision: yes` from the environment probe), the Reviewer adds a **visual diff** sub-step for UI features: locates the approved mockup, captures a screenshot of the implemented UI, compares them using vision tools, and reports discrepancies (layout, color, typography, component structure, responsive behavior) with standard severity (BLOCK for significant deviations, WARN for minor, INFO for observations). The Debugger can accept screenshots of error states (broken UI, crash screens, console errors with visual context) and analyze them with vision tools as supplementary context for root cause analysis. The Architect can read existing architecture diagrams (component, data flow, deployment) with vision tools as supplementary context for codebase exploration. Fallback: when `vision: no` or `unknown`, the review is code-only (design tokens, accessibility attributes, layout code structure — but no rendered-output comparison); the Debugger relies on logs, stack traces, and code inspection; the Architect extracts architecture from code only. `rules.md` updated with the Vision Verification section. The Reviewer SKILL.md adds the visual diff sub-step after synthesis (conditional on `vision: yes` AND feature has UI). The Debugger SKILL.md adds screenshot analysis at Step 1 (conditional on `vision: yes` AND screenshot provided).
- **Adaptive skills** (`shared/adaptive-skills.md`) — new shared file documenting how skill prescriptiveness adapts to the rigor level (from W5-4). At `light`/`standard` rigor, the agent treats numbered steps as objectives + checkpoints and navigates autonomously — micro-steps are guides, not mandates. At `deep`/`maximum` rigor, the agent follows each step literally, flags deviations, and applies extra verification. This is a **framework-level** adjustment — the framework changes its own scaffolding, not the model's behavior. Non-negotiable invariants (TDD, scope-lock, gates, artifact validation, progress grounding) are always enforced regardless of rigor level — they are the floor, not the ceiling. The pattern avoids creating separate "slim" skill files (which would double maintenance) — instead, one SKILL.md serves all rigor levels, and the agent reads it differently based on the rigor level. The agent declares its reading mode at the start of its response. The rigor → prescriptiveness mapping, what changes with rigor (micro-step adherence, autonomy, checkpoint frequency), what does NOT change (invariants), when to use each rigor level (trivial→light, routine→standard, complex→deep, frontier→maximum), and relationship to other Wave 7 features are documented. `rules.md` updated with the Adaptive Skills section.
- **Knowledge base bootstrap from history** (`devflow-templates/SKILL.md`) — the Template Agent now supports a `bootstrap-knowledge` argument that retroactively populates the knowledge base (`docs/devflow/knowledge-base/learnings.md`) by analyzing historical DevFlow artifacts. The procedure scans specs (architecture decisions, design patterns), reviews (recurring BLOCK/WARN findings → anti-patterns, clean passes → patterns that work), debug-logs (root causes, debugging patterns), summaries (key outcomes), validations (risks that materialized), and metrics (quality trends). Extracted learnings are deduplicated, consolidated by theme, prioritized by frequency, and merged (not overwritten) into `learnings.md` under a `### Bootstrap — {date}` section. The knowledge base is then immediately usable by all agents (Brainstormer, Architect, Planner, Implementer, Reviewer, Debugger) in future cycles. The `devflow-templates` argument-hint and description updated to mention `bootstrap-knowledge`. `devflow-ctl knowledge list` (new command) prints the entry count and headings from `learnings.md`, and suggests running `bootstrap-knowledge` if the file is empty or missing.

## [3.3.0] — 2026-06-22

> Parallelism minor — Wave 6 of the Mythos-class improvement roadmap. Five features that introduce framework-orchestrated parallelism to DevFlow: a canonical parallel-subagent pattern, a fresh-context verifier subagent, and parallel dispatch in the Architect, Reviewer, and Implementer. All parallel patterns include automatic sequential fallback — the framework never breaks when the editor doesn't support parallel subagent invocation.

### ✨ Added

- **Parallel subagents canonical pattern** (`shared/parallel-subagents.md`) — new shared file documenting the framework-orchestrated pattern for dispatching parallel subagents. Covers: when to parallelize (independent, bounded, synthesizable subtasks), when NOT to (dependencies, trivial, shared mutable state), the subagent brief format (Goal/Context/Constraints/Output), synthesis as the orchestrating agent's responsibility, automatic sequential fallback when the editor doesn't support parallel invocation, context freshness for verification, and anti-patterns. Referenced from `rules.md` so all agents know the pattern exists.
- **Verifier subagent canonical pattern** (`shared/verifier-subagent.md`) — new shared file documenting the fresh-context verification pass that runs between implementation and review. The verifier catches low-hanging fruit (missing files, scope drift, plan deviations, obvious static issues) so the Reviewer can spend its budget on deeper analysis. Covers: when to dispatch (3+ tasks, >2 files, dependencies, deviations) and when to skip (trivial implementations), the verifier brief format (fresh context — no inherited Implementer reasoning), four verification axes (structural completeness, scope compliance, plan compliance, obvious issues), findings list with verdict (PASS / PASS_WITH_WARNINGS / FAIL) and severity (BLOCK / WARN / INFO), the Implementer's response to findings (fix BLOCKs and re-verify, forward WARN/INFO to Reviewer), sequential fallback (inline verification with deliberate context reset), and anti-patterns (inheriting context, running tests, doing deep quality review). Referenced from `rules.md` and the Implementer SKILL.md.

### 🔄 Changed

- **Architect: parallel codebase exploration** (`devflow-architect/SKILL.md`) — Step 2 now dispatches exploration as **parallel subagents** following the [parallel-subagents.md](./.agents/skills/shared/parallel-subagents.md) canonical pattern. When full exploration is needed (no AGENTS.md), 4 subagents run concurrently: **A — Structure & Patterns** (sub-steps 1, 2, 5, 6), **B — Tech Stack & Dependencies** (sub-step 4), **C — Test Architecture** (sub-step 8), **D — Reusability & Reference** (sub-steps 3, 7). When AGENTS.md is present, only 2 subagents run (C and D — the axes not covered by AGENTS.md). Each subagent is read-only and returns findings to the Architect, who synthesizes them into `## Architect Findings` and merges Stack Profile fields into `context.md`. The exploration guide remains the reference for what each subagent explores. Sequential fallback is automatic when the editor doesn't support parallel subagent invocation.
- **Implementer: pre-review verification step** (`devflow-implement/SKILL.md`) — the Implementer procedure now has a **Step 5 — Pre-Review Verification** between "Update Session Memory" and "Auto-Invoke Reviewer" (which becomes Step 6). When the implementation is non-trivial (3+ tasks, >2 files, inter-task dependencies, or deviations from the plan), the Implementer dispatches a fresh-context verifier subagent following the [verifier-subagent.md](./.agents/skills/shared/verifier-subagent.md) pattern. The verifier's BLOCK findings must be fixed and re-verified before the Reviewer is invoked; WARN/INFO findings are forwarded to the Reviewer via `### Additional Recommendations`. Trivial implementations (1-2 tasks, ≤2 files, no deviations) skip the verifier and go straight to the Reviewer. The Implementer Rules section now references [parallel-subagents.md](./.agents/skills/shared/parallel-subagents.md) and [verifier-subagent.md](./.agents/skills/shared/verifier-subagent.md).
- **Implementer: parallel independent task dispatch** (`devflow-implement/SKILL.md`) — Step 2 now analyzes the plan's tasks for independence and dispatches independent tasks as **parallel subagents** following the [parallel-subagents.md](./.agents/skills/shared/parallel-subagents.md) canonical pattern. Tasks are grouped into **waves**: Wave 1 = tasks with no dependencies and non-overlapping file scopes; Wave N = tasks whose dependencies are in earlier waves. Within a wave, subagents execute Red→Green TDD concurrently (each writing only to its declared files — never parallelize writes to the same file). The Implementer synthesizes after each wave: verifies completion, commits sequentially (never parallelize git), and proceeds to the next wave. Skip criteria (1 task, all tasks share files, linear dependencies, or Stack Mode = yes) fall back to sequential TDD. Parallel execution does NOT skip or reorder plan tasks — it runs independent tasks concurrently while respecting wave ordering. Sequential fallback is automatic when the editor doesn't support parallel subagent invocation.
- **Reviewer: parallel multi-dimension review** (`devflow-review/SKILL.md`) — Step 3 in both Cycle Mode and Standalone Mode now dispatches review as **3 parallel subagents** following the [parallel-subagents.md](./.agents/skills/shared/parallel-subagents.md) canonical pattern: **1 — Security & Safety** (OWASP, input validation, secrets, boundary errors), **2 — Performance & Concurrency** (N+1, hot paths, race conditions), **3 — Architecture, Quality & Plan Compliance** (SOLID, Clean Architecture, test coverage, spec/plan or standalone-artifact compliance, domain-specific UI/API checks). Each subagent loads only its relevant standards and returns findings; the Reviewer synthesizes by deduplicating, prioritizing by severity (BLOCK > WARN > INFO), and determining the verdict. Skip criteria for trivial changes (1-2 mechanical files, no security/performance sensitivity) fall back to inline sequential review. Sequential fallback is automatic when the editor doesn't support parallel subagent invocation.

## [3.2.0] — 2026-06-18

> Foundation minor — Wave 5 of the Mythos-class improvement roadmap. Five model-agnostic features that let the framework extract more potential from any AI: progress honesty rules, reasoning-echo correction, cross-cycle knowledge sharing, adaptive rigor, and work packet format.

### ✨ Added

- **Progress Honesty & Brevity rules** (`rules.md` → new section) — three framework-wide rules that improve output quality for any model: (1) **ground every progress claim in evidence** — audit each claim against a tool result before reporting; never state work is complete unless confirmed; (2) **lead with the outcome** — first sentence answers "what happened," supporting detail comes after; (3) **act when ready** — do not re-derive established facts, re-litigate user decisions, or narrate unpursued options. These patterns eliminate fabricated status reports, reduce latency, and let capable models operate without unnecessary narration.
- **Knowledge base reads for mid-cycle agents** — the knowledge base (`docs/devflow/knowledge-base/learnings.md`) was already written by the Finalizer and read by the Brainstormer and Architect. Now the **Planner** (Step 6), **Implementer** (Step 1), **Reviewer** (Step 1, both Cycle and Standalone mode), and **Debugger** (Step 1) also read it at the start of their procedure. This closes the learning loop: every phase that makes decisions now benefits from accumulated patterns and anti-patterns from previous cycles. The `learnings.md` "How to Use" section was updated to list all seven agents and their read points.
- **Rigor adaptativo** — the framework now adjusts its own rigor based on task complexity. The Planner classifies each feature into one of four levels (`light`, `standard`, `deep`, `maximum`) during Phase 4 and records it via `devflow-ctl config set rigor {level}`. The Orchestrator reads the rigor level at the Confirmation Gate and includes it in the plan summary. The `devflow-ctl` CLI validates the value, prints it in `status`, and initializes it to `standard` on session creation. The `phase-state.md` frontmatter now includes a `rigor` field (documented in `memory-conventions.md`). The plan template includes a `**Rigor:**` header line. This is a framework-level feature — it adjusts the scaffolding DevFlow applies, not a model parameter. Future waves will use the rigor level to control verification intervals, review depth, and checkpoint frequency.

### 🔄 Changed

- **Output format: `### Reasoning` → `### Summary`** (`output-format.md`) — the agent output template previously asked agents to transcribe "why this agent is active, what it's doing, key decisions" in every response. Capable models do their reasoning internally; asking them to transcribe it degrades output quality and, in some models, triggers reasoning-extraction refusals. The section is now `### Summary` with the instruction: "state what you did and why it matters, do not transcribe internal reasoning."
- **Orchestrator rule 5 reframed** (`devflow/SKILL.md`) — "ALWAYS justify decisions — every choice needs reasoning" → "ALWAYS state what and why, not how you thought." Design decisions with rationale still belong in artifacts (specs, plans, reviews); internal reasoning does not belong in chat output.
- **Plan template: work packet format** (`plan-template.md`) — each task in the plan is now structured as a **work packet** with `**Goal**`, `**Context**`, `**Constraints**`, `**Acceptance criteria**`, and `**Deliverables**` sections, replacing the previous "Step 1 / Step 2 / Step N" micro-step format. The implementation code snippets are now under a single `**Implementation guide**` header that the Implementer follows as a guide but may adapt if a justified improvement exists. This lets capable models operate with more autonomy (they receive a structured work packet to fill, not a paste-and-go script) while still providing enough structure for less capable models to follow. The `artifact-checklist.md` Plan Document section was updated to validate the new work packet fields. The Planner SKILL.md rule was reframed from "Every step must include complete, ready-to-paste code snippets" to "Each task is a work packet" with an implementation guide.

## [3.1.0] — 2026-06-18

> Permissions minor — 3-tier permission model (allow/ask/deny) that aligns editor snippets with `rules.md` Standard mode, plus a validation guardrail against destructive patterns in the allow tier.

### ✨ Added

- **3-tier permission model (allow/ask/deny) for editor profiles** — the permission snippets previously only allowlisted read-only utilities (PR #63 / v3.0.2), but `rules.md` Standard mode also auto-executes `git checkout -b`, `git add`, `git commit`, and the project's `{Test Command}` — so the editor re-prompted for actions DevFlow already authorized, breaking the auto-execute contract. The snippets now implement three tiers (documented in the new `editor-profiles/permissions/README.md`, the single source of truth):
  - **Tier A — Allow (auto-approve):** search utils (`grep`, `rg`, `find`, `ls`, `cat`, `head`, `tail`, `wc`, `tree`, `du`, `stat`, `file`, `which`, `pwd`, `diff`, `sort`, `uniq`, `awk`, `sed`, `echo`, `printf`, `test`), file ops (`mkdir`, `touch`, `cp`, `mv`), git non-destructive + Standard-mode (`rev-parse`, `status`, `diff`, `log`, `checkout -b`, `add`, `commit`, `branch`), build/test/lint (`npm run/test/ci`, `npx`, `pnpm`, `yarn`, `python`, `pytest`, `ruff`, `mypy`, `node`, `tsc`, `go test/build/vet`, `cargo test/build/check`, `make`), and `devflow-ctl`.
  - **Tier B — Ask (confirm with user):** `rm`, `rmdir`, `git push`, `git reset --hard`, `git clean`, `git rebase`, `git commit --amend`, `git cherry-pick`, `sudo`, `chmod`, `chown`, `kill`, `pkill`, `killall`, `npm install`, `yarn add`, `pip install`. The user is prompted even in Standard mode.
  - **Tier C — Deny (prohibited by `rules.md`):** `git push --force`, `git push -f`, `git commit --no-verify`. The agent cannot run them; the user still can manually.
  - **Per-editor implementation:** `claude-code.json` uses `permissions.allow[]`/`ask[]`/`deny[]` arrays; `opencode.json` uses a `permission.bash` map with deny patterns listed first for first-match precedence; `vscode.json` carries Tier A in `chat.tools.terminal.autoApprove` (this key has no ask/deny mechanism, so Tier B/C fall through to the editor default prompt).
- **`editor-profiles/permissions/README.md`** — new file, the single source of truth for the 3-tier model, the per-editor mechanism table, precedence rules, and the alignment table mapping each `rules.md` Standard-mode action to its snippet enforcement.
- **Validation guardrail against destructive patterns in the allow tier** — `scripts/validate-framework.sh` (section 9) now fails if a permission snippet places any destructive/sensitive pattern (`rm`, `rmdir`, `git push`, `--force`, `--no-verify`, `--amend`, `sudo`, `chmod`, `chown`, `kill`, `pkill`, `npm install`, `yarn add`, `pip install`) in the Tier A (allow) section. Prevents future regressions where a snippet accidentally auto-approves a destructive command.

### 🔄 Changed

- **Editor profile YAML `permissions:` comments** (`claude-code.yaml`, `opencode.yaml`, `vscode.yaml`) — updated from the v3.0.2 read-only-utilities description to the 3-tier (allow/ask/deny) model summary with a pointer to `permissions/README.md`.

## [3.0.2] — 2026-06-16

> Permissions patch — auto-approval of read-only search utilities per editor profile so agents can read installed framework files without prompts. No behavior change.

### 🔄 Changed

- **Editor permission profiles auto-approve read-only search utilities** — DevFlow agents read installed framework files (`rules.md`, standards, templates under the install dir) and explore the user's codebase using common shell utilities; previously only `devflow-ctl`, `mkdir docs/devflow`, and read-only git were allowlisted, so opencode (and others) prompted on every `cat`/`grep`/`ls`/`find` of a framework file. The `claude-code`, `opencode`, and `vscode` permission snippets now also allow the **read-only search/util set** `grep`, `rg`, `find`, `ls`, `cat`, `head`, `tail`, `wc`, and `cp`; `claude-code` additionally allows `Read($SKILLS_DIR/**)` and `Read(docs/devflow/**)`. Destructive commands (`rm`, `mv`, `sed -i`) are intentionally **not** allowlisted. The Antigravity manual note and the per-profile descriptions were updated to match.

## [3.0.1] — 2026-06-16

> Documentation-only release — refreshes the framework docs to match the current state after the improvement roadmap. No behavior change.

### 📝 Docs

- **Refreshed the framework documentation** to match the current state after the improvement roadmap (a staleness gap exposed by the phase renumbering, #58):
  - **`AGENTS.md`** — agent inventory + folder-structure phase labels to the sequential scheme (Validation Gate 2, Architect 3, Planner 4, …, Finalizer 8); added the missing standalone-agent directories and a Validation Gate row; standards count 7 → 14 (full list); lifecycle 7-phase → 8-phase; documented the `npm run validate` self-check.
  - **`README.md`** — renumbered the "What Is DevFlow?" lifecycle table to the sequential scheme and added the Validation Gate row (Phase 2); fixed "8 roles across 7 phases" → 8 phases; Validation Gate "Phase 1.5" → "Phase 2"; corrected the skill inventory ("12 total / 3 standalone" → 19 total / 10 standalone, accurately listed); standards count 7 → 14; version-neutral "What's new" heading.
  - **`docs/ARCHITECTURE.md`** — removed the non-existent `devflow-validation/` directory entry (the Validation Gate is run by the Orchestrator); Validation Gate "Phase 1.5" → "Phase 2"; Architect AGENTS.md read at "Phase 2" → "Phase 3"; completed the standards file tree (7 → 14).
  - **`CONTRIBUTING.md`** — version banner `v2.7.0` → `v3.0.0`; completed the project-layout tree (added the missing standalone agents, `bin/devflow-ctl`, and the 7 newer standards).

## [3.0.0] — 2026-06-15

> Wave 4 (final) of the framework improvement roadmap — a single breaking change: the lifecycle phases are now numbered consecutively (no reserved Phase 4). Major bump.

### 💥 Changed (BREAKING)

- **Sequential phase numbering (no reserved Phase 4)** — the lifecycle phases are now numbered consecutively with no gap. The Validation Gate becomes **Phase 2**, the Architect **Phase 3**, and the Planner **Phase 4**; Implementer (5), Reviewer (6), Debugger (7), and Finalizer (8) are unchanged. The previous scheme left **Phase 4 reserved/empty** (Validation was 1.5, Architect 2, Planner 3, Implementer 5). Updated across the orchestrator, lifecycle, stack-mode, metrics & output-format tables, i18n, memory-conventions schema comment, traceability matrix, the cycle/architect/plan prompt descriptions, and the conventions instructions. Rollback checkpoints (`pre-phase-1/5/7`) and the Implementer→Reviewer/Debugger loops are unchanged. **Breaking:** any external automation or notes that reference DevFlow phase numbers 1.5/2/3 for Validation/Architect/Planner must update to 2/3/4. Wave 4 (final) of the framework improvement roadmap.

## [2.12.0] — 2026-06-15

> Wave 3 of the framework improvement roadmap — standards evolution: five new technology-agnostic engineering standards (Logging, Error Handling, Concurrency, Dependencies, Accessibility), each with Severity Classification, registered in the quick card and Critical Friend scan, and wired into the Architect and standalone agents.

### ✨ Added

- **New engineering standard: Accessibility (a11y)** (`shared/standards/accessibility.md`, v1.0.0) — accessibility, previously a single section inside `ui-design.md`, is now its own first-class technology-agnostic standard: Perceivable (text alternatives, no color-only meaning), **color contrast** (WCAG AA), **keyboard operability**, visible focus, semantics & ARIA (native-first; no `aria-hidden` on focusable elements), forms & errors, and dynamic content & motion (reduced-motion, 200% zoom, target size), with a Severity Classification and limited-scope guidance. `ui-design.md` §10 is now a pointer to it (→ v2.3.0) and its §16 accessibility citations were corrected (they pointed at a wrong `§8`). Registered in `standards-quick-card.md`, the Critical Friend scan table, and linked from the Architect and the standalone agents' UI-conditional standard set. Standards changelog → 2.8.0. Fifth and final standard of Wave 3.

- **New engineering standard: Dependency Management & Supply Chain** (`shared/standards/dependencies.md`, v1.0.0) — a technology-agnostic standard covering minimizing the dependency surface, **pinning versions & committing lockfiles**, **vulnerability auditing** (critical/high = release blocker — backs the Finalizer's `Audit Command`), integrity & source trust (typosquatting / dependency confusion), license compliance, deliberate updates, and transitive footprint, with a Severity Classification and limited-scope guidance. Registered in `standards-quick-card.md`, the Critical Friend scan table, and linked from the Architect and the standalone agents' loadable standard set. Standards changelog → 2.7.0. Fourth standard of Wave 3.

- **New engineering standard: Concurrency & Async** (`shared/standards/concurrency.md`, v1.0.0) — a technology-agnostic standard covering shared mutable state, **atomicity & race conditions**, locking discipline (deadlock avoidance), **async discipline** (no data-loss fire-and-forget, no sync-over-async), idempotency under at-least-once delivery, safe publication & memory visibility, and background-task lifecycle, with a Severity Classification and limited-scope guidance. Registered in `standards-quick-card.md`, the Critical Friend scan table, and linked from the Architect and the standalone agents' loadable standard set. Standards changelog → 2.6.0. Third standard of Wave 3.

- **New engineering standard: Error Handling** (`shared/standards/error-handling.md`, v1.0.0) — a technology-agnostic standard covering fail-fast, **never swallowing errors**, catching specifically while preserving the cause, translating errors at layer boundaries, **safe error surfaces** (no stack traces/internals to external callers), resource cleanup & consistency, errors vs. control flow, and retries & idempotency, with a Severity Classification and limited-scope guidance. Complements `logging.md`. Registered in `standards-quick-card.md`, the Critical Friend scan table, and linked from the Architect and the standalone agents' loadable standard set. Standards changelog → 2.5.0. Second standard of Wave 3.
- **New engineering standard: Logging & Observability** (`shared/standards/logging.md`, v1.0.0) — a technology-agnostic standard covering structured logging, log levels, **sensitive-data redaction** (no secrets/PII in logs), correlation/trace context, error logging (**no silent exception swallowing**), performance & volume, and log management, with a Severity Classification and limited-scope guidance. Registered in `standards-quick-card.md`, added to the Critical Friend scan table, and linked from the Architect and the standalone agents' (Feature, Bug-Fix, Refactor, Reviewer) loadable standard set. Standards changelog → 2.4.0. First standard of Wave 3.

## [2.11.0] — 2026-06-15

> Wave 2 of the framework improvement roadmap — structural agent improvements: context-efficient standard loading, metrics & DoD parity for standalone agents, and mode-aware diff/scope handling.

### 🐛 Fixed

- **Refactorer confirms scope before locking it** — the Refactorer ran `devflow-ctl init --scope` (which *locks* the enforced scope for the rest of the flow) using an "Approved Scope List" that was never explicitly confirmed with the user. For an agent whose first rule is "only touch what the user requested", the scope was being fixed without a confirmation gate. Step 2 now presents the Approved Scope List and requires confirmation (✅ Confirm / ✏️ Adjust / ❌ Cancel) before init — with a lightweight exception when the user's Step 1 answer already enumerated the exact files.

### ✨ Added

- **Definition of Done verification for standalone agents** — the Feature, Bug-Fix, and Refactor agents captured a Definition of Done during understanding but never verified it was met, unlike the full cycle (which enforces DoD + traceability at the Finalizer). Their report templates now include a **Definition of Done** section with a per-criterion verification table (Met ✅/❌ + Evidence), and each agent's finalize step verifies every criterion against the implemented work before persisting the report — flagging any unmet criterion to the user instead of silently claiming completion. For refactors the central criterion is "observable behavior unchanged".
- **Metrics parity for standalone agents** — the Feature, Bug-Fix, and Refactor agents now record a lightweight metrics file (`docs/devflow/metrics/YYYY-MM-DD-{slug}-metrics.md`) and append to the shared `_aggregate.md`, just like the full cycle. They initialize the file at session start and finalize it after the auto-invoked Reviewer with: files created/modified, tests created, Reviewer BLOCK/WARN/INFO counts, Reviewer iterations, and scope additions. The metrics template gains a *Standalone Agent Metrics Format* and matching generation rules; the aggregate Cycle History gains a `Type` column (`full` | `feature` | `bug-fix` | `refactor`) so single-agent runs and full cycles share one trend table.

### 🔄 Changed

- **Reviewer fetches the diff itself in Standard/CI mode** — the Reviewer always asked the user to paste the diff, even in Standard/CI mode where the cycle already auto-executes git. Since `git diff` is read-only (already pre-approved in every editor permission profile), the Reviewer now auto-executes `git diff` / `git diff --name-only` in Standard/CI mode and only asks the user in Pair mode (or a standalone invocation outside CI). Mutating commands (`npm test`, `git commit`, …) remain never auto-run in any mode; mode is resolved via `devflow-ctl config get pair_mode` and the `CI` env var.
- **Unified "skip questions when context rich" in the cycle Brainstormer** — the full-cycle Brainstormer's skip exception now matches the standalone agents (Feature, Bug-Fix, Refactor): when the request already covers Goal, Scope, Feature Type, and Definition of Done, it skips redundant questions and goes straight to the Understanding Summary (the approval loop still applies). Also fixed a duplicate list-numbering bug in Step 2 (two items labeled "2").
- **Standalone agents load standards on demand (quick-card-first)** — the Feature, Bug-Fix, Refactor, and Reviewer agents previously mandated reading all six-to-seven full engineering standards (~50–70 KB) upfront on every invocation, contradicting the context-saving design of `standards-quick-card.md` / `critical-friend.md`. Their Rules now instruct: scan the Standards Quick Card first (fast BLOCK-trigger scan) and load a full standard only when a red flag matches or the change falls in its domain. The Reviewer keeps full depth (loads every standard that applies to the changed files, skipping only clearly-irrelevant domains). Also standardized the loadable set across all four agents and added `testing.md` to it. Frees context for the agents to reason about the actual code.

---

## [2.10.1] — 2026-06-15

> Wave 1 of the framework improvement roadmap — correctness fixes to lifecycle consistency and mode-aware test execution. No behavior change to public commands.

### 🐛 Fixed

- **Phase numbering consistency** — corrected a systemic off-by-one in lifecycle phase labels across the framework. The canonical scheme (Orchestrator) is Reviewer = Phase 6, Debugger = Phase 7, Finalizer = Phase 8; several files labeled them 5/6/7. Aligned: `devflow-review/SKILL.md`, `devflow-tutorial/SKILL.md`, `shared/i18n-es.md`, `shared/output-format.md`, `shared/traceability-matrix.md`, `devflow/stack-mode.md`, `docs/devflow/knowledge-base/learnings.md`, and the `devflow-review` / `devflow-debug` / `devflow-finalize` prompt descriptions. (#40)
- **Bug-Fixer step numbering** — `devflow-bug-fix/SKILL.md` had two steps labeled "Step 9" (Finalize Document and Auto-Invoke Reviewer), making the procedure order ambiguous. Renumbered the Reviewer step to Step 10 and corrected the stale "Step 8 MUST overwrite" cross-reference (now Step 9). (#41)
- **Reference template library wired into the Architect** — the six pre-defined architecture templates in `shared/templates/` (`web-frontend`, `api-rest`, `fullstack`, `mobile-app`, `cli-tool`, `library-sdk`) were effectively orphaned: the Architect referenced them only via a generic `shared/templates/{type}.md` glob buried inside the "project template found" conditional, so four of them were unreachable and `validate-framework.sh` flagged them as unreferenced. Replaced the glob with an explicit `Feature Type → template` mapping table (literal filenames) that loads the matching reference checklist unconditionally, based on the detected stack. Validator now passes with zero warnings. (#42)
- **Cycle test execution respects the active mode (Debugger + Finalizer)** — the Debugger (Phase 7) and Finalizer (Phase 8) unconditionally asked the user to run tests/commit/audit, even inside a Standard-mode cycle where the Implementer auto-executes. This broke the auto-execution promise: a cycle ran tests automatically until a failure routed to the Debugger (or reached the Finalizer), which then stalled waiting for manual input. Aligned both with the Implementer's TDD procedure — the Debugger's Steps 2 (Reproduce), 4 (Commit), 5 (Verify) and the Finalizer's Step 2 (full-suite verification + dependency audit) now auto-execute in Standard/CI mode and fall back to asking the user in Pair mode (and, for the Debugger, standalone invocation), resolved via `devflow-ctl config get pair_mode` and the `CI` env var. The Orchestrator's Phase 8 health check now states this mode-aware expectation explicitly. `git push` / `gh pr create` remain never auto-executed.

---

## [2.10.0] — 2026-06-12

### ⚙️ Deterministic Enforcement — `devflow-ctl`

Gate verification, scope checks, iteration limits, locks, and rollback checkpoints are no longer LLM self-assessment — they are binary checks performed by a new CLI, working identically across all editor profiles (VS Code, Claude Code, opencode, Antigravity, generic).

### ✨ Added

- **Editor permission auto-configuration** — each editor profile now declares a `permissions` section (`strategy: json-merge | manual | none`) and install.sh merges a per-editor snippet (`editor-profiles/permissions/{id}.json`) into the editor's native settings file, so DevFlow actions (reading installed skills, writing `docs/devflow/*`, running `devflow-ctl` and read-only git) no longer prompt for confirmation. The merge is non-destructive: existing user values win and arrays are unioned, with a `.devflow-backup` copy kept. Claude Code → `~/.claude/settings.json` (`permissions.allow`), VS Code → user `settings.json` (`chat.tools.terminal.autoApprove`), opencode → `~/.config/opencode/opencode.json` (`permission.bash`); Antigravity prints a manual one-time instruction; generic is a no-op. `validate-framework.sh` gains a section validating every profile's permissions declaration and snippet JSON.
- **`devflow-ctl` CLI** (`shared/bin/devflow-ctl`) — deterministic session-state tool invoked by agents at every gate transition: `init`, `status`, `gate check/set`, `scope check/add`, `iterate`, `lock check/acquire/release`, `config`, `checkpoint`, `artifacts check`. Exit codes make checks incontestable; illegal state transitions (e.g., approving the Confirmation Gate while Validation is blocked) are rejected by the CLI itself.
- **Machine-readable session state** — `phase-state.md` now starts with a YAML frontmatter (schema v1: slug, mode, phase, gates, scope, iterations, checkpoints, lock) managed exclusively through `devflow-ctl`. The markdown body remains the human-readable session log.
- **Deterministic iteration limits** — `devflow-ctl iterate {loop}` increments counters and fails when the limit is exceeded, replacing manual loop counting (`implement_review`, `implement_debug`, `plan_revision`, `validation_brainstorm`).
- **Standalone agent sessions** — Feature Agent, Refactorer, and Bug-Fixer now initialize lightweight sessions (`init --mode {feature|refactor|bug-fix}`) with a `plan_approval` gate and scope enforcement, so standalone cycles get the same guarantees as the full lifecycle without requiring commits or branches.
- **Artifact completeness checks** — `devflow-ctl artifacts check {spec|plan|review|validation} {path}` validates required sections before phase transitions (used by the Finalizer health check).
- **Framework validation** — `validate-framework.sh` gains a `devflow-ctl integrity` section: script presence, executable bit, `bash -n`, and verification that every `devflow-ctl` subcommand referenced in skill files exists in the CLI dispatcher.

### 🔄 Changed

- **Orchestrator (`devflow`)** — Step 0 uses `devflow-ctl init`; the Validation and Confirmation Gates persist state via `gate set`; phase entries verify via `gate check`; loops route through `iterate`; checkpoints through `checkpoint set/get`.
- **Implementer** — verifies the Confirmation Gate with `gate check confirmation` before writing any code, and runs `scope check` before each file edit (Flow Artifacts always pass).
- **`rules.md`** — new canonical section "Deterministic Enforcement (`devflow-ctl`)" with the command table and execution policy: the CLI only touches session state, so it may be auto-executed in all modes, including Pair mode.
- **`memory-conventions.md`** — `phase-state.md` format documents the frontmatter schema; iteration counters and checkpoint tables moved from markdown into the frontmatter.
- **`install.sh`** — files under `shared/bin/` are copied verbatim (no tool/path substitutions, which would corrupt shell code) and keep their executable bit.

### 🔧 Fixed

- **Version sync** — Backfilled missing CHANGELOG entries for v2.7.5, v2.8.7, and v2.9.0 (the package version had moved ahead of the CHANGELOG). `install.sh` no longer hardcodes the version in the legacy-cleanup message (now read from `package.json`), and the README "What's new" section reflects the current release. `validate-framework.sh` gains a version-sync check so `package.json`, `package-lock.json`, and the CHANGELOG can no longer drift apart silently.

---

## [2.9.0] — 2026-06-10

### ✨ Added

- **Claude Code editor profile** (`editor-profiles/claude-code.yaml`) — installs DevFlow skills as global slash commands under `~/.claude/commands/`, with tool-name mappings (`Read`, `Write`, `Edit`, `Bash`) and `/memories` path removal (session state falls back to `docs/devflow/session/`). (#35)

---

## [2.8.7] — 2026-06-10

> Consolidates releases v2.8.5 and v2.8.6 (2026-05-23).

### ✨ Added

- **Validation Gate (Phase 1.5)** — A mandatory gate between Brainstormer and Architect where the Orchestrator challenges assumptions, scans against engineering standards, flags contradictions, and raises BLOCK/WARN findings before any design work. BLOCK findings require explicit user resolution (accept risks, revise, or cancel).
- **Framework robustness v2.2–v2.3** — Deterministic standards application (explicit BLOCK/WARN triggers with standard citations), agent self-validation steps, and the cross-cycle learning loop. (#34)
- **Standard mode auto-execution** — At the Confirmation Gate the user chooses Standard mode (auto-executes branch creation, tests, commits, and rollback SHAs) or Pair mode (interactive, user runs commands). Push and PR creation are never auto-executed in any mode. (#33)
- **Reverse Engineering Agent** (`/devflow-reverse`) — Analyzes undocumented projects and generates `AGENTS.md`, Stack Profile, and architecture specs. (#32)
- **Tutorial Agent** (`/devflow-tutorial`) — Interactive onboarding that walks new users through a complete DevFlow cycle. (#30)
- **Template Agent** (`/devflow-templates`) — Generates and maintains project-specific architecture templates from accumulated DevFlow artifacts. (#29)
- **Documentation Agent** (`/devflow-docs`) — Generates README, API docs, and CHANGELOG from DevFlow artifacts. (#31)
- **Contract Agent** (`/devflow-contract`) — Validates API endpoints against the architecture spec contract. (#27)
- **Migration Agent** (`/devflow-migrate`) — Database migration generation with forward/backward compatibility checks and zero-downtime strategies. (#26)

---

## [2.7.5] — 2026-05-22

> Consolidates releases v2.7.1 through v2.7.4 (2026-04-30 → 2026-05-22).

### ✨ Added

- **Pair Mode** — Interactive task-by-task approval during implementation (`DEVFLOW_PAIR=true` or chosen at the Confirmation Gate).
- **Performance Agent** (`/devflow-perf`) — Anti-pattern analysis, benchmark guidance, and optimization recommendations.
- **opencode editor profile** — Installation and tool mappings for the opencode CLI agent.
- **CI/CD mode** — Non-interactive execution when `CI=true`: auto-approvals, fail-fast iterations, auto-executed tests.
- **Memory locking** — Lightweight lock in `phase-state.md` preventing concurrent session writes, with stale-lock detection.
- **Git checkpointing & rollback** — Pre-phase SHAs recorded for safe rollback at cycle, implementation, and debug boundaries.
- **Traceability matrix** — Requirements → spec → tasks → tests → files cross-reference, enforced at the Finalizer health check.
- **Metrics tracking** — Per-cycle quality metrics persisted to `docs/devflow/metrics/`.
- **Artifact validation checklist** — Required-section checklists for spec, plan, and review documents.
- **Cross-cycle knowledge base** — `docs/devflow/knowledge-base/learnings.md` appended per cycle.
- **Spanish i18n** — Canonical Spanish translations for user-facing framework messages (`shared/i18n-es.md`).
- **Audit Command, Watch Command, layered test commands & monorepo Stack Profiles** — Extended stack detection and Definition of Done criteria.
- **Escalation logging** — Structured `## Escalation Log` recorded when iteration limits are exhausted.
- **AGENTS.md** — DevFlow's own agent architecture documentation.

### 🔄 Changed

- **UI Design standard overhauled** with comprehensive design principles. (#23)
- **Agent directories renamed** to remove redundant suffixes; install/uninstall globs tightened to `devflow/` and `devflow-*/`. (#21, #22)
- **Plan persistence before approval** for Refactorer, Feature Agent, and Bug-Fixer standardized via dedicated plan templates. (#20)

---

## [2.7.0] — 2026-04-29

### 🧠 Framework-Wide Refinement

Complete review and hardening of the entire DevFlow framework to enforce consistency, eliminate duplication, reinforce the "never execute commands" policy, and ensure full technology agnosticism across all agents, standards, and prompts.

### ✨ Added

- **Scope-Locking reinforcements** — All skills and rules now define explicit boundaries for file modifications, with mandatory INFO comments for violations found outside the approved scope.
- **Flow Artifacts Exception** — Plan documents, refactor reports, bug-fix reports, feature summaries, and all other artifacts defined in Memory Conventions are always allowed, regardless of declared scope.
- **Limited Scope sections** — Added "Applying This Standard with a Limited Scope" to all 7 engineering standards (SOLID, Clean Architecture, Performance, Security, REST API, UI Design, Project Design).
- **Complexity Gates** — Refactorer and Bug-Fixer now assess complexity before proceeding and recommend the full `/devflow` cycle for large changes.
- **Questions templates** — Feature Agent and Bug-Fixer now have structured question templates (like Brainstormer and Refactorer).
- **Quick Reference table** — Added to `memory-conventions.md` showing exactly which agent reads/writes each session file.

### 🔄 Changed

- **Single Source of Truth** — Eliminated duplication across the framework. `memory-conventions.md` is the canonical source for paths and formats. `rules.md` is the canonical source for shared rules. All other files reference these instead of copying.
- **Technology agnosticism** — Removed all technology-specific references (POCOs/POJOs, HttpContext, DbSet, ILogger\<T\>, Serilog, npm/pip commands, Android-specific attributes) from standards and guides. All examples are now generic or explicitly marked as illustrative.
- **Stack Mode is now conditional** — The Planner only asks the Stack Mode question for large features (>5 tasks or >3 layers). For small features, it proceeds directly to planning.
- **PRs are always manual** — The Planner and Implementer never create PRs automatically. They provide branch creation commands and the user decides if and when to push and open PRs.
- **Standard loading is conditional** — REST API Design is only loaded when API endpoints are involved. UI Design is only loaded when the feature has a UI. All skills follow this pattern.
- **All 12 prompts simplified** — Reduced from ~85 lines to ~45 lines on average. Removed duplication of procedures already defined in SKILL.md files. Added references to `rules.md`.
- **Architecture spec updated** — `ARCHITECTURE.md` now reflects the actual directory structure, standalone agents, conditional standard loading, and manual PR policy.
- **Convention instructions simplified** — `devflow-conventions.instructions.md` reduced from ~350 to ~120 lines. Templates and session memory formats now link to canonical sources instead of duplicating them.
- **Exploration guide simplified** — Stack-specific patterns replaced with generic area-based patterns (Backend, Frontend, Mobile, CLI/Library).
- **Review checklist simplified** — Reduced from ~150 to ~80 lines. Technology-specific examples removed. Universal/UI/API checks separated.

### 🔧 Fixed

- **Test execution policy enforced globally** — Replaced all instances of "run the test", "execute the command", and "verify tests PASS" with "inform the user of the command" across all skills (Implementer, Debugger, Finalizer, Tester). Every skill now has an explicit "NEVER execute commands" rule.
- **Plan persistence before approval** — Refactorer, Feature Agent, and Bug-Fixer now save their plan/report to the artifact path BEFORE asking for user approval, enabling review of the persisted file.
- **Inconsistent step naming unified** — All skills with similar steps now use identical names (e.g., "Brainstorming (Problem Understanding)" in Refactorer, Feature Agent, and Bug-Fixer).
- **Confirmation Gate duplication removed** — The Implementer no longer asks for a second confirmation (the Orchestrator handles this at the Confirmation Gate).
- **"Spec PR" concept removed** — Eliminated all references to an undefined "Spec PR" from Planner and Orchestrator.
- **Tester agent aligned** — Removed automatic test execution. Now only creates test files and informs the user.
- **All routes use `{{SKILLS_DIR}}`** — Replaced relative paths (`../shared/`) with the canonical variable across all skills, templates, and guides.
- **Stack Flow and TDD Procedure aligned** — Both now instruct the user to run tests instead of executing them. Stack Flow no longer creates PRs automatically.

### 📚 Documentation

- `rules.md` — Scope-Locking precision, Flow Artifacts Exception, INFO notes format, Approval & Confirmation section.
- `memory-conventions.md` — Stack Mode field documented, Quick Reference added, directory creation instructions, Scope-Locking note.
- `standards/solid.md` — v2 with technology-agnostic examples, interactions & tensions, code review checklist, limited scope section.
- `standards/clean-architecture.md` — v2 with technology-agnostic examples, limited scope section.
- `standards/performance.md` — v2 with async/resource/caching interactions, checklist, limited scope section.
- `standards/security.md` — v2 with transport security, data protection at rest, rate limiting, checklist, limited scope section.
- `standards/rest-api.md` — v2 with idempotency, documentation, security & safety, checklist, limited scope section.
- `standards/project-design.md` — v2 with Architecture Spec documentation, checklist, limited scope section.
- `standards/ui-design.md` — v2 with interactions & trade-offs, checklist, limited scope section.
- `ARCHITECTURE.md` — Updated directory tree, standalone agents, conditional standards, manual PR policy.
- `CHANGELOG.md` — This entry.

---

## [2.6.2] — 2026-04-25

### ✨ Features

- **Version Bump** — Updated project version to 2.6.2.
- **Documentation Overhaul** — Updated README.md, CONTRIBUTING.md, and CHANGELOG.md to reflect the current project structure, including the private standards library and multi-editor profiles.

---

## [2.6.0] — 2026-04-20

### ✨ Features

- **Private Standards Library** — Migrated from global editor instructions to a private agent library (`.agents/skills/shared/standards/`) to enforce architecture-grade output exclusively during DevFlow agent runs.
- **7 Core Engineering Standards** — Added and formalized SOLID, Clean Architecture, Security, Performance, REST API, Project Design, and UI Design using a strict `DO/DON'T` format.
- **Dynamic Tech Stack Detection** — Agents now dynamically analyze workspace config files to determine the full technology profile (frameworks, ORMs, test runners).
- **Smart Design Approaches** — Project Design and UI Design standards now intelligently adapt to existing patterns and recommend approaches based on `Feature Type` and detected stack.
- **Stack Profile in Session Memory** — The Architect now persists a structured `## Stack Profile` table in `context.md` (language, runtime, framework, package manager, test runner, test command, source/test roots, utilities). All downstream agents read this instead of re-exploring the codebase.
- **Quick Stack Detection** — New `shared/stack-detection.md` reference for standalone agents to detect the stack from workspace config files without a prior Architect cycle.
- **Scope-Locking Rule** — New shared rule enforcing that agents ONLY touch files explicitly requested, with a mandatory "Out of Scope" declaration.
- **Test Execution Policy** — New shared rule: agents NEVER auto-run tests. They create test files and provide the detected command for the user to run.

### 🆕 New Standalone Agents

- **🔧 Refactorer** (`/devflow-refactor`) — Scope-locked code improvement without changing external behavior. Requires user approval before applying any change. Creates regression tests when none exist.
- **🩹 Bug-Fixer** (`/devflow-bug-fix`) — Resolves reported bugs following Reproduce → Isolate → Fix. Creates a failing reproduction test before any fix is applied. Persists root cause patterns to `debug-patterns.md`.
- **⚡ Feature Agent** (`/devflow-feature`) — Lightweight TDD cycle for small-to-medium features. Includes a complexity gate that recommends the full `/devflow` cycle for large features.

---


## [2.3.1] — 2026-04-12

### ✨ Features

- **Version Bump** — Updated version to 2.3.1.
- **Profile-Based User Directory Resolution** — Installation now resolves `user_dir` from the selected editor profile instead of relying on a single shared location.
- **Updated Uninstall Behavior** — `uninstall.sh` now follows the same profile-specific path resolution so installed files are removed from the correct editor user directory.

---

## [2.3.0] — 2026-04-09

### ✨ Features

- **Multi-Editor Support** — Unified framework across VS Code and CLI via YAML-driven profiles.
- **Improved Installation Flow** — Interactive editor selection with installation status.
- **Global Management** — Skills and instructions are now managed globally for all workspaces.
- **Unified Release** — Consolidated recent framework improvements into a single stable release.

---


## [2.0.0] — 2026-04-02

### 🚨 BREAKING CHANGES

- **Workspace-local `.agents/` and `.github/prompts/` directories are no longer used**
  - All skills, prompts, and instructions are now installed globally
  - Existing projects should remove `.agents/` and `.github/prompts/` directories (optional, they won't be used)

### ✨ New Architecture

- **Single Global Installation** — Install once, use in all workspaces
  - Skills: `~/.config/Code/User/.agents/skills/`
  - Instructions: `~/.config/Code/User/.github/instructions/`
  - Prompts: `~/.config/Code/User/prompts/`
- **Automatic Cleanup** — Installer automatically detects and removes v1.2.x installation
- **Simpler Installation Flow**
  - v2.0.0: `install.sh` only (one time)

### 📝 Migration Guide

If upgrading from **v1.2.x**:

1. Run the installer (will auto-detect and cleanup):
   ```bash
   bash <(curl -fsSL https://raw.githubusercontent.com/abdias98/DevFlow/main/install.sh)
   ```

2. Reload VS Code:
   - `Ctrl+Shift+P` → **Developer: Reload Window**

3. (Optional) Remove old workspace directories:
   ```bash
   cd ~/your/project
   rm -rf .agents .github/prompts .github/instructions
   ```

4. Use DevFlow as normal:
   ```
   @devflow <feature request>
   ```

### 🔧 Technical Changes

- `install.sh`:
  - Now copies skills to global `~/.config/Code/User/.agents/skills/`
  - Now copies instructions to global `~/.config/Code/User/.github/instructions/`
  - Auto-detects and removes DEVFLOW_STORE (`~/.devflow/`)

- `uninstall.sh`:
  - Updated to remove global skills and instructions
  - No longer references DEVFLOW_STORE

### ✅ Benefits

- ✨ Simpler installation (one command, works everywhere)
- 🚀 Faster skill updates (global = all projects get latest immediately)
- 🔒 Centralized control (framework updates don't require per-project syncing)
- 📦 Reduced git noise (no more `.agents/` or `.github/prompts/` in projects)

### 📋 Known Issues

None reported yet. Please [file an issue](https://github.com/abdias98/DevFlow/issues) if you encounter problems during migration.

---

## [1.2.1] — 2026-04-01

### 🐛 Bug Fixes

- Fixed frontmatter in `devflow-brainstorm.prompt.md`, `devflow-implement.prompt.md`, `devflow-finalize.prompt.md` (`agent: agent` → `mode: agent`)
- Removed duplicate prompt registration between global and DevFlow store

### ⚙️ Improvements

- Improved Stack PR branch setup: explicit `git checkout` + `git pull` before branching
- Fixed manual fallback PR URL placeholder: `{base}` → `{stack-base-branch}`
- Clearer base branch detection with user confirmation in Planner Step 6

---

## [1.2.0] — 2026-03-28

### ✨ Features

- Added Stack Mode support for stacked PRs
- Implemented automatic base branch detection with user confirmation
- Added explicit branch checkout and pull in Stack PR workflow

### 📚 Documentation

- Updated Planner Step 6 with base branch confirmation flow
- Clarified Stack Mode branches and dependencies
- Added merge-base documentation in Reviewer Step 2

---

## [1.1.0] — 2026-03-15

### ✨ Features

- Added support for `AGENTS.md` file reading in Architect phase
  - Skip exhaustive stack analysis when `AGENTS.md` is present
  - Speeds up architecture analysis for documented stacks
- Added `git diff` command standardization in Reviewer

### 📚 Documentation

- Updated README with AGENTS.md feature explanation
- Added architecture documentation for stack detection

---

## [1.0.0] — 2026-03-01

### ✨ Initial Release

- 🎯 Multi-agent framework with 7 specialized sub-agents
- 📋 TDD workflow (Red → Green cycle) built into Implementer
- 🔍 Automated code review with security checks (OWASP)
- 🐞 Systematic debugging with root cause analysis
- 💾 Persistent phase memory between sessions
- 📦 Stack Mode support for stacked PRs
- 🔧 Cross-language, cross-framework compatibility

### 📦 Installation

- Global VS Code installation via `install.sh`
- Automated `/devflow` command in Copilot Chat

---

## [0.x.x] — Pre-release

Early development and testing phases.
