#!/usr/bin/env bash
# DevFlow Framework Self-Validation Script
# Verifies internal consistency of all skill files:
#   1. Unresolved {{...}} template variables
#   2. Broken cross-references between skill files
#   3. Missing required sections in SKILL.md files
#   4. Unreferenced files in shared/
#   5. Version header presence in standards
#   11. Skill ↔ prompt parity (every devflow-* skill has a mirror .prompt.md)
#   12. Standards integrity (no orphans, no duplicate numbering, mandatory
#       sections, lightweight citation-vs-content semantic check, Quick Card
#       and Critical Friend registration, documented count in README/AGENTS/
#       CONTRIBUTING)
#   13. Standalone enforcement matrix (init/lock check/scope/approval gate/
#       closing order per standalone agent)
#   14. Standards duplication (DRY) — flags near-identical prose lines shared
#       between two standards, outside the intentionally-shared Limited Scope
#       closing block
#   15. Multi-agent contract integrity — every agent a shared/ contract names
#       must actually reference the artifact it governs (the F60 class)
#   16. Finding evidence contract — rules.md defines Finding Evidence and
#       Behavioral Impact Severity once; no skill reinstates citation-only
#       findings or restates the severity table (F66/F67)
#   17. Review dimension load — no review subagent loads more than 5
#       standards; every review-checklist section has exactly one owning
#       subagent that exists (F70)
#   18. Standards loading & skip signals — the Reviewer loads standards by
#       domain via standards-loading.md, skip criteria use the Objective Diff
#       Signals, and no quick-card gate or self-assessed "mechanical" skip
#       criterion remains (F78/F83)
#   19. Review checklist single source — review-checklist.md declares no
#       severities, every check item names its source, and every
#       {standard}.md §N it cites exists (F82)
#   20. Framework memory contract — every knowledge-base reader loads the
#       framework memory; only devflow-ctl touches the store; documented
#       entry types/statuses match devflow-ctl (F97-F104)
#   22. Evidence & verification contracts — every phase that took a green on
#       trust calls `evidence check`; Stack Profile keys match devflow-ctl;
#       DoD templates ask for `→ verify:`; every {standard}.md §N cited
#       anywhere exists; `evidence run` asks in every snippet (F106-F112)
#   23. Review intake & knowledge contracts — no skill reads a PR with
#       `gh pr view --comments`; every escape an intake or close records names
#       its cycle; the closing write-backs sync the knowledge store and check
#       learnings.md; `pr watch start|stop` asks in every snippet (F119-F126)
#
# Usage:
#   bash scripts/validate-framework.sh           # from repo root
#   bash scripts/validate-framework.sh --fix     # print fix hints
#
# Exit codes: 0 = OK, 1 = errors found

set -euo pipefail

SKILLS_DIR=".agents/skills"
ERRORS=0
WARNINGS=0
FIX_MODE=false

[[ "${1:-}" == "--fix" ]] && FIX_MODE=true

red()    { echo -e "\033[0;31m[ERROR]\033[0m $*"; }
yellow() { echo -e "\033[0;33m[WARN]\033[0m  $*"; }
green()  { echo -e "\033[0;32m[OK]\033[0m    $*"; }
header() { echo -e "\n\033[1m== $* ==\033[0m"; }

fail() { red "$@"; ((ERRORS++)) || true; }
warn() { yellow "$@"; ((WARNINGS++)) || true; }

# ── 1. Unknown / typo'd template variables ───────────────────────────────────
header "1. Template variable integrity"

# Known valid template variables (substituted by install.sh)
KNOWN_VARS=("SKILLS_DIR" "AGENTS_DIR" "PROMPTS_DIR" "INSTR_DIR")

while IFS= read -r file; do
  # Find all {{...}} usages
  while IFS= read -r match; do
    var_name=$(echo "$match" | grep -oE '\{\{[A-Z_]*\}\}' | head -1 | tr -d '{}')
    known=false
    for kv in "${KNOWN_VARS[@]}"; do
      [[ "$var_name" == "$kv" ]] && known=true && break
    done
    if ! $known; then
      fail "$file — unknown/typo template variable: {{${var_name}}}"
      $FIX_MODE && echo "       FIX: Valid variables are: $(printf '{{%s}} ' "${KNOWN_VARS[@]}")"
    fi
  done < <(grep -on "{{[A-Z_]*}}" "$file" 2>/dev/null | sed 's/^/Line /' || true)
# Skills AND prompts: a typo'd variable ({{SKILL_DIR}}) in a prompt installs
# literally into every editor, so prompts get the same check as skills.
done < <({ find "$SKILLS_DIR" -name "*.md" -type f; [[ -d .github/prompts ]] && find .github/prompts -name "*.prompt.md" -type f; } 2>/dev/null)

[[ $ERRORS -eq 0 ]] && green "All template variables use known names ({{SKILLS_DIR}}, etc.)"

# ── 2. Broken cross-references ───────────────────────────────────────────────
header "2. Broken cross-references (<{{SKILLS_DIR}}/...> links)"

# Use fd 3 for the outer file list to avoid stdin conflict with inner pipe
broken_refs=0
while IFS= read -r file <&3; do
  while IFS= read -r ref; do
    target="$SKILLS_DIR/$ref"
    if [[ ! -f "$target" ]]; then
      fail "$file → broken reference: <{{SKILLS_DIR}}/$ref> (file not found)"
      $FIX_MODE && echo "       FIX: create '$target' or update the reference path"
      ((broken_refs++)) || true
    fi
  done < <(grep -oE '<\{\{SKILLS_DIR\}\}/[^>]+>' "$file" 2>/dev/null | sed -e 's/^<{{SKILLS_DIR}}\///' -e 's/>$//' || true)
done 3< <(find "$SKILLS_DIR" -name "*.md" -type f)

# 2b. Prompts reference skills with backtick refs (`{{SKILLS_DIR}}/...`) — the
# same typo class ({{SKILL_DIR}}) would otherwise install literally into every
# editor without failing anything.
if [[ -d .github/prompts ]]; then
  while IFS= read -r file <&3; do
    while IFS= read -r ref; do
      target="$SKILLS_DIR/$ref"
      if [[ ! -f "$target" ]]; then
        fail "$file → broken backtick reference: \`{{SKILLS_DIR}}/$ref\` (file not found)"
        $FIX_MODE && echo "       FIX: create '$target' or update the reference path"
        ((broken_refs++)) || true
      fi
    done < <(grep -oE '`\{\{SKILLS_DIR\}\}/[^`]+`' "$file" 2>/dev/null | sed -e 's/^`{{SKILLS_DIR}}\///' -e 's/`$//' || true)
  done 3< <(find .github/prompts -name "*.prompt.md" -type f)
fi

[[ $broken_refs -eq 0 ]] && green "All cross-references resolve to existing files"

# ── 3. Required sections in SKILL.md files ───────────────────────────────────
header "3. Required sections in SKILL.md files"

REQUIRED_SECTIONS=("## Rules" "## Procedure")

while IFS= read -r skill_file; do
  for section in "${REQUIRED_SECTIONS[@]}"; do
    if ! grep -q "^${section}" "$skill_file" 2>/dev/null; then
      fail "$skill_file — missing required section: '$section'"
    fi
  done
done < <(find "$SKILLS_DIR" -name "SKILL.md" -not -path "*/shared/*" -type f)

# Check all SKILL.md files reference common rules
while IFS= read -r skill_file; do
  if ! grep -q "shared/rules.md" "$skill_file" 2>/dev/null; then
    warn "$skill_file — does not reference shared/rules.md"
  fi
done < <(find "$SKILLS_DIR" -name "SKILL.md" -not -path "*/shared/*" -type f)

[[ $ERRORS -eq 0 ]] && green "All SKILL.md files have required sections"

# ── 4. Unreferenced shared files ─────────────────────────────────────────────
header "4. Unreferenced files in shared/"

while IFS= read -r shared_file; do
  # rel is relative to SKILLS_DIR (e.g. "shared/critical-friend.md")
  rel="${shared_file#$SKILLS_DIR/}"
  basename_file=$(basename "$shared_file")
  # Search for any reference to this file across all skill files (exclude itself)
  if ! grep -rl "$basename_file" "$SKILLS_DIR" --include="*.md" 2>/dev/null | grep -qv "$(realpath "$shared_file" 2>/dev/null || echo "$shared_file")"; then
    warn "$rel — no other skill file references this file"
    $FIX_MODE && echo "       FIX: add a reference in the relevant SKILL.md or remove the file if unused"
  fi
done < <(find "$SKILLS_DIR/shared" -name "*.md" -not -name "CHANGELOG.md" -not -name "i18n-*.md" -type f)

# ── 5. Version headers in standards ──────────────────────────────────────────
header "5. Version headers in standards"

while IFS= read -r std_file; do
  if ! grep -q "^\*\*Version:\*\*\|^> \*\*Version:\*\*" "$std_file" 2>/dev/null; then
    fail "$std_file — missing version header (expected '> **Version:** X.Y.Z')"
  fi
  if ! grep -q "Severity Classification" "$std_file" 2>/dev/null; then
    warn "$std_file — missing '## Severity Classification' section"
    $FIX_MODE && echo "       FIX: add a Severity Classification section with BLOCK/WARN/INFO triggers"
  fi
done < <(find "$SKILLS_DIR/shared/standards" -name "*.md" -not -name "CHANGELOG.md" -type f)

[[ $ERRORS -eq 0 ]] && green "All standards have version headers"

# ── 6. Standalone skills with Critical Friend check ──────────────────────────
header "6. Standalone skills — Critical Friend check step"

# Standalone agents that handle user requests should have a critical friend check
STANDALONE_AGENTS=(
  "devflow-feature"
  "devflow-bug-fix"
  "devflow-refactor"
  "devflow-perf"
  "devflow-debug"
  "devflow-migrate"
)

for agent in "${STANDALONE_AGENTS[@]}"; do
  skill_file="$SKILLS_DIR/$agent/SKILL.md"
  if [[ -f "$skill_file" ]]; then
    if ! grep -qi "Critical Friend" "$skill_file" 2>/dev/null; then
      fail "$skill_file — missing Critical Friend check step"
      $FIX_MODE && echo "       FIX: add a Step 1.5 Critical Friend check referencing shared/critical-friend.md"
    fi
  else
    warn "Expected $skill_file — file not found (agent may have been removed)"
  fi
done

[[ $ERRORS -eq 0 ]] && green "All standalone agents have Critical Friend check"

# ── 7. Artifact paths consistency ────────────────────────────────────────────
header "7. Artifact path consistency"

# Each standalone agent should declare a canonical artifact path
# Portable map (no associative arrays — stock macOS bash is 3.2).
skill_artifact_path() {
  case "$1" in
    devflow-feature)   echo "docs/devflow/features/" ;;
    devflow-bug-fix)   echo "docs/devflow/bug-fixes/" ;;
    devflow-refactor)  echo "docs/devflow/refactors/" ;;
    devflow-architect) echo "docs/devflow/specs/" ;;
    devflow-plan)      echo "docs/devflow/plans/" ;;
    devflow-review)    echo "docs/devflow/reviews/" ;;
    *) return 1 ;;
  esac
}

for agent in devflow-feature devflow-bug-fix devflow-refactor devflow-architect devflow-plan devflow-review; do
  skill_file="$SKILLS_DIR/$agent/SKILL.md"
  expected_path="$(skill_artifact_path "$agent")"
  if [[ -f "$skill_file" ]]; then
    if ! grep -q "$expected_path" "$skill_file" 2>/dev/null; then
      warn "$skill_file — expected artifact path '$expected_path' not found in skill"
    fi
  fi
done

[[ $WARNINGS -eq 0 && $ERRORS -eq 0 ]] && green "Artifact paths look consistent"

# ── 8. devflow-ctl integrity ─────────────────────────────────────────────────
header "8. devflow-ctl integrity"

CTL="$SKILLS_DIR/shared/bin/devflow-ctl"

if [[ ! -f "$CTL" ]]; then
  fail "shared/bin/devflow-ctl — script not found"
elif [[ ! -x "$CTL" ]]; then
  fail "shared/bin/devflow-ctl — not executable (run: chmod +x $CTL)"
  $FIX_MODE && echo "       FIX: chmod +x $CTL"
elif ! bash -n "$CTL" 2>/dev/null; then
  fail "shared/bin/devflow-ctl — bash syntax check failed (bash -n)"
else
  green "devflow-ctl exists, is executable, and passes bash -n"
fi

# Every `devflow-ctl <subcommand>` referenced in skill files must exist in the CLI dispatcher.
if [[ -f "$CTL" ]]; then
  # Portable (no grep -P, no \K — stock macOS grep lacks both).
  # Order matters: split alternatives into lines FIRST, then strip spaces/tabs
  # (never [:space:], which would also eat the newlines just created).
  VALID_SUBCOMMANDS=$(awk '/^case "\$CMD" in/,/^esac/' "$CTL" | grep -oE '^[[:space:]]+[a-z][a-z0-9_-]*(\|[a-z-]+)*\)' | tr '|' '\n' | tr -d ' \t' | tr -d ')')
  bad_refs=0
  while IFS= read -r file <&3; do
    while IFS= read -r sub; do
      if ! grep -qx "$sub" <<<"$VALID_SUBCOMMANDS"; then
        fail "$file — references unknown devflow-ctl subcommand: '$sub'"
        ((bad_refs++)) || true
      fi
    done < <(grep -oE 'devflow-ctl [a-z][a-z0-9_-]+' "$file" 2>/dev/null | sed 's/^devflow-ctl //' | sort -u || true)
  done 3< <(find "$SKILLS_DIR" -name "*.md" -type f)
  [[ $bad_refs -eq 0 ]] && green "All devflow-ctl subcommand references in skills are valid"
fi

# ── 9. Editor profile permissions ────────────────────────────────────────────
header "9. Editor profile permissions"

PROFILES_DIR="editor-profiles"

if [[ -d "$PROFILES_DIR" ]]; then
  for profile in "$PROFILES_DIR"/*.yaml; do
    [[ -f "$profile" ]] || continue
    strategy=$(awk '/^permissions:/{f=1;next} f&&/^[^ ]/{f=0} f&&/^  strategy:/{sub(/^  strategy: */,"");sub(/^["'"'"']/,"");sub(/["'"'"']$/,"");print;exit}' "$profile")
    if [[ -z "$strategy" ]]; then
      fail "$profile — missing permissions.strategy (none|manual|json-merge)"
      $FIX_MODE && echo "       FIX: add a 'permissions:' section with 'strategy: none|manual|json-merge'"
      continue
    fi
    case "$strategy" in
      none) ;;
      manual)
        note=$(awk '/^permissions:/{f=1;next} f&&/^[^ ]/{f=0} f&&/^  manual_note:/{print "x";exit}' "$profile")
        [[ -z "$note" ]] && warn "$profile — strategy 'manual' without manual_note (nothing will be shown to the user)"
        ;;
      json-merge)
        snippet=$(awk '/^permissions:/{f=1;next} f&&/^[^ ]/{f=0} f&&/^  snippet:/{sub(/^  snippet: */,"");sub(/^["'"'"']/,"");sub(/["'"'"']$/,"");print;exit}' "$profile")
        config=$(awk '/^permissions:/{f=1;next} f&&/^[^ ]/{f=0} f&&/^  config_file:/{print "x";exit}' "$profile")
        if [[ -z "$snippet" || -z "$config" ]]; then
          fail "$profile — strategy 'json-merge' requires both snippet and config_file"
        elif [[ ! "$snippet" =~ ^[A-Za-z0-9_.-]+\.json$ ]]; then
          fail "$profile — refusing unsafe snippet name '$snippet' (must be a plain *.json basename, no path)"
        elif [[ ! -f "$PROFILES_DIR/permissions/$snippet" ]]; then
          fail "$profile — permission snippet not found: $PROFILES_DIR/permissions/$snippet"
        elif command -v python3 >/dev/null 2>&1 && ! python3 -c "import json,sys; json.load(open(sys.argv[1]))" "$PROFILES_DIR/permissions/$snippet" 2>/dev/null; then
          fail "$PROFILES_DIR/permissions/$snippet — invalid JSON"
        elif command -v python3 >/dev/null 2>&1; then
          # Guardrail: no destructive/sensitive patterns in the allow tier, and
          # every rule written the way its editor actually evaluates it.
          # See editor-profiles/permissions/README.md for the tier model.
          guardrail_out=$(python3 - "$PROFILES_DIR/permissions/$snippet" <<'GUARDEOF'
import json, re, sys

FORBIDDEN = ["rm ", "rmdir", "git push", "--force", "--no-verify",
             "--amend", "sudo ", "chmod ", "chown ", "kill ", "pkill ",
             "killall", "npx", "pnpm add", "npm install", "npm i",
             "yarn add", "pip install", "pip3 install"]

with open(sys.argv[1]) as fh:
    data = json.load(fh)
data.pop("_devflow_retired", None)  # rules being removed, not installed

out = []
def destructive(pattern):
    low = pattern.lower()
    if any(bad in low for bad in FORBIDDEN):
        out.append(f"destructive pattern in the allow tier (move it to ask/deny): {pattern}")

# Prefix-match bypass: editors match the command prefix, so an allow entry for
# `grep *` also auto-approves `grep x; rm -rf y`, `grep x && curl … | sh` or
# `grep x > ~/.bashrc`. Flag allow-tier patterns containing shell
# metacharacters (none are legitimate in an allow entry).
# Note: `|` alone is regex alternation in /…/ entries (e.g. /^(a|b)/), so for
# regex entries only `||` (shell OR) is flagged; single `|` is still flagged
# in plain glob patterns where it can only be a shell pipe.
META_PLAIN = [";", "&&", "||", "$(", "`", ">", "|"]
META_REGEX = [";", "&&", "||", "$(", "`", ">"]
def chainable(pattern):
    meta = META_REGEX if pattern.startswith("/") else META_PLAIN
    if any(m in pattern for m in meta):
        out.append(f"chainable pattern in the allow tier (prefix match bypasses approval for chained/redirected commands — move it to ask/deny): {pattern}")

# Claude Code: permissions.{allow,ask,deny} are lists of Tool(pattern) rules.
perms = data.get("permissions", {})
for entry in perms.get("allow", []):
    destructive(entry)
    chainable(entry)
for tier in ("allow", "ask", "deny"):
    for entry in perms.get(tier, []):
        m = re.match(r"^(\w+)\((.*)\)$", entry)
        if not m:
            continue
        tool, arg = m.groups()
        # Only Edit(path) and Read(path) are consulted by file permission
        # checks; Claude Code ignores the others and warns at startup.
        if tool in ("Write", "NotebookEdit", "MultiEdit", "Glob"):
            out.append(f"{tier}: {entry} — Claude Code never consults {tool}(path) rules; use Edit(...) (or Read(...) for Glob)")
        # A single leading slash anchors at the settings file's directory, not
        # the filesystem root; $SKILLS_DIR expands to an absolute path.
        if tool in ("Read", "Edit") and (arg.startswith("$") or (arg.startswith("/") and not arg.startswith("//"))):
            out.append(f"{tier}: {entry} — a path starting with one '/' (or an absolute $VAR) is relative to the settings file; use '//abs/path' or '~/path'")

# opencode: permission.bash is a map pattern -> verdict where the LAST matching
# rule wins, so a broader allow after a narrower deny silently cancels it.
# Tiers must appear allow -> ask -> deny.
bash = data.get("permission", {}).get("bash", {})
rank = {"allow": 0, "ask": 1, "deny": 2}
seen_max = ("", -1)
misordered = []
for pattern, verdict in bash.items():
    if verdict == "allow":
        destructive(pattern)
        chainable(pattern)
    r = rank.get(verdict, -1)
    if r < seen_max[1]:
        misordered.append(pattern)
    elif r > seen_max[1]:
        seen_max = (pattern, r)
if misordered:
    first = misordered[0]
    out.append(f"permission.bash: {len(misordered)} rule(s) follow a stricter one (first: '{first}: {bash[first]}' after '{seen_max[0]}: {bash[seen_max[0]]}') — opencode applies the LAST matching rule, so a later allow cancels an earlier deny; order the map allow → ask → deny")

# VS Code: "chat.tools.terminal.autoApprove" (a flat, dotted settings key) is a
# map of regex -> true.
node = data.get("chat.tools.terminal.autoApprove")
if node is None:
    node = data
    for key in ("chat", "tools", "terminal", "autoApprove"):
        node = node.get(key, {}) if isinstance(node, dict) else {}
if isinstance(node, dict):
    for regex, verdict in node.items():
        if verdict is True:
            destructive(regex)
            chainable(regex)

print("\n".join(out))
GUARDEOF
          )
          if [[ -n "$guardrail_out" ]]; then
            while IFS= read -r line; do
              [[ -n "$line" ]] && fail "$PROFILES_DIR/permissions/$snippet — $line"
            done <<< "$guardrail_out"
          fi
        fi
        ;;
      *)
        fail "$profile — unknown permissions.strategy: '$strategy' (expected none|manual|json-merge)"
        ;;
    esac
  done
  # Every snippet must belong to a profile
  if [[ -d "$PROFILES_DIR/permissions" ]]; then
    for snip in "$PROFILES_DIR/permissions"/*.json; do
      [[ -f "$snip" ]] || continue
      if ! grep -q "snippet: *[\"']*$(basename "$snip")" "$PROFILES_DIR"/*.yaml 2>/dev/null; then
        warn "$snip — not referenced by any editor profile"
      fi
    done
  fi
  [[ $ERRORS -eq 0 ]] && green "All editor profiles declare a valid permissions strategy"

  # ── 9b. Editor profile capabilities ──────────────────────────────────────
  for profile in "$PROFILES_DIR"/*.yaml; do
    [[ -f "$profile" ]] || continue
    has_caps=$(awk '/^capabilities:/{print "x";exit}' "$profile")
    if [[ -z "$has_caps" ]]; then
      fail "$profile — missing capabilities section (see shared/environment-probe.md)"
      $FIX_MODE && echo "       FIX: add a 'capabilities:' section with subagents, vision, terminal, filesystem, runtime"
      continue
    fi
    for cap in subagents vision terminal filesystem runtime; do
      val=$(awk '/^capabilities:/{f=1;next} f&&/^[^ ]/{f=0} f&&/^  '"$cap"':/{sub(/^  '"$cap"': */,"");gsub(/["'"'"']/,"");print;exit}' "$profile")
      if [[ -z "$val" ]]; then
        fail "$profile — capabilities.$cap is missing (must be true or false)"
      elif [[ "$val" != "true" && "$val" != "false" ]]; then
        fail "$profile — capabilities.$cap must be 'true' or 'false' (got '$val')"
      fi
    done
  done
  [[ $ERRORS -eq 0 ]] && green "All editor profiles declare valid capabilities"
else
  warn "$PROFILES_DIR/ not found — skipping permissions check (run from the repo root)"
fi

# ── 10. Version sync (package.json ↔ package-lock.json ↔ CHANGELOG.md ↔ pinned examples)
header "10. Version sync"
VERSION_ERRORS_BEFORE=$ERRORS

if [[ -f package.json ]]; then
  # Prefer python3 for exact top-level parsing (sed head -1 breaks the day a
  # dependency or nested field precedes it); fall back to the legacy sed.
  if command -v python3 >/dev/null 2>&1; then
    PKG_VERSION=$(python3 -c "import json;print(json.load(open('package.json')).get('version',''))" 2>/dev/null)
  else
    PKG_VERSION=$(sed -n 's/^[[:space:]]*"version": *"\([^"]*\)".*/\1/p' package.json | head -1)
  fi
  if [[ -z "$PKG_VERSION" ]]; then
    fail "package.json — could not extract version"
  else
    # package-lock.json must carry the same version (top-level and root package entry)
    if [[ -f package-lock.json ]]; then
      if command -v python3 >/dev/null 2>&1; then
        LOCK_VERSION=$(python3 -c "import json;d=json.load(open('package-lock.json'));print(d.get('version','') or d.get('packages',{}).get('',{}).get('version',''))" 2>/dev/null)
      else
        LOCK_VERSION=$(sed -n 's/^[[:space:]]*"version": *"\([^"]*\)".*/\1/p' package-lock.json | head -1)
      fi
      if [[ "$LOCK_VERSION" != "$PKG_VERSION" ]]; then
        fail "package-lock.json version ($LOCK_VERSION) does not match package.json ($PKG_VERSION)"
        $FIX_MODE && echo "       FIX: update package-lock.json (npm install --package-lock-only)"
      fi
    fi
    # The released version must have a CHANGELOG entry
    if ! grep -q "^## \[$PKG_VERSION\]" CHANGELOG.md 2>/dev/null; then
      fail "CHANGELOG.md — no entry found for version $PKG_VERSION (package.json)"
      $FIX_MODE && echo "       FIX: add '## [$PKG_VERSION] — YYYY-MM-DD' to CHANGELOG.md or fix the package version"
    fi
    # Hardcoded versions in install.sh drift silently — forbid them
    if grep -qE "Installing v[0-9]+\.[0-9]+\.[0-9]+" install.sh 2>/dev/null; then
      fail "install.sh — hardcoded version string found (read it from package.json instead)"
    fi
    # Pinned-install examples (README, install.sh) name the current release:
    # a release that bumps package.json but not these sends users to the
    # previous tag (4.17.0 and 4.18.0 both shipped that way).
    while IFS= read -r hit; do
      [[ -n "$hit" ]] || continue
      pinned="$(grep -oE 'v[0-9]+\.[0-9]+\.[0-9]+' <<< "${hit#*:*:}" | head -1)"
      [[ "$pinned" == "v$PKG_VERSION" ]] \
        || fail "${hit%%:*}:$(cut -d: -f2 <<< "$hit") — pinned-install example names $pinned, but the release is v$PKG_VERSION (update it in the release commit)"
    done < <(grep -nE '(git (verify-tag|checkout) |DEVFLOW_REF=|signed tag \(e\.g\. )v[0-9]+\.[0-9]+\.[0-9]+' README.md install.sh 2>/dev/null || true)
    [[ $ERRORS -eq $VERSION_ERRORS_BEFORE ]] && green "package.json ($PKG_VERSION), package-lock.json, CHANGELOG.md and the pinned-install examples are in sync"
  fi
else
  warn "package.json not found — skipping version sync check (run from the repo root)"
fi

# ── 11. Skill ↔ prompt parity ────────────────────────────────────────────────
header "11. Skill ↔ prompt parity"

PROMPTS_DIR_CHECK=".github/prompts"

if [[ -d "$PROMPTS_DIR_CHECK" ]]; then
  parity_errors=0
  # Every devflow-* skill directory (plus the orchestrator "devflow") must have a mirror prompt.
  while IFS= read -r skill_dir; do
    name=$(basename "$skill_dir")
    prompt_file="$PROMPTS_DIR_CHECK/$name.prompt.md"
    if [[ ! -f "$prompt_file" ]]; then
      fail "$skill_dir — no mirror prompt found at $prompt_file"
      $FIX_MODE && echo "       FIX: create $prompt_file following the format of an existing prompt"
      ((parity_errors++)) || true
    fi
  done < <(find "$SKILLS_DIR" -maxdepth 1 -type d \( -name "devflow" -o -name "devflow-*" \))

  # Every devflow*.prompt.md must have a mirror skill directory.
  while IFS= read -r prompt_file; do
    name=$(basename "$prompt_file" .prompt.md)
    skill_dir="$SKILLS_DIR/$name"
    if [[ ! -d "$skill_dir" ]]; then
      fail "$prompt_file — no mirror skill directory found at $skill_dir"
      $FIX_MODE && echo "       FIX: create $skill_dir/SKILL.md or remove the orphaned prompt"
      ((parity_errors++)) || true
    fi
  done < <(find "$PROMPTS_DIR_CHECK" -maxdepth 1 -name "devflow*.prompt.md" -type f)

  [[ $parity_errors -eq 0 ]] && green "Every devflow-* skill has a mirror prompt and vice versa"
else
  warn "$PROMPTS_DIR_CHECK/ not found — skipping skill/prompt parity check (run from the repo root)"
fi

# ── 12. Standards integrity ──────────────────────────────────────────────────
header "12. Standards integrity"

STANDARDS_DIR="$SKILLS_DIR/shared/standards"
STD_ERRORS_BEFORE=$ERRORS

if [[ -d "$STANDARDS_DIR" ]]; then
  while IFS= read -r std_file; do
    std_name=$(basename "$std_file")

    # 12.1 — No orphans: every standard must be referenced by >=1 SKILL.md outside standards/.
    if ! grep -rl "$std_name" "$SKILLS_DIR" --include="SKILL.md" 2>/dev/null | grep -q .; then
      fail "$std_file — orphaned: no SKILL.md references '$std_name'"
      $FIX_MODE && echo "       FIX: link it from a relevant SKILL.md's Rules block, or remove it if unused"
    fi

    # 12.2 — Numbering: no duplicate "## N." headings.
    dup_numbers=$(sed -n 's/^## \([0-9][0-9]*\)\..*/\1/p' "$std_file" | sort | uniq -d || true)
    if [[ -n "$dup_numbers" ]]; then
      while IFS= read -r n; do
        fail "$std_file — duplicate section number '## $n.' (used more than once)"
      done <<< "$dup_numbers"
    fi

    # 12.3 — Mandatory sections.
    for required in "Severity Classification" "Code Review Checklist" "Applying This Standard with a Limited Scope"; do
      if ! grep -q "$required" "$std_file" 2>/dev/null; then
        fail "$std_file — missing mandatory section: '$required'"
        $FIX_MODE && echo "       FIX: add a '## N. $required' section"
      fi
    done
    # Phase sections (F79): a standard written only as a review checklist
    # reaches the code after it exists. Design-Time Decisions feeds the spec,
    # Implementation Self-Check the task. Mandatory for every standard.
    for required in "Design-Time Decisions" "Implementation Self-Check"; do
      if ! grep -qE "^## [0-9]+\. ${required}$" "$std_file" 2>/dev/null; then
        fail "$std_file — missing phase section: '$required' (F79)"
        $FIX_MODE && echo "       FIX: append '## N. $required' after the last section — never renumber existing sections"
      fi
    done
    if ! grep -qE '^\*\*Version:\*\*|^> \*\*Version:\*\*' "$std_file" 2>/dev/null; then
      fail "$std_file — missing version header (expected '> **Version:** X.Y.Z')"
    fi

    # 12.4 — Lightweight semantic citation check: a "(§N)" trigger should share a
    # significant word (>=5 letters, common words excluded) with the *body* of
    # section N it cites — not just its 2-3 word title, which is too sparse and
    # produces near-total false positives against real, on-topic citations.
    STOPWORDS_RE='^(their|there|these|those|which|where|while|about|would|could|should|being|other|after|before|within|without|every|always|never|applied|applies|applying|instead|through|between|because|standard|section|following|reviewed|generated)$'
    while IFS=$'\t' read -r sect_num sect_body; do
      [[ -z "$sect_num" ]] && continue
      body_words=$(tr 'A-Z' 'a-z' <<<"$sect_body" | grep -oE '[a-z]{5,}' | grep -vE "$STOPWORDS_RE" | sort -u || true)
      [[ -z "$body_words" ]] && continue
      while IFS= read -r ctx; do
        [[ -z "$ctx" ]] && continue
        ctx_words=$(tr 'A-Z' 'a-z' <<<"$ctx" | grep -oE '[a-z]{5,}' | grep -vE "$STOPWORDS_RE" || true)
        match=false
        while IFS= read -r w; do
          [[ -z "$w" ]] && continue
          if grep -qx "$w" <<<"$body_words"; then match=true; break; fi
        done <<< "$ctx_words"
        if ! $match; then
          warn "$std_file — citation '(§$sect_num)' shares no significant term with section §$sect_num's body: \"${ctx:0:80}...\""
        fi
      done < <(grep -oE "[^;.|]*\(§${sect_num}\)" "$std_file" 2>/dev/null || true)
    done < <(awk '
      /^## [0-9]+\./ {
        if (n != "") print n "\t" body;
        line = $0; sub(/^## /, "", line); split(line, parts, ".");
        n = parts[1]; body = "";
        next
      }
      { body = body " " $0 }
      END { if (n != "") print n "\t" body }
    ' "$std_file")

    # 12.5 — Registered in the Quick Card and critical-friend.md's scan table.
    if [[ -f "$SKILLS_DIR/shared/standards-quick-card.md" ]] && ! grep -q "$std_name" "$SKILLS_DIR/shared/standards-quick-card.md" 2>/dev/null; then
      warn "$std_file — not registered in standards-quick-card.md"
    fi
    if [[ -f "$SKILLS_DIR/shared/critical-friend.md" ]] && ! grep -q "$std_name" "$SKILLS_DIR/shared/critical-friend.md" 2>/dev/null; then
      warn "$std_file — not registered in critical-friend.md's scan table"
    fi
  done < <(find "$STANDARDS_DIR" -name "*.md" -not -name "CHANGELOG.md" -type f)

  # 12.6 — The documented standard count matches the library. It drifted to
  # "14" while the library grew to 20 (F118): every count in the public docs
  # must equal the number of standard files.
  STD_COUNT=$(find "$STANDARDS_DIR" -name "*.md" -not -name "CHANGELOG.md" -type f | wc -l | tr -d ' ')
  while IFS= read -r hit; do
    [[ -n "$hit" ]] || continue
    doc_count=$(grep -oE '[0-9]+ (engineering )?standards' <<< "${hit#*:*:}" | head -1 | grep -oE '^[0-9]+')
    [[ "$doc_count" == "$STD_COUNT" ]] \
      || fail "${hit%%:*}:$(cut -d: -f2 <<< "$hit") — documents $doc_count standards, but the library has $STD_COUNT"
  done < <(grep -nE '[0-9]+ (engineering )?standards' README.md AGENTS.md CONTRIBUTING.md 2>/dev/null || true)

  [[ $ERRORS -eq $STD_ERRORS_BEFORE ]] && green "All standards pass the integrity check (no orphans, no duplicate numbering, all mandatory sections present, documented count matches)"
else
  warn "$STANDARDS_DIR/ not found — skipping standards integrity check (run from the repo root)"
fi

# ── 13. Standalone enforcement matrix ────────────────────────────────────────
header "13. Standalone enforcement matrix"

# The 10 standalone agents (standalone-execution.md's canonical list).
STANDALONE_ALL=(
  "devflow-feature" "devflow-bug-fix" "devflow-refactor" "devflow-perf"
  "devflow-migrate" "devflow-contract" "devflow-docs" "devflow-templates"
  "devflow-tutorial" "devflow-reverse"
)
# Agents that write outside docs/devflow/ (real production/source files) — these
# must gate every edit through `devflow-ctl scope check`. The rest (perf is
# read-only by design; docs, templates, tutorial, reverse write only within
# docs/devflow/ or their own report) don't need it.
STANDALONE_WRITES_PRODUCTION=(
  "devflow-feature" "devflow-bug-fix" "devflow-refactor"
  "devflow-migrate" "devflow-contract"
)

_in_list() {
  local needle="$1"; shift
  local x
  for x in "$@"; do [[ "$x" == "$needle" ]] && return 0; done
  return 1
}

for agent in "${STANDALONE_ALL[@]}"; do
  skill_file="$SKILLS_DIR/$agent/SKILL.md"
  if [[ ! -f "$skill_file" ]]; then
    warn "Expected $skill_file — file not found (agent may have been removed)"
    continue
  fi

  if ! grep -q "devflow-ctl init" "$skill_file" 2>/dev/null; then
    fail "$skill_file — does not run 'devflow-ctl init' (session never initialized)"
  fi
  if ! grep -q "lock check" "$skill_file" 2>/dev/null; then
    fail "$skill_file — does not run 'devflow-ctl lock check' (F12: no lifecycle-conflict guard)"
  fi
  if _in_list "$agent" "${STANDALONE_WRITES_PRODUCTION[@]}"; then
    if ! grep -qE "scope check|scope impact" "$skill_file" 2>/dev/null; then
      fail "$skill_file — writes production files but has no 'devflow-ctl scope check' gate"
    fi
    if ! grep -qE '_confirmation`? \|' "$skill_file" 2>/dev/null; then
      fail "$skill_file — writes production files but has no approval-gate row"
    fi
  fi

  # Closing order (F01): the last 'lock release' must come after the
  # Auto-Invoke-Reviewer step and after the metrics-finalization step —
  # never before, or the session is gone before those steps can read it.
  reviewer_line=$(grep -niE 'Auto-Invoke Reviewer' "$skill_file" | head -1 | cut -d: -f1 || true)
  finalize_line=$(grep -niE 'Finalize .*metrics' "$skill_file" | tail -1 | cut -d: -f1 || true)
  release_line=$(grep -n 'lock release' "$skill_file" | tail -1 | cut -d: -f1 || true)
  if [[ -z "$release_line" ]]; then
    fail "$skill_file — no 'devflow-ctl lock release' found (session is never released)"
  else
    if [[ -n "$reviewer_line" && "$release_line" -lt "$reviewer_line" ]]; then
      fail "$skill_file — 'lock release' (line $release_line) comes before Auto-Invoke Reviewer (line $reviewer_line) — F01 closing-order violation"
    fi
    if [[ -n "$finalize_line" && "$release_line" -lt "$finalize_line" ]]; then
      fail "$skill_file — 'lock release' (line $release_line) comes before metrics finalization (line $finalize_line) — F01 closing-order violation"
    fi
  fi
done

[[ $ERRORS -eq 0 ]] && green "All standalone agents satisfy the enforcement matrix (init, lock check, scope, approval gate, closing order)"

# ── 14. Standards duplication (DRY) ──────────────────────────────────────────
header "14. Standards duplication (DRY)"

# Strips the shared Limited Scope section (the six-closed-coherence-reasons
# paragraph is intentionally identical across every standard -- part of the
# three-zone scope model template, not an unresolved overlap) plus headings,
# tables, and blank lines, leaving only substantial prose lines. Only that
# section is skipped: sections appended after it (Design-Time Decisions,
# Implementation Self-Check) are still checked.
_std_dup_lines() {
  awk '/^## [0-9]+\. Applying This Standard with a Limited Scope/{skip=1; next} /^## [0-9]+\. /{skip=0} !skip{print}' "$1" \
    | grep -vE '^#|^[[:space:]]*$|^\|' \
    | awk 'length($0) >= 80'
}

if [[ -d "$STANDARDS_DIR" ]]; then
  _STD_FILES=""
  while IFS= read -r _f; do
    _STD_FILES="$_STD_FILES
$_f"
  done < <(find "$STANDARDS_DIR" -name "*.md" -not -name "CHANGELOG.md" -type f | sort)
  _STD_FILES="$(echo "$_STD_FILES" | sed '/^$/d')"
  dup_warnings=0
  while IFS= read -r a; do
    [[ -z "$a" ]] && continue
    _after_a=0
    while IFS= read -r b; do
      [[ -z "$b" ]] && continue
      if [[ $_after_a -eq 1 ]]; then
        while IFS= read -r line; do
          [[ -z "$line" ]] && continue
          # `--`: nearly every prose line in a standard is a "- " bullet, which
          # grep would otherwise parse as an option and fail silently (2>/dev/null)
          # -- leaving every bullet uncompared since this check was written.
          if grep -qxF -- "$line" "$b" 2>/dev/null; then
            warn "$(basename "$a") and $(basename "$b") share a near-identical line — possible unresolved DRY overlap (see standards-dry-policy.md): \"${line:0:90}...\""
            ((dup_warnings++)) || true
          fi
        done < <(_std_dup_lines "$a")
      fi
      [[ "$b" == "$a" ]] && _after_a=1
    done <<< "$_STD_FILES"
  done <<< "$_STD_FILES"
  [[ $dup_warnings -eq 0 ]] && green "No unresolved duplication found between standards"
else
  warn "$STANDARDS_DIR/ not found — skipping standards duplication check (run from the repo root)"
fi

# ── 15. Multi-agent contract integrity ───────────────────────────────────────
header "15. Multi-agent contract integrity"

# Checks 1-14 are structural: headings, template variables, cross-references,
# numbering, mandatory sections, lexical duplication. None of them verifies that
# a *behavioural* contract declared in shared/ is actually honoured by the
# agents it names.
#
# F60 is what that costs. `shared/traceability-matrix.md` declared a four-step
# chain of custody -- Planner writes, Implementer updates, Reviewer validates,
# Finalizer reports -- while devflow-implement/SKILL.md and
# devflow-review/SKILL.md contained zero references to the file. Half the
# contract was fiction and all 14 checks were green.
#
# A shared/ document opts into this check by naming the artifact it governs
# directly above its participant list:
#
#   **Contract artifact:** `docs/devflow/session/{slug}/traceability.md`
#   **Written by:** Planner (initial generation from spec + plan)
#   **Updated by:** Implementer (file paths + status per task)
#
# Discovery is driven by that line, not by a hardcoded file list (the reason
# §13's per-agent matrix could never be reused): a new contract is covered the
# moment someone writes one.

# Declared agent name -> skill directory. An unmapped name is an ERROR rather
# than a skip: a typo like "Reviewr" would otherwise silently disable
# enforcement for that participant, which is the exact failure mode this check
# exists to close.
_contract_skill_dir() {
  case "$1" in
    Orchestrator) echo "devflow" ;;
    Planner)      echo "devflow-plan" ;;
    Implementer)  echo "devflow-implement" ;;
    Reviewer)     echo "devflow-review" ;;
    Finalizer)    echo "devflow-finalize" ;;
    Architect)    echo "devflow-architect" ;;
    Brainstormer) echo "devflow-brainstorm" ;;
    Debugger)     echo "devflow-debug" ;;
    *)            echo "" ;;
  esac
}

# The stable fragment of the artifact's basename -- what a SKILL.md would have
# to name -- with the date and slug placeholders removed.
#   docs/devflow/session/{slug}/traceability.md        -> traceability.md
#   docs/devflow/metrics/YYYY-MM-DD-{slug}-metrics.md  -> metrics.md
_contract_token() {
  local t; t="$(basename "$1")"
  t="${t//YYYY-MM-DD/}"; t="${t//\{slug\}/}"; t="${t//\{date\}/}"
  # Removing adjacent placeholders leaves runs of separators ("--metrics.md"),
  # so collapse them before trimming -- a single ${t#-} would keep one.
  sed -E 's/-+/-/g; s/^-//; s/-$//' <<< "$t"
}

# Below this length a token stops discriminating and starts matching incidental
# prose, which would make the whole check pass by accident.
CONTRACT_TOKEN_MIN_LEN=6

SHARED_DIR="$SKILLS_DIR/shared"

if [[ -d "$SHARED_DIR" ]]; then
  contracts_found=0
  contract_errors=0

  while IFS= read -r contract_file; do
    [[ -n "$contract_file" ]] || continue
    ((contracts_found++)) || true

    artifact="$(grep -m1 '^\*\*Contract artifact:\*\*' "$contract_file" \
                | sed -E 's/^\*\*Contract artifact:\*\* *`?([^`]*)`?.*/\1/' || true)"
    if [[ -z "$artifact" ]]; then
      fail "$(basename "$contract_file") — '**Contract artifact:**' declared but no path could be parsed"
      $FIX_MODE && echo "       FIX: write the path in backticks, e.g. **Contract artifact:** \`docs/devflow/session/{slug}/traceability.md\`"
      ((contract_errors++)) || true
      continue
    fi

    token="$(_contract_token "$artifact")"
    if [[ ${#token} -lt $CONTRACT_TOKEN_MIN_LEN ]]; then
      fail "$(basename "$contract_file") — artifact token '$token' is too short (< $CONTRACT_TOKEN_MIN_LEN chars) to identify $artifact reliably"
      $FIX_MODE && echo "       FIX: give the artifact a distinctive basename, or the check cannot tell a real reference from incidental prose"
      ((contract_errors++)) || true
      continue
    fi

    participants=0
    while IFS= read -r decl_line; do
      [[ -n "$decl_line" ]] || continue
      # '**Updated by:** Implementer (file paths + status per task)' -> 'Implementer'
      agent="$(sed -E 's/^\*\*[A-Za-z ]+ by:\*\* *([A-Za-z]+).*/\1/' <<< "$decl_line")"
      [[ -n "$agent" ]] || continue
      ((participants++)) || true

      skill_dir="$(_contract_skill_dir "$agent")"
      if [[ -z "$skill_dir" ]]; then
        fail "$(basename "$contract_file") — declares participant '$agent', which maps to no known skill directory"
        $FIX_MODE && echo "       FIX: correct the name, or add '$agent' to _contract_skill_dir() in this script"
        ((contract_errors++)) || true
        continue
      fi

      skill_file="$SKILLS_DIR/$skill_dir/SKILL.md"
      if [[ ! -f "$skill_file" ]]; then
        fail "$(basename "$contract_file") — declares '$agent' ($skill_dir) but $skill_file does not exist"
        ((contract_errors++)) || true
        continue
      fi

      if ! grep -q "$token" "$skill_file" 2>/dev/null; then
        fail "$skill_dir/SKILL.md — declared in $(basename "$contract_file") as '$agent' for $artifact, but does not reference '$token' (F60-class: the contract names an agent that never touches the artifact)"
        $FIX_MODE && echo "       FIX: add the step that reads or writes $artifact to $skill_file, or remove '$agent' from the contract"
        ((contract_errors++)) || true
      fi
    done < <(grep -E '^\*\*[A-Za-z ]+ by:\*\*' "$contract_file" || true)

    if [[ $participants -eq 0 ]]; then
      fail "$(basename "$contract_file") — declares an artifact but names no participants ('**<Verb> by:** <Agent>')"
      ((contract_errors++)) || true
    fi
  done < <(grep -rl '^\*\*Contract artifact:\*\*' "$SHARED_DIR" --include='*.md' 2>/dev/null || true)

  if [[ $contracts_found -eq 0 ]]; then
    green "No multi-agent contract declarations found in $SHARED_DIR/ — nothing to verify"
  elif [[ $contract_errors -eq 0 ]]; then
    green "All $contracts_found declared multi-agent contract(s) are honoured by every participant they name"
  fi
else
  warn "$SHARED_DIR/ not found — skipping multi-agent contract check (run from the repo root)"
fi

# ── 16. Finding evidence contract ────────────────────────────────────────────
header "16. Finding evidence contract"
# F66/F67. rules.md used to say "Opinions without citations are not challenges;
# they are preferences", and every review/critical-friend document repeated a
# citation-only finding format. A defect no standard covers — an inverted
# condition, a state never reset, a side effect performed twice — had no valid
# form, so it was dropped. rules.md now defines two forms of evidence (citation
# or reproducible scenario) and a transversal Behavioral Impact Severity table.
#
# This check keeps it that way:
#   16.1 rules.md defines both sections, exactly once.
#   16.2 no other document restates the severity table under its own heading
#        (a second copy drifts — standards-dry-policy.md).
#   16.3 no document reinstates the citation-only phrasing that caused F66.
#        Per-standard "Always cite this file and section" lines are fine: they
#        govern how to cite *that* standard, not whether a finding needs one.

RULES_FILE="$SKILLS_DIR/shared/rules.md"
EVIDENCE_ERRORS_BEFORE=$ERRORS
LEGACY_CITATION_ONLY=(
  "Opinions without citations are not challenges"
  "Cite the specific section in every finding"
  "Present findings with standard citations"
  "every finding must reference \`{standard}.md"
)

if [[ -f "$RULES_FILE" ]]; then
  for heading in '^## Finding Evidence$' '^### Behavioral Impact Severity$'; do
    n="$(grep -cE "$heading" "$RULES_FILE" || true)"
    if [[ "$n" -ne 1 ]]; then
      fail "shared/rules.md — expected exactly one '${heading//[\^\$]/}' heading, found $n"
      $FIX_MODE && echo "       FIX: rules.md is the single definition of finding evidence and behavioral severity (F66/F67)"
    fi
  done

  while IFS= read -r f; do
    [[ "$f" == "$RULES_FILE" ]] && continue
    fail "${f#"$SKILLS_DIR"/} — restates the Behavioral Impact Severity table under its own heading; reference rules.md → Behavioral Impact Severity instead"
  done < <(grep -rlE '^#+ .*Behavioral Impact Severity' "$SKILLS_DIR" --include='*.md' 2>/dev/null || true)

  for phrase in "${LEGACY_CITATION_ONLY[@]}"; do
    while IFS= read -r hit; do
      [[ -n "$hit" ]] || continue
      fail "${hit#"$SKILLS_DIR"/} — citation-only finding rule ('${phrase}'): a defect no standard covers becomes unreportable (F66)"
      $FIX_MODE && echo "       FIX: accept a standard citation OR a reproducible scenario — reference rules.md → Finding Evidence"
    done < <(grep -rnF -- "$phrase" "$SKILLS_DIR" --include='*.md' 2>/dev/null | grep -v '/standards/CHANGELOG.md' | cut -d: -f1,2 || true)
  done

  [[ $ERRORS -eq $EVIDENCE_ERRORS_BEFORE ]] && green "Finding evidence is defined once in rules.md; no document restricts findings to standard citations"
else
  warn "$RULES_FILE not found — skipping finding evidence check (run from the repo root)"
fi

# ── 17. Review dimension load ────────────────────────────────────────────────
header "17. Review dimension load"
# F70. One review subagent used to carry nine standards plus plan compliance
# while the other two carried two each; the domains at the end of its list got
# the most superficial review. Two invariants keep the split from eroding:
#   17.1 no row of the Reviewer's dispatch tables links more than
#        REVIEW_MAX_STANDARDS distinct standards;
#   17.2 every check section in review-checklist.md is owned by exactly one
#        subagent in its Section Ownership table, and that subagent exists in
#        SKILL.md — a section nobody owns is a section nobody reviews.

REVIEW_SKILL="$SKILLS_DIR/devflow-review/SKILL.md"
REVIEW_CHECKLIST="$SKILLS_DIR/devflow-review/review-checklist.md"
REVIEW_MAX_STANDARDS=5
REVIEW_ERRORS_BEFORE=$ERRORS

if [[ -f "$REVIEW_SKILL" && -f "$REVIEW_CHECKLIST" ]]; then
  # 17.1 — dispatch rows look like: | **3 — Architecture & Design** | ... |
  while IFS= read -r row; do
    name="$(sed -E 's/^\| \*\*([^*]+)\*\*.*/\1/' <<< "$row")"
    # A row with no standard links (Correctness & Behavior, the Domain header)
    # makes grep exit 1, which pipefail + set -e would turn into an abort.
    n="$( { grep -oE 'shared/standards/[a-z-]+\.md' <<< "$row" || true; } | sort -u | wc -l)"
    if [[ "$n" -gt "$REVIEW_MAX_STANDARDS" ]]; then
      fail "devflow-review/SKILL.md — subagent '$name' loads $n standards (max $REVIEW_MAX_STANDARDS); split the dimension (F70)"
    fi
  done < <(grep -E '^\| \*\*[0-9]+[a-z]? — ' "$REVIEW_SKILL" || true)

  # 17.2 — check sections sit between the first "## Section Ownership" table
  # and the "## Review Document Template" heading.
  owners="$(awk '/^## Section Ownership/{f=1;next} f&&/^## /{exit} f&&/^\| [^|-]/' "$REVIEW_CHECKLIST" \
            | grep -v '^| Section |' || true)"
  sections="$(awk '/^## Review Document Template/{exit} /^##+ /' "$REVIEW_CHECKLIST" \
              | sed -E 's/^#+ //; s/ \*\(.*\)\*$//' \
              | grep -vE '^(Review Checklist|Section Ownership|How to Read This Checklist|Universal Checks.*)$' || true)"

  while IFS= read -r sec; do
    [[ -n "$sec" ]] || continue
    count="$(awk -F'|' -v s="$sec" '{gsub(/^ +| +$/,"",$2)} $2==s' <<< "$owners" | wc -l)"
    if [[ "$count" -ne 1 ]]; then
      fail "devflow-review/review-checklist.md — section '$sec' has $count owners in Section Ownership (expected exactly 1)"
    fi
  done <<< "$sections"

  while IFS='|' read -r _ sec owner _; do
    owner="$(sed -E 's/^ +| +$//g' <<< "$owner")"
    [[ -n "$owner" ]] || continue
    if ! grep -qF "| **${owner}**" "$REVIEW_SKILL"; then
      sec="$(sed -E 's/^ +| +$//g' <<< "$sec")"
      fail "devflow-review/review-checklist.md — section '$sec' is owned by '$owner', which is not a subagent in devflow-review/SKILL.md"
    fi
  done <<< "$owners"

  [[ $ERRORS -eq $REVIEW_ERRORS_BEFORE ]] && green "Every review subagent loads ≤ $REVIEW_MAX_STANDARDS standards and every checklist section has exactly one existing owner"
else
  warn "devflow-review SKILL.md or review-checklist.md not found — skipping review dimension load check (run from the repo root)"
fi

# ── 18. Standards loading & skip signals ─────────────────────────────────────
header "18. Standards loading & skip signals"
# F78. The Reviewer had four rules for the same decision: "load every domain in
# scope", a quick-card gate that loaded a standard only if a BLOCK red flag
# matched (so WARN rules — most of design and testing — were never read),
# inline-review criteria, and a standalone list that omitted seven standards.
# F83. Skip criteria for the inline review and the Verifier depended on the
# author judging its own change "mechanical".
#   18.1 shared/standards-loading.md and the Objective Diff Signals exist and
#        the Reviewer references the loading policy;
#   18.2 none of the legacy phrasings survive anywhere in the skills — the
#        Reviewer's quick-card gate (F78) and every other agent's "scan first,
#        load on demand / only when a red flag matches" (F77);
#   18.3 every standard has a row in standards-loading.md's signal table.

LOADING_POLICY="$SKILLS_DIR/shared/standards-loading.md"
ADAPTIVE_SKILLS="$SKILLS_DIR/shared/adaptive-skills.md"
LOADING_ERRORS_BEFORE=$ERRORS
LEGACY_LOADING_AND_SKIP=(
  "quick-card gate"
  "scan first, load on demand"
  "If a red flag matches"
  "red flag matches or"
  "full standard loaded when a red flag matches"
  "Changes are mechanical ("
  "The implementation is mechanical"
  "if changes are mechanical"
  "**Always:** SOLID"
)

if [[ -d "$SKILLS_DIR/shared" ]]; then
  if [[ ! -f "$LOADING_POLICY" ]]; then
    fail "shared/standards-loading.md — missing: the canonical rule for when a full standard is loaded (F78)"
  elif [[ -f "$REVIEW_SKILL" ]] && ! grep -q "standards-loading.md" "$REVIEW_SKILL"; then
    fail "devflow-review/SKILL.md — does not reference shared/standards-loading.md (F78)"
  fi

  # 18.3 — every standard has a domain-signal row, or no agent can decide to load it.
  if [[ -f "$LOADING_POLICY" && -d "$SKILLS_DIR/shared/standards" ]]; then
    while IFS= read -r std_file; do
      std_name="$(basename "$std_file")"
      if ! grep -qE "^\|.*\(\./standards/${std_name//./\\.}\)" "$LOADING_POLICY"; then
        fail "shared/standards-loading.md — no domain-signal row for $std_name: agents have no rule for when to load it (F77)"
      fi
    done < <(find "$SKILLS_DIR/shared/standards" -maxdepth 1 -name '*.md' ! -name 'CHANGELOG.md' | sort)
  fi

  if [[ -f "$ADAPTIVE_SKILLS" ]] && ! grep -qE '^### Objective Diff Signals$' "$ADAPTIVE_SKILLS"; then
    fail "shared/adaptive-skills.md — missing '### Objective Diff Signals': skip criteria have nothing objective to reference (F83)"
  fi

  for phrase in "${LEGACY_LOADING_AND_SKIP[@]}"; do
    while IFS= read -r hit; do
      [[ -n "$hit" ]] || continue
      fail "${hit#"$SKILLS_DIR"/} — legacy loading/skip rule ('${phrase}'): load by domain signal (standards-loading.md) and skip by Objective Diff Signals (F78/F83)"
    done < <(grep -rnF -- "$phrase" "$SKILLS_DIR" --include='*.md' 2>/dev/null | grep -v '/standards/CHANGELOG.md' | cut -d: -f1,2 || true)
  done

  [[ $ERRORS -eq $LOADING_ERRORS_BEFORE ]] && green "Every agent loads standards by domain signal, every standard has a signal row, and every skip criterion uses objective diff signals"
else
  warn "$SKILLS_DIR/shared not found — skipping standards loading check (run from the repo root)"
fi

# ── 19. Review checklist single source ───────────────────────────────────────
header "19. Review checklist single source"
# F82. review-checklist.md carried its own 🔴 BLOCK markers — seventeen of them —
# and some contradicted the standards they paraphrased (single responsibility
# was BLOCK there and WARN in solid.md; an inline modal was BLOCK there and had
# no trigger at all in ui-design.md). Two sources of truth for severity drift.
#   19.1 no severity marker or severity word in the check sections;
#   19.2 every check item names its source — a {standard}.md §N citation,
#        rules.md, the correctness guide, or *(plan)* — itself or via its
#        section's intro line;
#   19.3 every {standard}.md §N cited in the check sections exists.

CHECKLIST_ERRORS_BEFORE=$ERRORS
STANDARDS_DIR_19="$SKILLS_DIR/shared/standards"

if [[ -f "$REVIEW_CHECKLIST" ]]; then
  check_region="$(awk '/^## Universal Checks/{f=1} /^## Review Document Template/{f=0} f{print NR": "$0}' "$REVIEW_CHECKLIST")"

  # 19.1
  while IFS= read -r hit; do
    [[ -n "$hit" ]] || continue
    fail "devflow-review/review-checklist.md:${hit%%:*} — declares a severity; cite the rule's source and let its Severity Classification decide (F82)"
  done < <(grep -E '🔴|🟡|🟢|\b(BLOCK|WARN|INFO)\b' <<< "$check_region" || true)

  # 19.2 — an item is sourced by itself or by a non-item intro line of its section.
  while IFS= read -r hit; do
    [[ -n "$hit" ]] || continue
    fail "devflow-review/review-checklist.md:${hit%%:*} — check item names no source ({standard}.md §N, rules.md, correctness guide, or *(plan)*) (F82)"
  done < <(awk '
    function sourced(t) { return t ~ /\.md §[0-9]+/ || t ~ /rules\.md/ || t ~ /correctness-guide/ || t ~ /\*\(plan\)\*/ }
    /^#+ / { section_sourced = 0; next }
    /^- \[ \]/ { if (!sourced($0) && !section_sourced) print NR; next }
    { if (sourced($0)) section_sourced = 1 }
  ' <(awk '/^## Universal Checks/{f=1} /^## Review Document Template/{f=0} {print (f ? $0 : "")}' "$REVIEW_CHECKLIST") || true)

  # 19.3
  while IFS= read -r cite; do
    [[ -n "$cite" ]] || continue
    std="${cite%% *}"; num="${cite##*§}"
    if [[ ! -f "$STANDARDS_DIR_19/$std" ]]; then
      fail "devflow-review/review-checklist.md — cites '$cite' but $std does not exist"
    elif ! grep -qE "^## ${num}\. " "$STANDARDS_DIR_19/$std"; then
      fail "devflow-review/review-checklist.md — cites '$cite' but $std has no section §$num"
    fi
  done < <(grep -oE '[a-z-]+\.md §[0-9]+' <<< "$check_region" | grep -v '^rules\.md' | sort -u || true)

  [[ $ERRORS -eq $CHECKLIST_ERRORS_BEFORE ]] && green "review-checklist.md declares no severities, every check item names its source, and every cited section exists"
else
  warn "devflow-review/review-checklist.md not found — skipping checklist single-source check (run from the repo root)"
fi

# ── 20. Framework memory contract ────────────────────────────────────────────
header "20. Framework memory contract"
# F97-F104. The framework memory only works if every reader loads it the same
# way and nothing bypasses devflow-ctl:
#   20.1 every line that tells an agent to read the project knowledge base
#        also carries the Load Memory step (framework-memory.md + memory query)
#        — a reader that skips it is a reader that re-learns from zero;
#   20.2 no skill, shared doc or prompt outside framework-memory.md and
#        memory-conventions.md names the store's internals (its path, env var
#        or files) — agents reach the store only through devflow-ctl;
#   20.3 the entry types and statuses framework-memory.md documents are exactly
#        the ones devflow-ctl accepts, and every type has a Capture row.

MEMORY_ERRORS_BEFORE=$ERRORS
FM_DOC="$SKILLS_DIR/shared/framework-memory.md"
CTL_BIN="$SKILLS_DIR/shared/bin/devflow-ctl"

if [[ -f "$FM_DOC" ]]; then
  # 20.1
  while IFS= read -r hit; do
    [[ -n "$hit" ]] || continue
    file="${hit%%:*}"; rest="${hit#*:}"; line="${rest%%:*}"; text="${rest#*:}"
    if ! grep -q 'framework-memory\.md' <<< "$text" || ! grep -q 'memory query' <<< "$text"; then
      fail "${file#"$SKILLS_DIR"/}:$line — reads the knowledge base without the Load Memory step (framework-memory.md → Load Memory, 'devflow-ctl memory query')"
      $FIX_MODE && echo "       FIX: append 'Then **Load Memory** ([framework-memory.md](...) → Load Memory): \`devflow-ctl memory query --agent {agent} --stack {stack}\`' to the line"
    fi
  done < <(grep -rnE 'Read the knowledge base' --include='*.md' "$SKILLS_DIR" 2>/dev/null | grep 'learnings\.md' || true)

  # 20.2
  while IFS= read -r hit; do
    [[ -n "$hit" ]] || continue
    fail "${hit%%:*}:$(cut -d: -f2 <<< "$hit") — names the framework memory store's internals; reach it only through 'devflow-ctl memory' (framework-memory.md)"
  done < <(grep -rnE '\.local/share/devflow|DEVFLOW_HOME|memory/entries|friction\.log|escape-counts\.tsv|projects\.tsv|sightings\.tsv' \
             --include='*.md' "$SKILLS_DIR" .github/prompts 2>/dev/null \
           | grep -vE '^[^:]*(shared/framework-memory\.md|shared/memory-conventions\.md):' || true)

  # 20.3
  if [[ -f "$CTL_BIN" ]]; then
    for kind in type status; do
      if [[ "$kind" == status ]]; then var="MEMORY_STATUSES"; else var="MEMORY_TYPES"; fi
      ctl_list="$(sed -n "s/^${var}=\"\\(.*\\)\"/\\1/p" "$CTL_BIN" | tr ' ' '\n' | sed '/^$/d' | LC_ALL=C sort | paste -sd' ' -)"
      doc_list="$(sed -n "s/^${kind}: \\(.*\\)$/\\1/p" "$FM_DOC" | head -1 | tr '|' '\n' | sed 's/^ *//; s/ *$//; s/ *#.*//' | sed '/^$/d' | LC_ALL=C sort | paste -sd' ' -)"
      if [[ -z "$ctl_list" ]]; then
        fail "shared/bin/devflow-ctl — $var not found (framework memory ${kind}s)"
      elif [[ "$ctl_list" != "$doc_list" ]]; then
        fail "shared/framework-memory.md — entry ${kind}s '$doc_list' differ from devflow-ctl's $var '$ctl_list'"
      fi
    done
    for t in $(sed -n 's/^MEMORY_TYPES="\(.*\)"/\1/p' "$CTL_BIN"); do
      grep -qE "^\| \`$t\` \|" "$FM_DOC" \
        || fail "shared/framework-memory.md — entry type '$t' has no row in the Capture table (who records it, and when)"
    done
  fi

  [[ $ERRORS -eq $MEMORY_ERRORS_BEFORE ]] && green "Every knowledge-base reader loads the framework memory, only devflow-ctl touches the store, and its types and statuses match devflow-ctl"
else
  warn "shared/framework-memory.md not found — skipping framework memory contract check"
fi

header "21. Handoff contracts (single writer, guarded invokes, no prose limits)"
# F105+. Three sources of truth compete (prose ↔ devflow-ctl ↔ validator).
# devflow-ctl wins for limits/formats/states; prose only cites it:
#   21.1 no literal caps in prose — `(limit N)` / `limit is|of N` in skills or
#        prompts drifts from iterate_default_max (the "limit 3, not the 2 this
#        used to say in prose" class). Behavioral phrasing without a digit
#        ("exit 1 (limit exceeded)") is fine;
#   21.2 any lifecycle skill that invokes another devflow-* agent must branch
#        lifecycle vs standalone (dual-context invokes ran twice);
#   21.3 every `iterate check <loop>` referenced in prose exists in devflow-ctl
#        and names a loop iterate_default_max knows.

HANDOFF_ERRORS_BEFORE=$ERRORS

# 21.1
while IFS= read -r hit; do
  [[ -n "$hit" ]] || continue
  fail "${hit%%:*}:$(cut -d: -f2 <<< "$hit") — literal iteration cap in prose ('$(cut -d: -f3- <<< "$hit" | head -c 80)') — cite devflow-ctl's iterate_default_max instead of duplicating the number"
done < <(grep -rnE '\(limit [0-9]|limit (is|of) [0-9]' --include='SKILL.md' "$SKILLS_DIR" .github/prompts 2>/dev/null | grep -v 'iterate_default_max' || true)

# 21.2
for dual in devflow-architect devflow-implement; do
  f="$SKILLS_DIR/$dual/SKILL.md"
  [[ -f "$f" ]] || continue
  if grep -qE '[Ii]nvoke `devflow-' "$f"; then
    grep -qi 'standalone' "$f" || fail "$dual/SKILL.md — invokes another agent but has no Standalone branch (dual-context invoke runs twice in a lifecycle cycle)"
    grep -qiE 'lifecycle|cycle mode' "$f" || fail "$dual/SKILL.md — invokes another agent but has no lifecycle/cycle branch (dual-context invoke runs twice in a lifecycle cycle)"
  fi
done

# 21.3
CTL_21="$SKILLS_DIR/shared/bin/devflow-ctl"
if [[ -f "$CTL_21" ]] && grep -q '"${1:-}" == "check"' "$CTL_21"; then
  known_loops="$(sed -n '/^iterate_default_max()/,/^}/p' "$SKILLS_DIR/shared/bin/devflow-ctl" | grep -oE '[a-z_]+\)' | tr -d ')' | paste -sd' ' -)"
  while IFS= read -r hit; do
    [[ -n "$hit" ]] || continue
    loop="$(grep -oE 'iterate check [a-z_]+' <<< "$hit" | awk '{print $3}')"
    [[ -n "$loop" ]] || continue
    grep -qw "$loop" <<< "$known_loops" \
      || fail "${hit%%:*}:$(cut -d: -f2 <<< "$hit") — 'iterate check $loop' names a loop iterate_default_max does not know (known: $known_loops)"
  done < <(grep -rnE 'iterate check [a-z_]+' --include='SKILL.md' "$SKILLS_DIR" 2>/dev/null || true)
elif [[ -f "$CTL_21" ]] && grep -q 'cmd_iterate' "$CTL_21"; then
  fail "shared/bin/devflow-ctl — cmd_iterate has no read-only 'check' mode (non-owning agents must consult remaining attempts without consuming them)"
fi

[[ $ERRORS -eq $HANDOFF_ERRORS_BEFORE ]] && green "Iteration limits live in devflow-ctl (no prose literals), dual-context invokes branch lifecycle/standalone, and every 'iterate check' names a known loop"

header "22. Evidence & verification contracts (evidence gates, Stack Profile keys, DoD verify, citations)"
# Wave 23 (F106–F112). What makes a green verifiable must stay wired:
#   22.1 once devflow-ctl has `evidence`, every phase that used to take a green
#        on trust calls `evidence check` — Implementer, Finalizer, Reviewer and
#        standalone-execution.md (the standalone agents inherit it there);
#   22.2 every Stack Profile key `evidence` reads exists as a row of the
#        canonical Stack Profile table, and Format Command carries {files};
#   22.3 every questions template with a Definition of Done asks for
#        `→ verify:` — the format `artifacts check context` enforces;
#   22.4 every `{standard}.md §N` cited in a skill, shared doc or prompt names
#        a section that exists (a renumbered or invented section is a dead
#        rule the agent cannot load);
#   22.5 `evidence run` asks in every permission snippet: `devflow-ctl *` is
#        auto-approved, and it runs the project's commands.

EVIDENCE_ERRORS_BEFORE=$ERRORS
CTL_22="$SKILLS_DIR/shared/bin/devflow-ctl"

if [[ -f "$CTL_22" ]] && grep -q '^cmd_evidence()' "$CTL_22"; then
  # 22.1
  for gate_file in devflow-implement/SKILL.md devflow-finalize/SKILL.md devflow-review/SKILL.md shared/standalone-execution.md; do
    f="$SKILLS_DIR/$gate_file"
    [[ -f "$f" ]] || continue
    grep -q 'evidence check' "$f" \
      || fail "$gate_file — never calls 'devflow-ctl evidence check': a green reaches this phase as a claim instead of a record"
  done

  # 22.2
  MC_22="$SKILLS_DIR/shared/memory-conventions.md"
  if [[ -f "$MC_22" ]]; then
    while IFS= read -r key; do
      [[ -n "$key" ]] || continue
      grep -qF "| **$key** |" "$MC_22" \
        || fail "shared/memory-conventions.md — Stack Profile has no '$key' row, but devflow-ctl evidence reads it"
    done < <(sed -n '/^_evidence_key()/,/^}/p' "$CTL_22" | grep -oE 'echo "[A-Za-z ]+ Command"' | sed 's/^echo "//; s/"$//')
    if grep -qF '| **Format Command** |' "$MC_22" && ! grep -F '| **Format Command** |' "$MC_22" | grep -qF '{files}'; then
      fail "shared/memory-conventions.md — the Format Command row does not mention the {files} placeholder evidence run requires"
    fi
  fi

  # 22.5
  for snip in "$PROFILES_DIR"/permissions/*.json; do
    [[ -f "$snip" ]] || continue
    command -v python3 >/dev/null 2>&1 || break
    snip_out=$(python3 - "$snip" <<'PYEOF'
import json, sys
d = json.load(open(sys.argv[1]))
d.pop("_devflow_retired", None)
problems = []
perms = d.get("permissions", {})
if any("devflow-ctl" in e for e in perms.get("allow", [])):
    if not any("evidence run" in e for e in perms.get("ask", [])):
        problems.append("permissions.ask has no 'devflow-ctl evidence run' rule while devflow-ctl is allowed")
bash = d.get("permission", {}).get("bash", {})
if any("devflow-ctl" in k and v == "allow" for k, v in bash.items()):
    if not any("evidence run" in k and v == "ask" for k, v in bash.items()):
        problems.append("permission.bash has no 'devflow-ctl evidence run': ask rule while devflow-ctl is allowed")
auto = d.get("chat.tools.terminal.autoApprove", {})
if any("devflow-ctl" in k and v is True for k, v in auto.items()):
    if not any("evidence" in k and v is False for k, v in auto.items()):
        problems.append("autoApprove has no false rule for 'devflow-ctl evidence run' while devflow-ctl is auto-approved")
print("\n".join(problems))
PYEOF
)
    while IFS= read -r line; do
      [[ -n "$line" ]] && fail "$snip — $line (it runs the project's commands; editor-profiles/permissions/README.md)"
    done <<< "$snip_out"
  done
fi

# 22.3
while IFS= read -r qt; do
  [[ -n "$qt" ]] || continue
  dod_body="$(awk 'tolower($0) ~ /^#+ definition of done/ { f = 1; next } f && /^#+ / { f = 0 } f' "$qt")"
  [[ -n "$(tr -d '[:space:]' <<< "$dod_body")" ]] || continue
  grep -qF -- '→ verify:' <<< "$dod_body" \
    || fail "${qt#"$SKILLS_DIR"/} — Definition of Done criteria without '→ verify: test|command|manual — {observable}' (devflow-ctl artifacts check context rejects them)"
done < <(find "$SKILLS_DIR" -name 'questions-template.md' 2>/dev/null | LC_ALL=C sort)

# 22.4
if [[ -d "$SKILLS_DIR/shared/standards" ]]; then
  while IFS= read -r hit; do
    [[ -n "$hit" ]] || continue
    loc="${hit%%:*}"; rest="${hit#*:}"; lineno="${rest%%:*}"; cite="${rest#*:}"
    std="${cite%% *}"; sec="${cite##*§}"
    [[ -f "$SKILLS_DIR/shared/standards/$std" ]] || continue
    grep -qE "^## $sec\. " "$SKILLS_DIR/shared/standards/$std" \
      || fail "$loc:$lineno — cites '$cite', but $std has no section $sec"
  done < <(grep -rnoE '\b[a-z-]+\.md §[0-9]+' "$SKILLS_DIR" .github/prompts --include='*.md' 2>/dev/null | grep -v '/standards/CHANGELOG.md' || true)
fi

[[ $ERRORS -eq $EVIDENCE_ERRORS_BEFORE ]] && green "Evidence gates are wired, Stack Profile keys match devflow-ctl, DoD templates ask for → verify:, every standard citation resolves, and evidence run asks before running"


header "23. Review intake & knowledge contracts (PR comments, escape slugs, knowledge store, pr watch)"
# Wave 25 (F119–F126). What brings an external review and a cycle's lessons
# back must stay wired:
#   23.1 no skill, shared doc or prompt tells the agent to read a PR with
#        `gh pr view … --comments` — it omits inline threads, where reviewers
#        put findings and authors record decisions (a line explaining exactly
#        that is the one allowed mention);
#   23.2 every `devflow-ctl escape add` the Reviewer, the Finalizer or the
#        standalone close runs carries `--slug` — without it the escape counts
#        against no cycle, and no metric ever sees it;
#   23.3 once devflow-ctl keeps the project knowledge store, every closing
#        write-back (Finalizer, standalone-execution.md, Intake Mode) runs
#        `knowledge sync` and `artifacts check learnings`;
#   23.4 once devflow-ctl has `pr watch`, its start and stop ask in every
#        permission snippet — they schedule a job on the user's machine.

INTAKE_ERRORS_BEFORE=$ERRORS
CTL_23="$SKILLS_DIR/shared/bin/devflow-ctl"

# 23.1
while IFS= read -r hit; do
  [[ -n "$hit" ]] || continue
  grep -qiE 'not enough|omits' <<< "$hit" && continue
  loc="${hit%%:*}"; rest="${hit#*:}"; lineno="${rest%%:*}"
  fail "$loc:$lineno — reads a PR with 'gh pr view --comments', which omits inline review threads; use 'devflow-ctl pr poll' / 'pr show' (devflow-review/SKILL.md → Intake Mode)"
done < <(grep -rnE 'gh pr view[^`]*--comments' "$SKILLS_DIR" .github/prompts --include='*.md' 2>/dev/null | grep -v '/standards/CHANGELOG.md' || true)

# 23.2
for f23 in devflow-review/SKILL.md devflow-finalize/SKILL.md shared/standalone-execution.md; do
  [[ -f "$SKILLS_DIR/$f23" ]] || continue
  while IFS= read -r hit; do
    [[ -n "$hit" ]] || continue
    grep -qF -- '--slug' <<< "$hit" && continue
    fail "$f23:${hit%%:*} — 'devflow-ctl escape add' without --slug: the escape would count against no cycle"
  done < <(grep -noE '`devflow-ctl escape add[^`]*`' "$SKILLS_DIR/$f23" 2>/dev/null || true)
done

# 23.3
if [[ -f "$CTL_23" ]] && grep -q '^_kn_sync()' "$CTL_23"; then
  for f23 in devflow-finalize/SKILL.md shared/standalone-execution.md devflow-review/SKILL.md; do
    [[ -f "$SKILLS_DIR/$f23" ]] || continue
    for need in 'knowledge sync' 'artifacts check learnings'; do
      grep -qF "$need" "$SKILLS_DIR/$f23" \
        || fail "$f23 — never runs 'devflow-ctl $need': the cycle's lessons may stay in a learnings.md that does not survive the branch"
    done
  done
fi

# 23.4
if [[ -f "$CTL_23" ]] && grep -q '^_pr_watch()' "$CTL_23" && command -v python3 >/dev/null 2>&1; then
  for snip in "$PROFILES_DIR"/permissions/*.json; do
    [[ -f "$snip" ]] || continue
    snip_out=$(python3 - "$snip" <<'PYEOF'
import json, sys
d = json.load(open(sys.argv[1]))
d.pop("_devflow_retired", None)
problems = []
for sub in ("start", "stop"):
    perms = d.get("permissions", {})
    if any("devflow-ctl" in e for e in perms.get("allow", [])):
        if not any("pr watch " + sub in e for e in perms.get("ask", [])):
            problems.append("permissions.ask has no 'devflow-ctl pr watch %s' rule while devflow-ctl is allowed" % sub)
    bash = d.get("permission", {}).get("bash", {})
    if any("devflow-ctl" in k and v == "allow" for k, v in bash.items()):
        if not any("pr watch " + sub in k and v == "ask" for k, v in bash.items()):
            problems.append("permission.bash has no 'devflow-ctl pr watch %s': ask rule while devflow-ctl is allowed" % sub)
    auto = d.get("chat.tools.terminal.autoApprove", {})
    if any("devflow-ctl" in k and v is True for k, v in auto.items()):
        if not any("watch" in k and sub in k and v is False for k, v in auto.items()):
            problems.append("autoApprove has no false rule for 'devflow-ctl pr watch %s' while devflow-ctl is auto-approved" % sub)
print("\n".join(problems))
PYEOF
)
    while IFS= read -r line; do
      [[ -n "$line" ]] && fail "$snip — $line (it schedules a job on the user's machine; editor-profiles/permissions/README.md)"
    done <<< "$snip_out"
  done
fi

[[ $ERRORS -eq $INTAKE_ERRORS_BEFORE ]] && green "PRs are read with their inline threads, every recorded escape names its cycle, closing write-backs sync the knowledge store, and pr watch start/stop ask before scheduling"

# ── 24. Validation Gate dispatch contract ────────────────────────────────────
header "24. Validation Gate dispatch contract"
# F146–F148, F153. The Validation Gate runs as dimensions defined once in
# devflow/validation-gate.md. Its invariants mirror the Reviewer's (§17):
#   24.1 no dimension or group row links more than VG_MAX_STANDARDS standards;
#   24.2 every item of the Validation Gate checklist (artifact-checklist.md)
#        has exactly one owner in Section Ownership, and the owner is the
#        Orchestrator or a dimension that exists;
#   24.3 every dimension row keeps the conversation and the source code out
#        of what it reads (fresh context; no code exploration — cost control);
#   24.4 the Orchestrator's Step 2 references validation-gate.md and does not
#        redefine the dimensions;
#   24.5 dimension rows name the request artifact only in the abstract, never
#        context.md — so another caller can reuse them;
#   24.6 the report is written by a Synthesizer subagent whose row keeps the
#        conversation and the source code out, and Step 2 hands synthesis to it
#        — the findings and the report stay out of the Orchestrator's context,
#        which every later phase re-reads (F154);
#   24.7 every caller in The Request Artifact declares its mode, `full` or
#        `packed`; a `packed` caller needs the Packed Mode section with its
#        caps (5 standards per subagent, never more than 2 subagents), and the
#        Feature Agent's Step 1.5 must dispatch through it (F157);
#   24.8 the Feature Agent's fill-in brief (critical-friend-brief.md) exists
#        and Step 1.5 links it; it cites the Dimensions and Packed Mode
#        sections, which must exist; its caps match Packed Mode (5 standards
#        each, 8 findings, 10 lines); it lists every placeholder; and its
#        selection table names exactly the standards the dimension and group
#        rows link — so the brief cannot drift from the definition (F166);
#   24.9 a trigger the brief reads from the Understanding Summary must exist
#        there: when the selection table conditions a standard on the Context
#        of Use, the Feature Agent's questions template asks for it and its
#        summary template has a '### Context of Use' section (F174).

VG_FILE="$SKILLS_DIR/devflow/validation-gate.md"
VG_CHECKLIST="$SKILLS_DIR/shared/artifact-checklist.md"
VG_ORCH="$SKILLS_DIR/devflow/SKILL.md"
VG_MAX_STANDARDS=5
VG_ERRORS_BEFORE=$ERRORS

if [[ -f "$VG_FILE" && -f "$VG_CHECKLIST" ]]; then
  vg_rows="$(grep -E '^\| \*\*V[0-9]+[a-z]? — ' "$VG_FILE" || true)"
  [[ -n "$vg_rows" ]] || fail "devflow/validation-gate.md — no dimension rows ('| **V1 — …** |') found"

  while IFS= read -r row; do
    [[ -n "$row" ]] || continue
    name="$(sed -E 's/^\| \*\*([^*]+)\*\*.*/\1/' <<< "$row")"
    # 24.1
    n="$( { grep -oE 'shared/standards/[a-z-]+\.md' <<< "$row" || true; } | sort -u | wc -l)"
    if [[ "$n" -gt "$VG_MAX_STANDARDS" ]]; then
      fail "devflow/validation-gate.md — dimension '$name' loads $n standards (max $VG_MAX_STANDARDS); split it (F147)"
    fi
    # 24.3 and 24.5 apply to dimensions (5 columns), not to V4 group rows (3 columns).
    cols="$(awk -F'|' '{print NF-2}' <<< "$row")"
    if [[ "$cols" -ge 5 ]]; then
      dnr="$(awk -F'|' '{print $6}' <<< "$row")"
      grep -qi 'conversation' <<< "$dnr" \
        || fail "devflow/validation-gate.md — dimension '$name' does not keep the conversation out of its context (Does NOT read column; F146)"
      grep -qi 'source code' <<< "$dnr" \
        || fail "devflow/validation-gate.md — dimension '$name' does not keep source code out of its context (Does NOT read column; F149)"
    fi
    if grep -q 'context\.md' <<< "$row"; then
      fail "devflow/validation-gate.md — dimension '$name' names context.md; name 'the request artifact' and bind it in The Request Artifact table (F153)"
    fi
  done <<< "$vg_rows"

  # 24.2 — items are the '- [ ] **Item**' lines of the checklist's Validation
  # Gate section, up to its first subsection or the next section.
  vg_items="$(awk '/^## Validation Gate/{f=1;next} f&&/^##/{exit} f' "$VG_CHECKLIST" \
              | sed -nE 's/^- \[ \] \*\*([^*]+)\*\*.*/\1/p')"
  vg_owners="$(awk '/^## Section Ownership/{f=1;next} f&&/^## /{exit} f&&/^\| [^|-]/' "$VG_FILE" \
               | grep -v '^| Checklist item |' || true)"
  while IFS= read -r item; do
    [[ -n "$item" ]] || continue
    count="$(awk -F'|' -v s="$item" '{gsub(/^ +| +$/,"",$2)} $2==s' <<< "$vg_owners" | wc -l)"
    if [[ "$count" -ne 1 ]]; then
      fail "devflow/validation-gate.md — checklist item '$item' has $count owners in Section Ownership (expected exactly 1)"
    fi
  done <<< "$vg_items"
  while IFS='|' read -r _ item owner _; do
    owner="$(sed -E 's/^ +| +$//g' <<< "$owner")"
    [[ -n "$owner" && "$owner" != "Orchestrator" ]] || continue
    grep -qF "| **${owner}**" "$VG_FILE" \
      || fail "devflow/validation-gate.md — item '$(sed -E 's/^ +| +$//g' <<< "$item")' is owned by '$owner', which is not a dimension in its table"
  done <<< "$vg_owners"

  # 24.4
  if [[ -f "$VG_ORCH" ]]; then
    step2="$(awk '/^### Step 2 /{f=1;print;next} f&&/^### /{exit} f' "$VG_ORCH")"
    grep -q 'devflow/validation-gate\.md' <<< "$step2" \
      || fail "devflow/SKILL.md — Step 2 does not reference devflow/validation-gate.md"
    if grep -qE '^\| \*\*V[0-9]+[a-z]? — ' "$VG_ORCH"; then
      fail "devflow/SKILL.md — redefines Validation Gate dimensions; keep them only in devflow/validation-gate.md"
    fi
  fi

  # 24.6
  vs_row="$(grep -E '^\| \*\*Synthesizer\*\* \|' "$VG_FILE" || true)"
  if [[ -z "$vs_row" ]]; then
    fail "devflow/validation-gate.md — no '| **Synthesizer** |' row: the report must be written outside the Orchestrator's context (F154)"
  else
    vs_dnr="$(awk -F'|' '{print $(NF-1)}' <<< "$vs_row")"
    grep -qi 'conversation' <<< "$vs_dnr" \
      || fail "devflow/validation-gate.md — the Synthesizer does not keep the conversation out of its context (Does NOT read column; F154)"
    grep -qi 'source code' <<< "$vs_dnr" \
      || fail "devflow/validation-gate.md — the Synthesizer does not keep source code out of its context (Does NOT read column; F154)"
  fi
  if [[ -f "$VG_ORCH" ]]; then
    grep -q 'Synthesizer' <<< "$(awk '/^### Step 2 /{f=1;print;next} f&&/^### /{exit} f' "$VG_ORCH")" \
      || fail "devflow/SKILL.md — Step 2 does not hand the synthesis to the Synthesizer (devflow/validation-gate.md → Synthesis; F154)"
  fi

  # 24.7
  vg_callers="$(awk '/^## The Request Artifact/{f=1;next} f&&/^## /{exit} f&&/^\| [^|-]/' "$VG_FILE" | grep -v '^| Caller |' || true)"
  while IFS= read -r row; do
    [[ -n "$row" ]] || continue
    grep -qE '\| `(full|packed)`' <<< "$row" \
      || fail "devflow/validation-gate.md — caller '$(awk -F'|' '{gsub(/^ +| +$/,"",$2); print $2}' <<< "$row")' does not declare its mode (\`full\` or \`packed\`) (F157)"
  done <<< "$vg_callers"
  if grep -q '| `packed`' <<< "$vg_callers"; then
    vg_packed="$(awk '/^## Packed Mode/{f=1;next} f&&/^## /{exit} f' "$VG_FILE")"
    if [[ -z "$vg_packed" ]]; then
      fail "devflow/validation-gate.md — a caller uses \`packed\` but there is no '## Packed Mode' section (F157)"
    else
      grep -q '5 standards each' <<< "$vg_packed" \
        || fail "devflow/validation-gate.md — Packed Mode does not cap subagents at '5 standards each' (F157)"
      grep -q 'Never more than 2' <<< "$vg_packed" \
        || fail "devflow/validation-gate.md — Packed Mode does not cap the dispatch at 'Never more than 2' subagents (F157)"
    fi
    vg_feature="$SKILLS_DIR/devflow-feature/SKILL.md"
    if [[ -f "$vg_feature" ]] && ! awk '/^### Step 1\.5 /{f=1;print;next} f&&/^### /{exit} f' "$vg_feature" | grep -q 'validation-gate\.md'; then
      fail "devflow-feature/SKILL.md — Step 1.5 does not dispatch through devflow/validation-gate.md → Packed Mode (F157)"
    fi
    # 24.8
    vg_brief="$SKILLS_DIR/devflow-feature/critical-friend-brief.md"
    if [[ ! -f "$vg_brief" ]]; then
      fail "devflow-feature/critical-friend-brief.md — missing: the Critical Friend's fill-in brief keeps Step 1.5 from searching other documents (F166)"
    else
      if [[ -f "$vg_feature" ]] && ! awk '/^### Step 1\.5 /{f=1;print;next} f&&/^### /{exit} f' "$vg_feature" | grep -q 'critical-friend-brief\.md'; then
        fail "devflow-feature/SKILL.md — Step 1.5 does not link critical-friend-brief.md (F166)"
      fi
      for sec in "## Dimensions" "## Packed Mode"; do
        grep -qF "\"$sec\"" "$vg_brief" \
          || fail "devflow-feature/critical-friend-brief.md — does not send the subagent to validation-gate.md section '$sec' (F166)"
        grep -qxF "$sec" "$VG_FILE" \
          || fail "devflow/validation-gate.md — section '$sec', which critical-friend-brief.md cites, does not exist (F166)"
      done
      for cap in "5 standards each" "at most 8 findings" "at most 10 lines"; do
        grep -qF "$cap" <<< "$vg_packed" \
          || fail "devflow/validation-gate.md — Packed Mode no longer says '$cap'; update critical-friend-brief.md to match (F166)"
        grep -qF "$cap" "$vg_brief" \
          || fail "devflow-feature/critical-friend-brief.md — does not say '$cap', as Packed Mode does (F166)"
      done
      for ph in project_root slug n dimensions standards scan_all_output memory_entries environment_facts revision_text; do
        grep -qF "{$ph}" "$vg_brief" \
          || fail "devflow-feature/critical-friend-brief.md — placeholder '{$ph}' is missing (F166)"
      done
      vg_std_def="$( { grep -E '^\| \*\*V[0-9]+[a-z]? — ' "$VG_FILE" | grep -oE 'shared/standards/[a-z-]+\.md' || true; } | sed 's#.*/##' | sort -u)"
      vg_std_brief="$( { grep -E '^\| V[0-9]+[a-z]? — ' "$vg_brief" | grep -oE '`[a-z-]+\.md`' || true; } | tr -d '`' | sort -u)"
      while IFS= read -r st; do
        [[ -n "$st" ]] || continue
        grep -qxF "$st" <<< "$vg_std_brief" \
          || fail "devflow-feature/critical-friend-brief.md — selection table omits '$st', which validation-gate.md's dimensions load (F166)"
      done <<< "$vg_std_def"
      while IFS= read -r st; do
        [[ -n "$st" ]] || continue
        grep -qxF "$st" <<< "$vg_std_def" \
          || fail "devflow-feature/critical-friend-brief.md — selection table names '$st', which no validation-gate.md dimension loads (F166)"
      done <<< "$vg_std_brief"
      # 24.9
      vg_qt="$SKILLS_DIR/devflow-feature/questions-template.md"
      if grep -E '^\| V[0-9]+[a-z]? — ' "$vg_brief" | grep -qi 'Context of Use'; then
        if [[ ! -f "$vg_qt" ]]; then
          fail "devflow-feature/questions-template.md — missing, but critical-friend-brief.md triggers a standard on the Context of Use (F174)"
        else
          grep -qE '^\| \*\*[^|]*Context of Use' "$vg_qt" \
            || fail "devflow-feature/questions-template.md — no 'Context of Use' question, but critical-friend-brief.md triggers a standard on it (F174)"
          grep -qE '^### Context of Use' "$vg_qt" \
            || fail "devflow-feature/questions-template.md — the Understanding Summary has no '### Context of Use' section, so the brief's V4b trigger can never fire (F174)"
        fi
      fi
    fi
  fi

  [[ $ERRORS -eq $VG_ERRORS_BEFORE ]] && green "Every Validation Gate dimension loads ≤ $VG_MAX_STANDARDS standards, reads neither the conversation nor source code, names the request artifact abstractly, every checklist item has exactly one owner, a Synthesizer writes the report, every caller declares its mode, and the Critical Friend's fill-in brief matches Packed Mode"
else
  warn "devflow/validation-gate.md or shared/artifact-checklist.md not found — skipping Validation Gate dispatch check (run from the repo root)"
fi

# ── 25. One source for loop limits and verification thresholds ──────────────
header "25. One source for loop limits and verification thresholds"
# F158, F160. A limit written in two places drifts: lifecycle.md said 3
# iterations per phase while the CLI capped two loops at 2, and two standalone
# agents defined their own verifier threshold against standalone-execution.md
# §8.
#   25.1 lifecycle.md states no iteration count;
#   25.2 every loop row of the Orchestrator's Iteration Tracking table carries
#        the CLI's default limit for that loop (iterate_default_max);
#   25.3 no standalone SKILL.md sets its own verifier threshold
#        ("subagents: yes … AND …"); §8 owns it.

LL_LIFECYCLE="$SKILLS_DIR/devflow/lifecycle.md"
LL_ORCH="$SKILLS_DIR/devflow/SKILL.md"
LL_CTL="$SKILLS_DIR/shared/bin/devflow-ctl"
LL_ERRORS_BEFORE=$ERRORS

if [[ -f "$LL_LIFECYCLE" ]] && grep -qiE 'maximum \**[0-9]+\**|[0-9]+ iteration loops' "$LL_LIFECYCLE"; then
  fail "devflow/lifecycle.md — states an iteration count; reference SKILL.md → Iteration Tracking instead (F160)"
fi

if [[ -f "$LL_ORCH" && -f "$LL_CTL" ]]; then
  ll_rows="$(awk '/^## Iteration Tracking/{f=1;next} f&&/^## /{exit} f' "$LL_ORCH" | grep -E '^\| .* \| `[a-z_]+` \|' || true)"
  [[ -n "$ll_rows" ]] || fail "devflow/SKILL.md — Iteration Tracking has no rows with a \`loop\` column (F160)"
  ll_defaults="$(awk '/^iterate_default_max\(\)/{f=1;next} f&&/^}/{exit} f' "$LL_CTL")"
  while IFS= read -r row; do
    [[ -n "$row" ]] || continue
    loop="$(sed -nE 's/.*\| `([a-z_]+)` \|.*/\1/p' <<< "$row")"
    max="$(awk -F'|' '{gsub(/ /,"",$4); print $4}' <<< "$row")"
    cli="$(LC_ALL=C awk -v l="$loop" '{ line=$0; sub(/^[ \t]*/, "", line); n=split(line, a, ")"); split(a[1], names, "|"); for (i in names) if (names[i]==l) { if (match(line, /echo [0-9]+/)) print substr(line, RSTART+5, RLENGTH-5) } }' <<< "$ll_defaults")"
    if [[ -z "$cli" ]]; then
      cli="$(LC_ALL=C awk '/^[ \t]*\*\)/ { if (match($0, /echo [0-9]+/)) print substr($0, RSTART+5, RLENGTH-5) }' <<< "$ll_defaults")"
    fi
    if [[ "$max" != "$cli" ]]; then
      fail "devflow/SKILL.md — Iteration Tracking gives '$loop' $max loops; devflow-ctl iterate allows $cli (F160)"
    fi
  done <<< "$ll_rows"
fi

for f in "$SKILLS_DIR"/devflow-*/SKILL.md; do
  [[ -f "$f" ]] || continue
  if grep -qE 'subagents: yes`?[^|]*\bAND\b' "$f"; then
    fail "$(basename "$(dirname "$f")")/SKILL.md — sets its own verifier threshold; reference standalone-execution.md → §8 (F158)"
  fi
done

[[ $ERRORS -eq $LL_ERRORS_BEFORE ]] && green "Loop limits live in the CLI and the Orchestrator's table only, and every standalone agent takes its verifier threshold from standalone-execution.md §8"

# ── Summary ──────────────────────────────────────────────────────────────────
echo ""
echo "════════════════════════════════════════"
if [[ $ERRORS -gt 0 ]]; then
  red "Validation FAILED — $ERRORS error(s), $WARNINGS warning(s)"
  echo "Run with --fix for remediation hints"
  exit 1
elif [[ $WARNINGS -gt 0 ]]; then
  yellow "Validation passed with $WARNINGS warning(s)"
  exit 0
else
  green "Validation passed — framework is consistent ✓"
  exit 0
fi
