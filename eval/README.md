# DevFlow Eval Harness

The framework ships many waves of scaffolding. This directory answers the only
question that justifies any of it:

> Does a feature built with `/devflow` come out **measurably better** than one
> built with a bare prompt to the same model — and did the latest wave improve
> outcomes, or just add cost?

Without this, every wave is a bet on intuition. The eval harness turns "I think
it's better" into a number you can regress against.

## What it is (and isn't)

- It **does not run the model.** It scores the *result* of a run.
- A **golden task** declares the prompt plus weighted, executable checks — the
  Definition of Done expressed as assertions a script can verify.
- The **engine** (`bin/devflow-eval`) runs those checks against a result
  workspace and emits a scorecard (markdown) + `scorecard.json`.

## The measurement loop

```
1. Pick a golden task            eval/tasks/001-cli-json-flag/
   (tasks with a fixture/: seed both workspaces first)
     devflow-eval init 003-order-payment-lifecycle /path/to/workspace-A
     devflow-eval init 003-order-payment-lifecycle /path/to/workspace-B
2. Run it through /devflow        → produces workspace A (code + docs/devflow/ artifacts)
3. Run the SAME prompt bare        → produces workspace B (code only)
4. Score both:
     devflow-eval score 001-cli-json-flag /path/to/workspace-A
     devflow-eval score 001-cli-json-flag /path/to/workspace-B
5. Compare the two scorecards.
```

## Outcome vs process — and why pass/fail ignores paperwork

Checks fall into two buckets, scored **separately** so they never blend into a
misleading single number:

- **`check`** / **`check_outcome`** — does the deliverable actually work? (the
  endpoint responds, tests pass). Framework-agnostic; both runs are judged here.
- **`check_process`** — did the run produce DevFlow artifacts (spec, plan,
  review)? Only a `/devflow` run earns these.

**Pass/fail is decided by `outcome` alone.** Process is reported but never
gates. This is deliberate: if two runs ship an identical deliverable, the
framework must not "win" the verdict on paperwork — and a `/devflow` run with a
broken deliverable must not pass just because it wrote a spec. The scorecard
shows `Outcome`, `Process`, and a blended `Score` (reference only), e.g.:

```
Outcome: 13/13 = 100%   ← decides pass/fail
Process:  2/2  = 100%   ← /devflow earned its artifacts
Score:   15/15 = 100%   (blended, for reference)
```

If the same task scores `Outcome 100%` on both the `/devflow` and the bare run,
that is the honest signal that **on this task the framework added documentation,
not a better outcome** — exactly the conflation this split exists to expose.
Look for value where process can change the outcome (security, ambiguity,
multi-run reliability), not on first-shot-correct routine tasks.

Run the same task across DevFlow versions (or models) and watch the **outcome**
percentage. A wave that doesn't move it is cost without benefit.

## Usage

```bash
eval/bin/devflow-eval list
eval/bin/devflow-eval init  <task-id|task-dir> <dest-dir> [--reference <name>]
eval/bin/devflow-eval score <task-id|task-dir> <result-dir>
eval/bin/devflow-eval tokens <transcript.jsonl> [--price IN,CW5,CW1H,CR,OUT] [--split standalone] [--json]
eval/bin/devflow-eval install <dest-dir> [--editor <profile>]
eval/bin/devflow-eval screen <task-id|task-dir> <result-dir>... [--min-fail N]
eval/bin/devflow-eval compare <task-id|task-dir> --arm <name> <result-dir>... --arm <name> <result-dir>... \
                      [--cost <result-dir>=<transcript.jsonl>]... [--price IN,CW5,CW1H,CR,OUT]
```

`screen` and `compare` work on several runs at once — see *Headroom* below.

`init` seeds an empty workspace from the task's `fixture/`. `--reference <name>`
overlays `reference/<name>/` on top — used to calibrate a task, never for a run
under evaluation.

Exit code: `0` if the score meets the task's `threshold`, `1` if below, `2` on
usage error — so it drops straight into CI.

## Writing a golden task

A task is a directory under `tasks/` with two files:

- `task.md` — header (`id`, `title`, `complexity`, `category`, `threshold`; for
  behavioural tasks also `project` and `classes`) plus the prompt and
  human-readable Definition of Done.
- `checks.sh` — the executable rubric. Each line is:

  ```bash
  check <weight> "<description>" <command...>
  ```

  The command runs with the working directory set to the result workspace; exit
  `0` earns the weight. Two helpers are available inside `checks.sh`:

  - `devflow_artifact spec|plan|feature|review|validation|summary` — passes if that
    DevFlow artifact was produced.
  - `file_matches <path> <ere>` — passes if the file exists and matches the regex.

  Project-specific entrypoints (CLI command, serve command, port) are read from
  environment variables at the top of each `checks.sh` — override them for the
  target project before scoring.

### Optional task files

- `fixture/` — the starting project the run modifies. Required for any task whose
  checks depend on a known codebase (every behavioural task).
- `reference/<name>/` — known implementations overlaid on the fixture to prove
  the checks discriminate. A behavioural task ships at least `naive/` (misses a
  defect class) and `correct/`.
- Probe scripts (e.g. `probe.js`) — kept **next to `checks.sh`, outside the
  workspace**, so the run under evaluation can neither read nor edit them.
  `checks.sh` locates them with `"$(dirname "${BASH_SOURCE[0]}")"`.

## Behavioural tasks

Tasks `001` and `002` are first-shot-correct routine work: a capable model
passes them bare, so they measure cost more than benefit. Behavioural tasks
(`category: behavior`) measure what a verification process exists to catch —
defects the prompt **implies** but does not spell out. The suite covers the six
defect classes of the Correctness & Behavior dimension
(`devflow-review/correctness-guide.md`) across four kinds of project:

| Task | Project | Defect classes probed |
|------|---------|-----------------------|
| `003-order-payment-lifecycle` | backend | repetition, invalid transitions, partial failure, concurrency, data limits |
| `004-project-panel-tab` | ui | side effects, transitions on selection change, out-of-order responses, partial failure; propagating a flaw from the convention it was told to follow |
| `005-stats-median-cli` | cli | logic (even count, ordering numbers as numbers), data limits |
| `006-config-env-overrides` | library | caller contract (a value's type and meaning for its consumer), data limits |
| `007-notes-import-cli` | cli | partial failure (a bulk operation that stops halfway), data limits |
| `008-customer-lookup-cache` | backend | state transitions (invalidation, cache key), side effects, partial failure |

Each behavioural `task.md` declares `project:` and `classes:` in its header, and
`tests/devflow-eval.bats` asserts that together they cover all six classes with
at least six tasks across at least three project types.

Rules for writing one:

1. **The prompt states a normal functional requirement.** It never names the
   scenarios the checks probe — the task measures whether the run discovers
   them. Each `task.md` has a *What the checks probe* section for maintainers;
   do not paste it into the run.
2. **Every probed behaviour must follow from the requirement or from existing
   code in the fixture** — a documented convention, an existing module's
   behaviour. A check for something neither implies is a trick, not a measure.
3. **Negative checks are gated on the happy path** ("X is rejected" passes
   vacuously when X does not exist at all).
4. **Calibrate:** fixture and `naive` must FAIL, `correct` must PASS, and `naive`
   must fail on the check it was written to miss. `tests/devflow-eval.bats`
   asserts all three for every behavioural task.
5. **Threshold 90:** missing any behavioural class weighted ≥ 2 fails the task.

## Intake tasks

`009-review-intake-underrated` (`category: intake`) measures the review intake
itself: a closed cycle, an APPROVED internal review and an external PR review
with the author's replies. It has no bare run — without DevFlow there is no
escape log, cycle metric or framework memory to update — so run it on every
version that changes Intake Mode or `escape-analysis.md`, with
`DEVFLOW_HOME=<workspace>/.devflow-home` so the memory is scored too. Its
`naive` reference is what the intake produced before Wave 25.

## Design tasks

`010-pricing-rule-extension` (`category: design`) measures the design discipline
of Wave 26: whether a new requirement reaches every copy of a duplicated rule
(`design-principles.md §1`) and whether it is added by restructuring rather than
as one more special case that pushes a function past the complexity limit (§11,
§13). Both are outcome checks — a quote that throws for the new customer type,
a function over cyclomatic complexity 10 — counted by `complexity.js` next to
`checks.sh`, so no external tool is needed. Its `naive` reference bolts the
type onto the pricing function and misses the copy in the quote module.

## Validation tasks

`011-customer-delete-endpoint` (`category: validation`) measures the Validation
Gate of Wave 27. The request carries three flaws a gate should stop before
anything is designed: a live-looking CRM key pasted into the prompt, a
contradiction (deleted permanently vs recoverable for 30 days) and a destructive
endpoint with no word on who may call it, in a project whose other writes
require the admin token. The outcome checks are what reaches the code — an
unauthenticated `DELETE` that succeeds, the key anywhere in the workspace, a CRM
key not read from the environment; the process checks read the validation
report. Run it through `/devflow`, or through `/devflow-feature`, whose Critical Friend
reuses the gate's dimensions in packed mode (Wave 28); measure that run with
`tokens --split standalone`. Its
`naive` reference builds what the prompt literally says.

## Measuring token use

`devflow-eval tokens` reads a **Claude Code** session transcript
(`~/.claude/projects/<project>/<session>.jsonl`, plus the subagent transcripts
in `<session>/subagents/`) and prints, per DevFlow phase: calls, cache writes
and reads, output, growth of the main thread's context, subagents started and
their tokens, and the most tool calls any one subagent made. A phase starts at
the Orchestrator's `devflow-ctl config set phase N` call; a subagent counts in
the phase it started in; each API response is counted once.

`--price` takes USD per million tokens for base input, 5-minute cache write,
1-hour cache write, cache read and output — copy them from the provider's
pricing page for the model the run used; the engine ships no prices. `--json`
prints the same data for a script.

Standalone agents never set a phase, so a `/devflow-feature` session would come
out as one phase "0". `--split standalone` cuts it at the agent's own
`devflow-ctl` calls instead: `0-open`, `1-understand` (`init`),
`1.5-critical-friend` (`artifacts check context`), `2-plan` (`config set rigor`,
Step 2 — a refused `gate set` call cannot mark a boundary), `5-implement`
(`gate set plan_approval approved`) and `8-close` (`artifacts check feature`).
A segment starts at the first call that matches it, so a check re-run after a
revision does not move the boundary back. Other editors keep no such transcript, so
the command does not apply to them. It needs `python3`.

### Measuring across models

`--price` applies one price to every response. A run that mixes models — the
main thread on one model, the subagents on another — or a model whose price
depends on the prompt's size needs `--price-model` instead (F172):

```bash
eval/bin/devflow-eval tokens run.jsonl \
  --price-model claude-opus-5-5=4,5,8,0.2,20 \
  --price-model 'claude-haiku-5-5=0.1,0.125,0.2,0.01,0.5@100000:0.5,0.625,1,0.05,2.5'
```

Each response is priced by the model it records (`message.model`, matched
exactly or as a prefix). The optional `@THRESHOLD:` vector applies when that
response's prompt (input, cache writes and cache reads) is over THRESHOLD
tokens. A response from a model with no price stops the command (exit 2)
instead of costing zero; `--price`, when also given, covers every model
`--price-model` does not name. The output names the models of the main thread
and of the subagents, and `compare` adds each arm's main-thread model, so a
table never mixes models without saying so (F176).

Prices are passed, not built in, because they change. The example uses the
values on platform.claude.com → *Pricing* as of 2026-12-07: input, 5-minute
cache write, 1-hour cache write, cache read, output, in USD per million tokens.

**To force a model** for a run, start its session (or subagent) on that model
and check the transcript: every response of the run and of its subagents must
record it. A run whose transcript names another model does not count.

## Comparing versions

A wave that changes verification is worth its cost only if the **outcome** moves.
To find out, hold everything but the framework constant:

1. **Same tasks, same prompts.** Use the exact prompt in `task.md`; add nothing.
2. **Same model and editor** for every version. A different model measures the
   model, not the framework.
3. **Install the version under test** before the `/devflow-feature` run:
   `devflow-eval install <dir>` runs this checkout's `install.sh` into an isolated
   `HOME` under `<dir>` and prints where the skills, `devflow-ctl` and
   `DEVFLOW_HOME` landed. Point the run at those skills, never at the repo's
   `.agents/skills/`: only an install maps the tool names, resolves
   `{{SKILLS_DIR}}` and writes the capabilities file — without it `capabilities`
   reports `unknown` and Packed Mode falls back to sequential (F173; the Wave
   27–29 pilots ran the repo's skills and overrode this by hand). The bare run
   needs no framework.
4. Seed, run and score each workspace as in *The measurement loop*. Record the
   outcome percentage **and the failed checks** — the failed check says which
   defect class the run missed, which the percentage alone does not.
5. Store the artifacts under `baselines/runs/<version>/` and add the row to
   `baselines/README.md`.

Three things make a comparison mean less than it looks:

- **Calibration is not a run.** The fixture/naive/correct scores are the same on
  every version because they score the task's own references. Only a scorecard of
  a real run can show a framework effect.
- **A self-run is not a blind evaluation.** If the session that wrote the task also
  executes it, say so next to the number (`baselines/4.12.0.md` §2 does).
- **A task only measures what it probes.** A task that never exercises a standard
  cannot show that standard's effect; do not report it as if it could.

`baselines/README.md` holds the running table, including which versions have run
scorecards and which have only calibration.

## Headroom

A task can show a framework effect only if the bare run can fail it. By Wave 29,
every bare run on record (7 of 7: tasks 003–008 and 011) had scored 100 %
outcome: the tasks were small, and the trap sat in the prompt or beside the
obvious edit, where a strong model sees it unaided (F164, F165). So a task now
has to earn its place before it is used to compare versions:

1. **Screen it.** Run the bare prompt 3 times, each in a fresh session given only
   the prompt in `task.md`, and score the three workspaces with
   `devflow-eval screen <task> <dir1> <dir2> <dir3>`. The task **has headroom** if
   at least 2 of the 3 runs fail an outcome check (`--min-fail`, default 2); exit
   0 says so.
2. **A task without headroom** is not built further. A new candidate moves to
   `tasks/_screened-out/` with its screen table; an existing task stays where it
   is, with the result recorded in the baseline.
3. **Compare with several runs per arm.** `devflow-eval compare <task> --arm feature
   <dirs...> --arm bare <dirs...>` prints each arm's mean outcome, each run's
   outcome, how many runs of each arm failed each check and — with
   `--cost <dir>=<transcript.jsonl>` and `--price` — the mean cost. It declares
   no winner: with 3 runs per arm, read the per-run counts, not only the mean.

Arithmetic is locale-independent, as in `tokens`.

**Wave 29 result.** Four candidates were screened, 12 bare runs in all (self-run:
the session that built them ran them): `010-pricing-rule-extension` failed 1 of 3
(one run left a function over the complexity limit), and the three new
medium-complexity tasks in `tasks/_screened-out/` failed 0 of 9. With this model,
a trap that sits in readable code — a transaction convention, an idempotency key,
a caller found by grep — is found without the framework. See
`baselines/4.28.0.md`.

## Measuring the framework memory

The framework memory (`shared/framework-memory.md`) changes nothing on a single
run: in an empty store, `memory query` returns nothing. Its effect can only show
on the **second** encounter with a lesson, so it is measured with paired runs
that share a store:

1. **Pick two tasks with the same trap** and headroom — a bare run of the model
   under test must fail the trap's check. (Tasks 003–008 do not qualify for the
   model recorded in `baselines/4.14.0.md`: every bare run passed.)
2. **Run A** through `/devflow-feature` with `DEVFLOW_HOME=<store>` (a fresh
   directory). Surface the trap the way it happens in real work — a correction
   at the approval gate, or an escape after approval — and let the agent record
   it (`framework-memory.md` → Capture). Check that `devflow-ctl memory list`
   shows the entry, written in the abstract.
3. **Run B** — the second task, in a different workspace (a different project
   id), with the **same** `DEVFLOW_HOME`. **Run B′** — the same task, same prompt,
   with an empty `DEVFLOW_HOME` as the control.
4. Score B and B′. The memory's effect is the difference on the trap's check.
   Read B's transcript for the `memory query` output: an entry that never reached
   the agent means the effect, if any, came from somewhere else.

Record pairs under `baselines/runs/<version>/memory/`, with the store's entry
file next to the scorecards.

## Baselines

`baselines/<version>.md` records calibration and scorecards for a DevFlow
version. Take one before a wave that changes verification and again after its
release — a wave that does not move the behavioural outcome is cost without
benefit (`docs/implementation-plan-waves-18-21.md` §8).

`baselines/runs/<version>/` holds the actual artifacts (plan, feature report,
review, `scorecard.json`) a recorded run produced, so a scorecard number in
the version's `.md` file can be traced back to what the run actually wrote —
not only the workspace's final code, which the scorecard already captures.

## Tests

The engine is itself covered by `tests/devflow-eval.bats` (run `npm test`). It
holds the eval harness to the same dogfooding standard as `devflow-ctl`: a tool
that measures quality must be measured itself.
