# Bug-Fix Report Template

Save to `docs/devflow/bug-fixes/YYYY-MM-DD-{slug}-bugfix.md`:

```markdown
# Bug-Fix Report: {Title}

**Date:** YYYY-MM-DD
**Agent:** DevFlow Bug-Fixer 🩹
**Severity:** {Critical | High | Medium | Low}

## Bug Report

**Error:** `{error message or description}`
**Stack Trace:**

{paste stack trace}

**Steps to reproduce:** {description}

## Root Cause

**Affected file:** `{path/to/file}:{line}`
**Affected function:** `{functionName}`

**Causal chain:**
1. {Input / trigger condition}
2. {Processing step that fails}
3. {Result / observable error}

**Root cause (one sentence):** {The bug is caused by X in file:line because Y.}

## Reproduction Test

- **Test file:** `{path/to/test}`
- **Test name:** `{test name}`
- **Verify reproduction:** `{Test Command (single file)} {path}`

## Fix Applied

| File | Line | Change | Before | After |
|------|------|--------|--------|-------|
| `{file}` | {line} | {description} | `{old code}` | `{new code}` |

**Commit:** `fix({scope}): {description}`

## Verification

- **Reproduction test passes:** `{Test Command (single file)} {test path}`
- **Full suite:** `{Test Command}`

## Definition of Done

Verify each criterion captured during understanding (Step 1). Mark **Met** only when evidenced by the reproduction test, suite, or observed behavior.

| # | Criterion | Verify | Met? | Evidence |
|---|-----------|--------|:----:|----------|
| 1 | {e.g., reported error no longer occurs} | test — {the reproduction test's assertion, e.g. returns 200 instead of throwing} | ✅ / ❌ | {reproduction test · file:line} |
| 2 | {e.g., no regressions in related tests} | command — `{Test Command}` exits 0 | ✅ / ❌ | {evidence} |

**Result:** {N}/{M} criteria met. {If any ❌ → list what remains and why.}

## Pattern (for debug-patterns.md)

| Stack | Error Type | Root Cause Pattern | Fix Strategy |
|-------|------------|-------------------|--------------|
| {stack} | {error} | {pattern} | {strategy} |

## Critical Friend

- **Standards loaded:** security.md (always), design-principles.md (always), {standard}.md ({Apply when condition}), …
- **Findings:** {BLOCK/WARN/INFO list from Step 1.5, or "None"}
- **BLOCK decisions:** {accepted risk / revised approach with the user's reason, `assumption-risk` in CI/Autonomous, or "None"}

## Notes

{Any context, trade-offs, or follow-up recommendations}
```
