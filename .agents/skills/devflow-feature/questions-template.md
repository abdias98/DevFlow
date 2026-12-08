# Feature Agent Questions Template

## Questions to Clarify

Ask these ONLY when the answer is missing or ambiguous — infer what you can from the user's request and the codebase (see SKILL.md Step 1). If the request already includes scope, Definition of Done, and a reference implementation, skip the questions entirely and confirm your understanding in the Understanding Summary instead.

| Category | What to clarify |
|----------|----------------|
| **Goal** | What is the primary outcome? What does "done" look like? |
| **Scope** | What exactly are we building? Which files/areas are we touching? Any no-go zones? |
| **Definition of Done** | What are the 1-3 verifiable criteria that prove the feature works? |
| **Reusable Code** | Is there similar existing code or patterns to follow? Where? |
| **Dependencies** | Does this depend on other features, libraries, or services? |
| **Transitions & Lifecycle** | What happens when the input or context changes while work is in flight, the action is repeated, results arrive out of order, or a step fails halfway — and what must reset? Use the [Transition Prompts](<{{SKILLS_DIR}}/shared/behavior-scenarios.md>); ask only what this feature can exhibit. |
| **Users & Context of Use** *(user-facing only)* | Who will use this, for which goal and main task, in what environment, through which interface (GUI, command line, both, or a script)? What do they expect? — the *context of use* of ISO 9241-11 (`user-experience.md §16`). Skip the question when nothing in the request reaches a person; the summary then says "N/A — no user-facing interface". |

## Feature Type Follow-ups (optional)

| Type | Follow-up |
|------|-----------|
| API endpoint | REST or GraphQL? Request/response format? Authentication? |
| UI component | Which screen/page? Responsive? Accessibility requirements? Can the user lose work or delete something here, and how do they recover (`user-experience.md §3`, §5)? |
| Utility/function | Pure function or side-effect? Performance constraints? |
| CLI command | Subcommand structure? Flags/args? Run by a person, by scripts, or both (`user-experience.md §10`)? |

## Understanding Summary Template

```markdown
## ⚡ Feature Understanding

### Goal
{One sentence}

### Scope
- **In:** {what's included}
- **Out:** {what's excluded}

### Definition of Done
- {criterion} → verify: {test | command | manual} — {observable result: the status, value or output that proves it}

### Reference Implementation
- {file or pattern to follow, if any}

### Behavior Scenarios
- When {…}, the user or caller observes {…} — or "None — {reason}"

### Context of Use
- **Users:** {who} · **Goal & main task:** {…} · **Environment & interface:** {GUI / command line / both; locales} · **Mistakes & lost work:** {…}
- or "N/A — no user-facing interface" — the Critical Friend's V4b group runs only when this is not N/A

### Constraints & Risks
- {constraint 1}