#!/bin/bash
# DevFlow Installation Script
# Installs the DevFlow multi-agent framework globally.
# Editor-specific paths, tool mappings, and messages are driven by
# editor-profiles/*.yaml — zero hardcoded editor logic in this script.
# Each profile defines user_dir.<OS_NAME> so install.sh never needs
# to know which directory a given editor uses.

set -e

# Allow overriding the source repository (security: configurable, not hardcoded)
DEVFLOW_REPO="${DEVFLOW_REPO:-https://github.com/abdias98/DevFlow.git}"
# Pin what gets installed: a tag, branch, or commit SHA (default: main).
# For a verifiable install, set DEVFLOW_REF to a signed tag (e.g. v4.25.0);
# when gpg is available the tag signature is verified before installing.
DEVFLOW_REF="${DEVFLOW_REF:-main}"

# ── Non-interactive mode ─────────────────────────────────────────────────────
# `--editor <id>` selects the profile without asking (vscode|opencode|claude-code|antigravity|generic).
# `--yes` / `--non-interactive` (or DEVFLOW_YES=1) answers every prompt affirmatively
# and picks the first detected editor instead of asking. Required for CI/pipes —
# without a TTY the interactive menu below would hang forever.
DEVFLOW_EDITOR=""
DEVFLOW_YES="${DEVFLOW_YES:-0}"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --editor=*) DEVFLOW_EDITOR="${1#--editor=}"; shift ;;
    --editor) DEVFLOW_EDITOR="${2:-}"; shift 2 ;;
    --yes|--non-interactive|-y) DEVFLOW_YES=1; shift ;;
    -h|--help) echo "Usage: bash install.sh [--editor <id>] [--yes]"; echo "  --editor  Profile id: vscode, opencode, claude-code, antigravity, generic"; echo "  --yes     Non-interactive: first detected editor, affirmative answers"; exit 0 ;;
    *) echo "❌ Unknown argument: $1 (see --help)"; exit 1 ;;
  esac
done

echo "🚀 Installing DevFlow Framework..."
echo ""

# ── Detect OS ────────────────────────────────────────────────────────────────
# Only OS_NAME and BIN_DIR are set here. USER_DIR for each editor is read from
# the profile YAML via user_dir.<OS_NAME> inside load_editor_profile().
if [[ "$OSTYPE" == "darwin"* ]]; then
  OS_NAME="macOS"
  BIN_DIR="/usr/local/bin"
elif [[ "$OSTYPE" == "linux"* ]]; then
  OS_NAME="Linux"
  BIN_DIR="$HOME/.local/bin"
elif [[ "$OSTYPE" == "msys" || "$OSTYPE" == "cygwin" || "$OSTYPE" == "win32" ]]; then
  OS_NAME="Windows"
  BIN_DIR="$HOME/.local/bin"
else
  echo "❌ Unsupported OS: $OSTYPE"
  exit 1
fi

echo "📍 Detected OS: $OS_NAME"
echo ""

# ── YAML helpers ──────────────────────────────────────────────────────────────

# parse_yaml_value <file> <section> <key>
# Returns the value of <key> under <section> in a flat YAML file.
# If section is empty, reads top-level keys. If section is set, reads indented keys under that section.
# Strips surrounding quotes and leading/trailing whitespace.
parse_yaml_value() {
  local file="$1" section="$2" key="$3"
  
  if [[ -z "$section" ]]; then
    # Top-level key: just look for "key: value"
    awk "
      /^${key}:/ {
        sub(/^${key}: */, \"\")
        gsub(/^['\"]|['\"]$/, \"\")
        print
        exit
      }
    " "$file"
  else
    # Sectioned key: look for "section:" then indented "  key: value"
    awk "
      /^${section}:/ { in_section=1; next }
      in_section && /^[^ ]/ && !/^  / { in_section=0 }
      in_section && /^  ${key}:/ {
        sub(/^  ${key}: */, \"\")
        gsub(/^['\"]|['\"]$/, \"\")
        print
        exit
      }
    " "$file"
  fi
}

# parse_yaml_section <file> <section>
# Prints all key: value lines under <section> as "key=value" pairs (with = replacing :).
# Used to iterate tool_mappings and path_mappings dynamically.
parse_yaml_section() {
  local file="$1" section="$2"
  awk "
    /^${section}:/ { in_section=1; next }
    in_section && /^[^ ]/ && !/^  / { in_section=0 }
    in_section && /^  [a-zA-Z]/ {
      sub(/^  /, \"\")
      gsub(/['\"]/, \"\")
      sub(/:/, \"=\")
      print
    }
  " "$file"
}

# load_editor_profile <yaml_file>
# Reads an editor profile YAML and sets global variables:
#   EDITOR_ID, EDITOR_NAME, USER_DIR,
#   SKILLS_DIR, PROMPTS_DIR, INSTR_DIR, AGENTS_DIR,
#   TOOL_SUBSTITUTION, RELOAD_MSG, USAGE_CMD, PROFILE_FILE
#   CAP_SUBAGENTS, CAP_VISION, CAP_TERMINAL, CAP_FILESYSTEM
# USER_DIR is resolved from user_dir.<OS_NAME> in the YAML.
# All other paths are expanded by substituting $HOME, $APPDATA, and $USER_DIR.
load_editor_profile() {
  local yaml="$1"
  PROFILE_FILE="$yaml"

  EDITOR_ID="$(parse_yaml_value "$yaml" "" "id")"
  EDITOR_NAME="$(parse_yaml_value "$yaml" "" "display_name")"

  # Resolve USER_DIR for the current OS from the profile YAML.
  # This replaces the old VSCODE_USER_DIR that was hardcoded in the OS block.
  local raw_user_dir
  raw_user_dir="$(parse_yaml_value "$yaml" "user_dir" "$OS_NAME")"
  if [[ -z "$raw_user_dir" ]]; then
    echo "❌ Profile '$(basename "$yaml")' does not define user_dir for OS '$OS_NAME'."
    exit 1
  fi
  USER_DIR="${raw_user_dir//\$HOME/$HOME}"
  USER_DIR="${USER_DIR//\$APPDATA/${APPDATA:-}}"

  # Read raw paths and substitute only known variables for security.
  local raw_skills raw_prompts raw_instr raw_agents
  raw_skills="$(parse_yaml_value "$yaml" "paths" "skills")"
  raw_prompts="$(parse_yaml_value "$yaml" "paths" "prompts")"
  raw_instr="$(parse_yaml_value "$yaml" "paths" "instructions")"
  raw_agents="$(parse_yaml_value "$yaml" "paths" "agents")"

  # Explicit substitution of known variables (no eval to prevent RCE).
  # $HOME, $APPDATA, and $USER_DIR are the only expanded variables.
  SKILLS_DIR="${raw_skills//\$HOME/$HOME}"
  SKILLS_DIR="${SKILLS_DIR//\$APPDATA/${APPDATA:-}}"
  SKILLS_DIR="${SKILLS_DIR//\$USER_DIR/$USER_DIR}"

  PROMPTS_DIR="${raw_prompts//\$HOME/$HOME}"
  PROMPTS_DIR="${PROMPTS_DIR//\$APPDATA/${APPDATA:-}}"
  PROMPTS_DIR="${PROMPTS_DIR//\$USER_DIR/$USER_DIR}"

  INSTR_DIR="${raw_instr//\$HOME/$HOME}"
  INSTR_DIR="${INSTR_DIR//\$APPDATA/${APPDATA:-}}"
  INSTR_DIR="${INSTR_DIR//\$USER_DIR/$USER_DIR}"

  AGENTS_DIR="${raw_agents//\$HOME/$HOME}"
  AGENTS_DIR="${AGENTS_DIR//\$APPDATA/${APPDATA:-}}"
  AGENTS_DIR="${AGENTS_DIR//\$USER_DIR/$USER_DIR}"

  TOOL_SUBSTITUTION="$(parse_yaml_value "$yaml" "install" "tool_substitution")"
  RELOAD_MSG="$(parse_yaml_value "$yaml" "post_install" "reload_message")"
  USAGE_CMD="$(parse_yaml_value "$yaml" "post_install" "usage_command")"

  # Read capabilities (environment probe — see shared/environment-probe.md).
  # Defaults to "unknown" if the profile does not declare a capability.
  CAP_SUBAGENTS="$(parse_yaml_value "$yaml" "capabilities" "subagents")"
  CAP_VISION="$(parse_yaml_value "$yaml" "capabilities" "vision")"
  CAP_TERMINAL="$(parse_yaml_value "$yaml" "capabilities" "terminal")"
  CAP_FILESYSTEM="$(parse_yaml_value "$yaml" "capabilities" "filesystem")"
  CAP_RUNTIME="$(parse_yaml_value "$yaml" "capabilities" "runtime")"
}

# sed_escape <string>
# Escapes a string for safe use as a sed s||| replacement or /.../ pattern.
# Single canonical escaper for every substitution in this script — the old code
# used three different (all incomplete) character classes, so a HOME or path
# containing &, | or \ silently corrupted installed files or JSON snippets.
sed_escape() {
  sed 's/[&|/\\]/\\&/g' <<<"$1"
}

# copy_devflow_file <src> <dst>
# Copies a skill or prompt file to the destination, applying substitutions from
# tool_mappings and path_mappings in the loaded editor profile.
# When tool_substitution is false, copies as-is (fast path for VS Code).
copy_devflow_file() {
  local src="$1"
  local dst="$2"

  local -a sed_args=(
    -e "s|{{AGENTS_DIR}}|$(sed_escape "${AGENTS_DIR}")|g"
    -e "s|{{SKILLS_DIR}}|$(sed_escape "${SKILLS_DIR}")|g"
    -e "s|{{PROMPTS_DIR}}|$(sed_escape "${PROMPTS_DIR}")|g"
    -e "s|{{INSTR_DIR}}|$(sed_escape "${INSTR_DIR}")|g"
  )

  if [[ "$TOOL_SUBSTITUTION" != "true" ]]; then
    sed "${sed_args[@]}" "$src" > "$dst"
    return
  fi

  # Build a combined sed expression from both tool_mappings and path_mappings.
  # This avoids multiple passes over the file.

  # Tool mappings: from_tool -> to_tool (or REMOVE)
  # Match the exact markdown token format (`tool`) instead of using \b,
  # which is not a portable word-boundary operator in sed.
  # parse_yaml_section emits "key=value" (with a space after '='): split on '='
  # and trim. Splitting on ": " instead left "key=" as the key, so from v2.2.0
  # until 4.16.0 no mapping ever matched and every editor received VS Code's
  # tool names verbatim.
  while IFS="=" read -r from to; do
    from="${from//[[:space:]]/}"; to="${to//[[:space:]]/}"
    [[ -z "$from" || -z "$to" ]] && continue
    from_esc=$(sed_escape "$from")
    to_esc=$(sed_escape "$to")
    if [[ "$to" == "REMOVE" ]]; then
      sed_args+=(-e "/\`${from_esc}\`/d")
    elif [[ "$from" != "$to" ]]; then
      sed_args+=(-e "s|\`${from_esc}\`|\`${to_esc}\`|g")
    fi
  done < <(parse_yaml_section "$PROFILE_FILE" "tool_mappings")

  # Path mappings: memory_root, docs_root, etc. (or REMOVE) — same format.
  while IFS="=" read -r from to; do
    from="${from//[[:space:]]/}"; to="${to//[[:space:]]/}"
    [[ -z "$from" || -z "$to" ]] && continue
    from_esc=$(sed_escape "$from")
    to_esc=$(sed_escape "$to")
    if [[ "$to" == "REMOVE" ]]; then
      # Remove any line that contains this path
      sed_args+=(-e "/${from_esc}/d")
    elif [[ "$from" != "$to" ]]; then
      sed_args+=(-e "s|${from_esc}|${to_esc}|g")
    fi
  done < <(parse_yaml_section "$PROFILE_FILE" "path_mappings")

  sed "${sed_args[@]}" "$src" > "$dst"
}

# configure_permissions
# Merges the profile's permission snippet (editor-profiles/permissions/*.json)
# into the editor's settings file so DevFlow actions (reading installed skills,
# writing docs/devflow/*, running devflow-ctl and read-only git) do not prompt
# for confirmation. Driven entirely by the `permissions` section of the
# profile YAML — zero hardcoded editor logic, like the rest of this script.
#
# Strategies:
#   none       → nothing to configure (generic/headless)
#   manual     → print permissions.manual_note (editor has no settings file)
#   json-merge → deep-merge snippet into permissions.config_file
#
# Merge semantics (non-destructive, scripts/merge-settings.py): objects merge
# recursively, arrays are unioned, on scalar conflicts the user's existing
# value always wins, ordered rule maps keep the snippet's precedence, and rules
# an earlier DevFlow version installed but retired are removed.
# A .devflow-backup copy of the settings file is kept before writing.
configure_permissions() {
  local strategy snippet_name config_raw config_file snippet_src
  strategy="$(parse_yaml_value "$PROFILE_FILE" "permissions" "strategy")"
  [[ -z "$strategy" || "$strategy" == "none" ]] && return 0

  if [[ "$strategy" == "manual" ]]; then
    local note
    note="$(parse_yaml_value "$PROFILE_FILE" "permissions" "manual_note")"
    [[ -n "$note" ]] && echo "🔐 Permissions (manual step): $note"
    return 0
  fi

  snippet_name="$(parse_yaml_value "$PROFILE_FILE" "permissions" "snippet")"
  config_raw="$(parse_yaml_value "$PROFILE_FILE" "permissions" "config_file")"
  # The snippet must be a plain basename — never a path. A malicious or broken
  # profile must not escape editor-profiles/permissions/ via `../` or `/`.
  if [[ -n "$snippet_name" && ! "$snippet_name" =~ ^[A-Za-z0-9_.-]+\.json$ ]]; then
    echo "❌ Permissions: refusing unsafe snippet name '$snippet_name' (must be a plain *.json basename)."
    exit 1
  fi
  snippet_src="$SOURCE_DIR/editor-profiles/permissions/$snippet_name"
  if [[ -z "$snippet_name" || -z "$config_raw" || ! -f "$snippet_src" ]]; then
    echo "⚠️  Permissions: incomplete permissions section in $(basename "$PROFILE_FILE") — skipped"
    return 0
  fi

  # Explicit substitution of known variables only (no eval), same policy as
  # load_editor_profile.
  config_file="${config_raw//\$HOME/$HOME}"
  config_file="${config_file//\$APPDATA/${APPDATA:-}}"
  config_file="${config_file//\$USER_DIR/$USER_DIR}"

  if ! command -v python3 >/dev/null 2>&1; then
    echo "⚠️  Permissions: python3 not found — automatic merge skipped."
    echo "    Merge manually: $snippet_src → $config_file"
    return 0
  fi

  mkdir -p "$(dirname "$config_file")"
  [ -f "$config_file" ] && cp "$config_file" "$config_file.devflow-backup"

  # Resolve install-path placeholders inside the snippet before merging.
  # Values go through sed_escape — an install path containing &, | or \
  # must not corrupt the JSON (same escaper as copy_devflow_file).
  export DEVFLOW_SNIPPET_JSON
  DEVFLOW_SNIPPET_JSON="$(sed -e "s|\$SKILLS_DIR|$(sed_escape "$SKILLS_DIR")|g" \
                              -e "s|\$USER_DIR|$(sed_escape "$USER_DIR")|g" \
                              -e "s|\$HOME|$(sed_escape "$HOME")|g" "$snippet_src")"

  # Merge rules (and retirement of rules older versions installed) live in
  # scripts/merge-settings.py, which is covered by tests/permissions.bats.
  if printf '%s' "$DEVFLOW_SNIPPET_JSON" | python3 "$SOURCE_DIR/scripts/merge-settings.py" "$config_file" 2>/dev/null
  then
    echo "🔐 Permissions configured: $config_file"
  else
    echo "⚠️  Permissions: could not merge automatically into $config_file"
    echo "    (file may contain comments/JSONC — it was left untouched)"
    echo "    Merge manually: $snippet_src → $config_file"
  fi
  unset DEVFLOW_SNIPPET_JSON
}

# ── Discover supported editors from editor-profiles/*.yaml ──────────────────
# Each YAML defines paths.base — if that directory exists, the editor is present.
# Detection (directory check) stays in install.sh; paths come entirely from YAML.
# To add a new editor: create editor-profiles/{id}.yaml — no other changes needed.

# SOURCE_DIR must be known before we can iterate profiles
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
if [ -d "$SCRIPT_DIR/.agents/skills" ]; then
  SOURCE_DIR="$SCRIPT_DIR"
else
  echo "📥 Downloading from GitHub: $DEVFLOW_REPO (ref: $DEVFLOW_REF)"
  TEMP_DIR=$(mktemp -d)
  trap 'rm -rf "${TEMP_DIR:?}"' EXIT
  if ! git clone --depth 1 --branch "$DEVFLOW_REF" "$DEVFLOW_REPO" "$TEMP_DIR" 2>/dev/null; then
    echo "❌ Failed to clone repository. Check your internet connection, GitHub access, or DEVFLOW_REF."
    exit 1
  fi
  # Best-effort signature check for signed tags (fails open with a warning when
  # gpg is unavailable — the recorded commit SHA below still makes the install auditable).
  if git -C "$TEMP_DIR" rev-parse -q --verify "refs/tags/$DEVFLOW_REF" >/dev/null 2>&1; then
    if command -v gpg >/dev/null 2>&1; then
      git -C "$TEMP_DIR" tag --verify "$DEVFLOW_REF" >/dev/null 2>&1 \
        && echo "✅ Verified signed tag: $DEVFLOW_REF" \
        || { echo "⚠️  Tag $DEVFLOW_REF is not signed or signature invalid — continuing with recorded commit SHA."; }
    else
      echo "⚠️  gpg not found — cannot verify tag signature; continuing with recorded commit SHA."
    fi
  fi
  echo "📌 Installed commit: $(git -C "$TEMP_DIR" rev-parse HEAD)"
  SOURCE_DIR="$TEMP_DIR"
fi

# What is being installed — resolved once from package.json (never hardcoded)
# and recorded per profile in .devflow-environment and the installs registry,
# so `devflow-ctl update` knows each install's version.
if command -v python3 >/dev/null 2>&1; then
  INSTALL_VERSION=$(python3 -c "import json;print(json.load(open('$SOURCE_DIR/package.json')).get('version',''))" 2>/dev/null)
else
  INSTALL_VERSION=$(sed -n 's/^[[:space:]]*"version": *"\([^"]*\)".*/\1/p' "$SOURCE_DIR/package.json" 2>/dev/null | head -1)
fi
if [ "$SOURCE_DIR" = "$SCRIPT_DIR" ]; then INSTALL_REF="local"; else INSTALL_REF="$DEVFLOW_REF"; fi
INSTALL_COMMIT="$(git -C "$SOURCE_DIR" rev-parse HEAD 2>/dev/null || true)"

# Scan all profiles (installed or not)
ALL_PROFILES=()
INSTALLED_PROFILES=()
for profile_yaml in "$SOURCE_DIR"/editor-profiles/*.yaml; do
  [ -f "$profile_yaml" ] || continue
  profile_id="$(parse_yaml_value "$profile_yaml" "" "id")"
  [[ -z "$profile_id" ]] && continue

  # Resolve USER_DIR for this profile from user_dir.<OS_NAME> in the YAML.
  # This avoids any hardcoded editor-specific path in install.sh.
  local_raw_ud="$(parse_yaml_value "$profile_yaml" "user_dir" "$OS_NAME")"
  local_ud="${local_raw_ud//\$HOME/$HOME}"
  local_ud="${local_ud//\$APPDATA/${APPDATA:-}}"

  # Resolve paths.base using the profile's USER_DIR to check if the editor is present
  raw_base="$(parse_yaml_value "$profile_yaml" "paths" "base")"
  resolved_base="${raw_base//\$HOME/$HOME}"
  resolved_base="${resolved_base//\$APPDATA/${APPDATA:-}}"
  resolved_base="${resolved_base//\$USER_DIR/$local_ud}"

  ALL_PROFILES+=("$profile_yaml")
  
  # generic is always usable; others require the directory to exist
  if [[ "$profile_id" == "generic" ]] || [ -d "$resolved_base" ]; then
    INSTALLED_PROFILES+=("$profile_yaml")
  fi
done

if [ ${#ALL_PROFILES[@]} -eq 0 ]; then
  echo "❌ No editor profiles found in the installation package."
  exit 1
fi

# ── Interactive editor selection ─────────────────────────────────────────────
# Always prompt the user to choose, even if only one editor is detected.
# Show installation status (installed / not detected) for each profile.
echo "📍 Select installation target:"
echo ""
idx=1
for p in "${ALL_PROFILES[@]}"; do
  profile_id="$(parse_yaml_value "$p" "" "id")"
  name="$(parse_yaml_value "$p" "" "display_name")"
  raw_base="$(parse_yaml_value "$p" "paths" "base")"
  local_raw_ud="$(parse_yaml_value "$p" "user_dir" "$OS_NAME")"
  local_ud="${local_raw_ud//\$HOME/$HOME}"
  local_ud="${local_ud//\$APPDATA/${APPDATA:-}}"
  resolved_base="${raw_base//\$HOME/$HOME}"
  resolved_base="${resolved_base//\$APPDATA/${APPDATA:-}}"
  resolved_base="${resolved_base//\$USER_DIR/$local_ud}"
  
  # Determine status
  if [[ "$profile_id" == "generic" ]]; then
    status="always available"
  elif [ -d "$resolved_base" ]; then
    status="installed"
  else
    status="not detected"
  fi
  
  printf "  %d) %-20s [%s]\n" "$idx" "$name" "$status"
  idx=$((idx + 1))
done
echo ""

# Validate user input (skipped in non-interactive mode — see below)
if [[ -z "$DEVFLOW_EDITOR" && "$DEVFLOW_YES" != "1" ]]; then
_attempts=0
while true; do
  # Piped input (tests, echo 2 | install.sh) reads fine; a closed stdin
  # (/dev/null, CI without --yes) would loop on EOF forever — bail out fast.
  if ! read -rp "Enter number [1-${#ALL_PROFILES[@]}]: " choice; then
    _attempts=$((_attempts + 1))
    if [[ $_attempts -ge 3 ]]; then
      echo "❌ No input after $_attempts attempts — re-run with --editor <id> --yes (see --help)."
      exit 1
    fi
    continue
  fi
  if [[ "$choice" =~ ^[0-9]+$ ]] && [ "$choice" -ge 1 ] && [ "$choice" -le "${#ALL_PROFILES[@]}" ]; then
    SELECTED_PROFILE="${ALL_PROFILES[$((choice - 1))]}"
    break
  else
    echo "  ❌ Invalid choice. Please enter a number between 1 and ${#ALL_PROFILES[@]}."
  fi
done
else
  # Non-interactive selection: explicit --editor wins; otherwise first detected, else generic, else first.
  if [[ -n "$DEVFLOW_EDITOR" ]]; then
    for p in "${ALL_PROFILES[@]}"; do
      if [[ "$(parse_yaml_value "$p" "" "id")" == "$DEVFLOW_EDITOR" ]]; then SELECTED_PROFILE="$p"; break; fi
    done
    if [[ -z "${SELECTED_PROFILE:-}" ]]; then echo "❌ Unknown --editor '$DEVFLOW_EDITOR'."; exit 1; fi
  else
    for p in "${ALL_PROFILES[@]}"; do
      pid="$(parse_yaml_value "$p" "" "id")"
      if [[ "$pid" == "generic" ]]; then continue; fi
      _raw_base="$(parse_yaml_value "$p" "paths" "base")"
      _raw_ud2="$(parse_yaml_value "$p" "user_dir" "$OS_NAME")"
      _lud="${_raw_ud2//\$HOME/$HOME}"
      _rb="${_raw_base//\$HOME/$HOME}"
      _rb="${_rb//\$USER_DIR/$_lud}"
      if [ -d "$_rb" ]; then SELECTED_PROFILE="$p"; break; fi
    done
    if [[ -z "${SELECTED_PROFILE:-}" ]]; then
      for p in "${ALL_PROFILES[@]}"; do
        if [[ "$(parse_yaml_value "$p" "" "id")" == "generic" ]]; then SELECTED_PROFILE="$p"; break; fi
      done
      [[ -z "${SELECTED_PROFILE:-}" ]] && SELECTED_PROFILE="${ALL_PROFILES[0]}"
    fi
    echo "🤖 Non-interactive: selected '$(parse_yaml_value "$SELECTED_PROFILE" "" "id")'."
  fi
fi

# Load and validate the selected profile
load_editor_profile "$SELECTED_PROFILE"
if ! grep -q "^id:" "$SELECTED_PROFILE" 2>/dev/null; then
  echo "❌ Selected profile is invalid or corrupted."
  exit 1
fi
echo "📍 Selected: $EDITOR_NAME"

echo "📍 Skills   → $SKILLS_DIR"
echo "📍 Prompts  → $PROMPTS_DIR"
echo ""

# Profile collision guard: different profiles MUST NOT share a skills dir
# (opencode and generic both resolve to $HOME/.agents). A previous install
# leaves a marker; a different profile id means incompatible substitutions
# would be mixed. Refuse in --yes mode, ask otherwise.
_PROFILE_ID="$(parse_yaml_value "$SELECTED_PROFILE" "" "id")"
_MARKER="$SKILLS_DIR/.devflow-profile"
if [[ -f "$_MARKER" && "$(cat "$_MARKER" 2>/dev/null)" != "$_PROFILE_ID" ]]; then
  echo "⚠️  $SKILLS_DIR was installed by profile '$(cat "$_MARKER")', not '$_PROFILE_ID' — their file substitutions are incompatible."
  if [[ "$DEVFLOW_YES" == "1" ]]; then
    echo "❌ Refusing to mix profiles in non-interactive mode. Install into a different target or remove $_MARKER deliberately."
    exit 1
  fi
  if [[ ! -t 0 ]]; then
    echo "❌ No TTY — re-run with --editor <id> targeting a free directory."
    exit 1
  fi
  read -rp "   Overwrite with '$_PROFILE_ID' substitutions? [y/N] " _ov
  [[ "$_ov" =~ ^[Yy]$ ]] || { echo "Aborted."; exit 1; }
fi
mkdir -p "$SKILLS_DIR" && printf '%s\n' "$_PROFILE_ID" > "$_MARKER"

# DevFlow store: where skills and instructions are kept for workspace init
DEVFLOW_STORE="$HOME/.devflow"

# Framework memory home (shared/framework-memory.md): cross-project learnings,
# outside every editor's install dir so reinstalling never touches them. Same
# resolution as devflow-ctl's _mem_home — keep the two in sync.
if [[ -n "${DEVFLOW_HOME:-}" ]]; then
  MEMORY_HOME="$DEVFLOW_HOME"
elif [[ -n "${XDG_DATA_HOME:-}" ]]; then
  MEMORY_HOME="$XDG_DATA_HOME/devflow"
elif [[ "$OS_NAME" == "Windows" && -n "${LOCALAPPDATA:-}" ]]; then
  MEMORY_HOME="$LOCALAPPDATA/devflow"
else
  MEMORY_HOME="$HOME/.local/share/devflow"
fi

# ── Detect and cleanup previous installation (v1.2.x) ──────────────────────
# Check all profiles' user_dir for legacy paths so that a prior VS Code
# installation is detected even when a different profile is selected now.
_legacy_found=0
if [ -d "$DEVFLOW_STORE" ]; then
  _legacy_found=1
else
  for _p in "$SOURCE_DIR"/editor-profiles/*.yaml; do
    [ -f "$_p" ] || continue
    _raw_ud="$(parse_yaml_value "$_p" "user_dir" "$OS_NAME")"
    [[ -z "$_raw_ud" ]] && continue
    _ud="${_raw_ud//\$HOME/$HOME}"
    _ud="${_ud//\$APPDATA/${APPDATA:-}}"
    if [ -d "${_ud}/.agents/skills" ] || [ -d "${_ud}/.github/prompts" ]; then
      _legacy_found=1
      break
    fi
  done
fi
if [ "$_legacy_found" -eq 1 ]; then
  echo "📦 Previous DevFlow installation detected (v1.2.x or earlier)"
  echo "🧹 Cleaning up old files..."
  
  # Never delete a store that holds framework memory (DEVFLOW_HOME may have
  # been pointed at ~/.devflow by hand).
  if [ -d "$DEVFLOW_STORE/memory" ] || [ "$DEVFLOW_STORE" = "$MEMORY_HOME" ]; then
    echo "  ⚠️  Kept $DEVFLOW_STORE — it holds DevFlow framework memory"
  elif [ -d "$DEVFLOW_STORE" ]; then
    rm -rf "${DEVFLOW_STORE:?}"
    echo "  ✓ Removed DevFlow store: $DEVFLOW_STORE"
  fi
  

  echo "✅ Cleanup complete. Installing v${INSTALL_VERSION:-latest}..."
  echo ""
fi

# Create required directories
mkdir -p "$SKILLS_DIR"
mkdir -p "$PROMPTS_DIR"
mkdir -p "$INSTR_DIR"
mkdir -p "$AGENTS_DIR"
mkdir -p "$BIN_DIR"

echo "📦 Installing from: $SOURCE_DIR"
if [ "$SOURCE_DIR" = "$SCRIPT_DIR" ]; then
  echo "📂 Installing from local repository..."
fi


# ── Global: prompts → editor prompts dir (with tool-name substitutions) ──────
for prompt_file in "$SOURCE_DIR"/.github/prompts/devflow*.prompt.md; do
  if [ -f "$prompt_file" ]; then
    filename=$(basename "$prompt_file")
    copy_devflow_file "$prompt_file" "$PROMPTS_DIR/$filename"
    echo "  ✓ Installed prompt (global): $filename"
  fi
done

# ── Global: skills → editor skills dir (with tool-name substitutions) ────────
for skill_dir in "$SOURCE_DIR"/.agents/skills/devflow/ "$SOURCE_DIR"/.agents/skills/devflow-*/; do
  if [ -d "$skill_dir" ]; then
    skill_name=$(basename "$skill_dir")
    mkdir -p "$SKILLS_DIR/$skill_name"
    for skill_file in "$skill_dir"/*; do
      if [ -f "$skill_file" ]; then
        copy_devflow_file "$skill_file" "$SKILLS_DIR/$skill_name/$(basename "$skill_file")"
      fi
    done
    echo "  ✓ Installed skill (global): $skill_name"
  fi
done

# ── Global: shared rules → editor skills dir (referenced by ../shared/ from skills) ──
if [ -d "$SOURCE_DIR/.agents/skills/shared" ]; then
  while IFS= read -r -d '' shared_file; do
    rel_path="${shared_file#"$SOURCE_DIR/.agents/skills/shared/"}"
    dest="$SKILLS_DIR/shared/$rel_path"
    mkdir -p "$(dirname "$dest")"
    # bin/ holds executable scripts (devflow-ctl): copy verbatim — tool/path
    # substitutions would corrupt shell code — and preserve the executable bit.
    if [[ "$rel_path" == bin/* ]]; then
      cp "$shared_file" "$dest"
      chmod +x "$dest"
    else
      copy_devflow_file "$shared_file" "$dest"
    fi
  done < <(find "$SOURCE_DIR/.agents/skills/shared" -type f -print0)
  echo "  ✓ Installed shared rules (global): shared/"

  # Write .devflow-environment marker (environment capability probe).
  # devflow-ctl capabilities reads this at runtime; the Orchestrator records
  # results in context.md → ## Environment Capabilities. See shared/environment-probe.md.
  ENV_MARKER="$SKILLS_DIR/shared/.devflow-environment"
  cat > "$ENV_MARKER" <<EOF
profile: $EDITOR_ID
subagents: ${CAP_SUBAGENTS:-unknown}
vision: ${CAP_VISION:-unknown}
terminal: ${CAP_TERMINAL:-unknown}
filesystem: ${CAP_FILESYSTEM:-unknown}
runtime: ${CAP_RUNTIME:-unknown}
version: ${INSTALL_VERSION:-unknown}
ref: ${INSTALL_REF}
commit: ${INSTALL_COMMIT:-unknown}
EOF
  echo "  ✓ Wrote environment marker: shared/.devflow-environment (profile: $EDITOR_ID)"
fi

# ── Framework memory home (shared/framework-memory.md) ───────────────────────
# Created once, never overwritten: only config is refreshed. source_dir lets a
# session find the DevFlow clone to promote confirmed lessons into (PR). A
# remote install (curl, `devflow-ctl update`) keeps the clone an earlier local
# install recorded, as long as it still exists.
if mkdir -p "$MEMORY_HOME/memory/entries" 2>/dev/null; then
  if [ "$SOURCE_DIR" = "$SCRIPT_DIR" ]; then
    _source_dir="$SOURCE_DIR"
  else
    _source_dir="$(sed -n 's/^source_dir=//p' "$MEMORY_HOME/config" 2>/dev/null | head -1)"
    [ -n "$_source_dir" ] && [ -d "$_source_dir/.agents/skills" ] || _source_dir=""
  fi
  _installed_at="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  {
    echo "source_dir=$_source_dir"
    echo "source_repo=$DEVFLOW_REPO"
    echo "version=$INSTALL_VERSION"
    echo "installed_at=$_installed_at"
  } > "$MEMORY_HOME/config"
  # Installs registry: one file per profile, so `devflow-ctl update` can list
  # every install on this machine and the version each one is at.
  if mkdir -p "$MEMORY_HOME/installs" 2>/dev/null; then
    {
      echo "skills_dir=$SKILLS_DIR"
      echo "version=$INSTALL_VERSION"
      echo "ref=$INSTALL_REF"
      echo "commit=$INSTALL_COMMIT"
      echo "installed_at=$_installed_at"
    } > "$MEMORY_HOME/installs/$EDITOR_ID"
  fi
  echo "  ✓ Framework memory home: $MEMORY_HOME (kept across reinstalls)"
else
  echo "  ⚠️  Could not create framework memory home at $MEMORY_HOME — set DEVFLOW_HOME to a writable directory"
fi

# ── Global: instructions → editor instructions dir (with tool/path substitutions) ──
  for instr_file in "$SOURCE_DIR"/.github/instructions/*.instructions.md; do
    if [ -f "$instr_file" ]; then
      filename=$(basename "$instr_file")
      copy_devflow_file "$instr_file" "$INSTR_DIR/$filename"
      echo "  ✓ Installed instructions (global): $filename"
    fi
  done
echo ""
# ── Configure editor permissions (auto-approval of DevFlow actions) ─────────
configure_permissions
echo ""
# ── Configure global gitignore (zero impact on projects) ────────────────────
GLOBAL_GITIGNORE="$HOME/.gitignore_global"
# Never silently clobber the user's global excludesFile: back it up, ask, restore on uninstall.
PREVIOUS_EXCLUDES="$(git config --global core.excludesFile 2>/dev/null || true)"
if [[ -n "$PREVIOUS_EXCLUDES" && "$PREVIOUS_EXCLUDES" != "$GLOBAL_GITIGNORE" ]]; then
  echo "⚠️  git core.excludesFile is currently set to: $PREVIOUS_EXCLUDES"
  echo "   DevFlow wants to point it at $GLOBAL_GITIGNORE (your old value is kept in a backup)."
  if [[ "${DEVFLOW_YES:-}" == "1" ]]; then
    _gi_answer="y"
  else
    read -rp "   Switch core.excludesFile to DevFlow's global gitignore? [Y/n] " _gi_answer
    _gi_answer="${_gi_answer:-Y}"
  fi
  if [[ "$_gi_answer" =~ ^[Yy]$ ]]; then
    printf '%s\n' "$PREVIOUS_EXCLUDES" > "$HOME/.gitignore_global.devflow-backup-excludes" 2>/dev/null || true
    git config --global core.excludesFile "$GLOBAL_GITIGNORE" 2>/dev/null || true
    echo "   ✓ Previous value backed up to ~/.gitignore_global.devflow-backup-excludes"
  else
    echo "   → Keeping your core.excludesFile; DevFlow entries were NOT installed globally."
    _gi_skip=1
  fi
else
  git config --global core.excludesFile "$GLOBAL_GITIGNORE" 2>/dev/null || true
fi
if [[ "${_gi_skip:-0}" != "1" ]]; then
  # Ensure trailing newline so the first append never concatenates onto an unterminated line.
  [[ -f "$GLOBAL_GITIGNORE" ]] && [[ -n "$(tail -c 1 "$GLOBAL_GITIGNORE" 2>/dev/null)" ]] && printf '\n' >> "$GLOBAL_GITIGNORE"
  for entry in ".agents/" ".github/instructions/devflow-*.instructions.md" ".github/prompts/devflow*.prompt.md"; do
    if ! grep -qxF "$entry" "$GLOBAL_GITIGNORE" 2>/dev/null; then
      echo "$entry" >> "$GLOBAL_GITIGNORE"
    fi
  done
fi
echo "🔒 Global gitignore configured: $GLOBAL_GITIGNORE"

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📌 How to Use DevFlow"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "  1. $RELOAD_MSG"
echo "  2. Open your AI chat and use:  $USAGE_CMD"
echo ""
echo "  DevFlow is now available in all your $EDITOR_NAME workspaces!"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
