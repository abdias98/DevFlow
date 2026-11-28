#!/bin/bash
# DevFlow Uninstallation Script
# Removes the DevFlow framework from the selected editor.
# Uses editor-profiles/*.yaml for paths — no hardcoded editor directories.

set -e

echo "🗑️  Uninstalling DevFlow Framework..."
echo ""

# --purge-memory (or DEVFLOW_PURGE_MEMORY=1, for the piped PowerShell launcher)
# also deletes the framework memory (shared/framework-memory.md). Without it the
# memory is kept: it holds lessons from every project, not code.
PURGE_MEMORY=false
[[ "${DEVFLOW_PURGE_MEMORY:-}" == "1" ]] && PURGE_MEMORY=true
DEVFLOW_EDITOR=""
DEVFLOW_YES="${DEVFLOW_YES:-0}"
for _arg in "$@"; do
  case "$_arg" in
    --purge-memory) PURGE_MEMORY=true ;;
    --editor=*) DEVFLOW_EDITOR="${_arg#--editor=}" ;;
    --yes|--non-interactive|-y) DEVFLOW_YES=1 ;;
  esac
done
# --editor <id> without '=' (needs lookahead — handled here, not in the loop above)
for (( _i=1; _i<=$#; _i++ )); do
  if [[ "${!_i}" == "--editor" ]]; then
    _j=$((_i+1)); DEVFLOW_EDITOR="${!_j:-}"
  fi
done

# Allow overriding the source repository
DEVFLOW_REPO="${DEVFLOW_REPO:-https://github.com/abdias98/DevFlow.git}"

# ── Detect OS ────────────────────────────────────────────────────────────────
if [[ "$OSTYPE" == "darwin"* ]]; then
  OS_NAME="macOS"
elif [[ "$OSTYPE" == "linux"* ]]; then
  OS_NAME="Linux"
elif [[ "$OSTYPE" == "msys" || "$OSTYPE" == "cygwin" || "$OSTYPE" == "win32" ]]; then
  OS_NAME="Windows"
else
  echo "❌ Unsupported OS: $OSTYPE"
  exit 1
fi

echo "📍 Detected OS: $OS_NAME"
echo ""

# ── YAML helpers ───────────────────────────────────────────────────────────────

parse_yaml_value() {
  local file="$1" section="$2" key="$3"
  if [[ -z "$section" ]]; then
    awk "
      /^${key}:/ {
        sub(/^${key}: */, \"\")
        gsub(/^['\"]|['\"]$/, \"\")
        print
        exit
      }
    " "$file"
  else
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

# ── Locate profiles directory ─────────────────────────────────────────────────
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
if [ -d "$SCRIPT_DIR/editor-profiles" ]; then
  SOURCE_DIR="$SCRIPT_DIR"
else
  echo "📥 Downloading profiles from GitHub: $DEVFLOW_REPO"
  TEMP_DIR=$(mktemp -d)
  trap 'rm -rf "${TEMP_DIR:?}"' EXIT
  if ! command -v git >/dev/null 2>&1; then
    echo "❌ Git is required to download editor profiles, but it is not installed or not in PATH."
    exit 1
  fi
  if ! git clone --depth 1 "$DEVFLOW_REPO" "$TEMP_DIR" 2>/dev/null; then
    echo "❌ Failed to clone repository. Check your internet connection or GitHub access."
    exit 1
  fi
  SOURCE_DIR="$TEMP_DIR"
fi

# ── Interactive editor selection ──────────────────────────────────────────────
ALL_PROFILES=()
for profile_yaml in "$SOURCE_DIR"/editor-profiles/*.yaml; do
  [ -f "$profile_yaml" ] || continue
  profile_id="$(parse_yaml_value "$profile_yaml" "" "id")"
  [[ -z "$profile_id" ]] && continue
  ALL_PROFILES+=("$profile_yaml")
done

if [ ${#ALL_PROFILES[@]} -eq 0 ]; then
  echo "❌ No editor profiles found."
  exit 1
fi

echo "📍 Select editor to uninstall from:"
echo ""
idx=1
for p in "${ALL_PROFILES[@]}"; do
  name="$(parse_yaml_value "$p" "" "display_name")"
  printf "  %d) %s\n" "$idx" "$name"
  idx=$((idx + 1))
done
echo ""

while true; do
  if [[ -n "$DEVFLOW_EDITOR" ]]; then
    _found=""
    for p in "${ALL_PROFILES[@]}"; do
      if [[ "$(parse_yaml_value "$p" "" "id")" == "$DEVFLOW_EDITOR" ]]; then _found="$p"; break; fi
    done
    if [[ -z "$_found" ]]; then echo "❌ Unknown --editor '$DEVFLOW_EDITOR'."; exit 1; fi
    SELECTED_PROFILE="$_found"
    break
  fi
  if [[ "$DEVFLOW_YES" == "1" ]]; then
    echo "❌ --yes requires --editor <id> for uninstall (refusing to guess what to delete)."
    exit 1
  fi
  if [[ ! -t 0 ]]; then
    echo "❌ No TTY detected — re-run with --editor <id> (see install.sh --help)."
    exit 1
  fi
  read -rp "Enter number [1-${#ALL_PROFILES[@]}]: " choice
  if [[ "$choice" =~ ^[0-9]+$ ]] && [ "$choice" -ge 1 ] && [ "$choice" -le "${#ALL_PROFILES[@]}" ]; then
    SELECTED_PROFILE="${ALL_PROFILES[$((choice - 1))]}"
    break
  else
    echo "  ❌ Invalid choice. Please enter a number between 1 and ${#ALL_PROFILES[@]}."
  fi
done

# ── Resolve USER_DIR from the selected profile YAML ──────────────────────────
EDITOR_NAME="$(parse_yaml_value "$SELECTED_PROFILE" "" "display_name")"
raw_user_dir="$(parse_yaml_value "$SELECTED_PROFILE" "user_dir" "$OS_NAME")"
if [[ -z "$raw_user_dir" ]]; then
  echo "❌ Profile '$(basename "$SELECTED_PROFILE")' does not define user_dir for OS '$OS_NAME'."
  exit 1
fi
USER_DIR="${raw_user_dir//\$HOME/$HOME}"
USER_DIR="${USER_DIR//\$APPDATA/${APPDATA:-}}"

raw_skills="$(parse_yaml_value "$SELECTED_PROFILE" "paths" "skills")"
raw_prompts="$(parse_yaml_value "$SELECTED_PROFILE" "paths" "prompts")"
raw_instr="$(parse_yaml_value "$SELECTED_PROFILE" "paths" "instructions")"
raw_agents="$(parse_yaml_value "$SELECTED_PROFILE" "paths" "agents")"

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

# Safety: abort if any resolved path is empty, a filesystem root, or the user's
# own home / editor root (a bad profile must never wipe those).
for _var in USER_DIR SKILLS_DIR PROMPTS_DIR INSTR_DIR AGENTS_DIR; do
  _val="${!_var}"
  if [[ -z "$_val" || "$_val" == "/" || "$_val" == "//" || "$_val" == "$HOME" || "$_val" == "$USER_DIR" ]]; then
    echo "❌ Resolved path for $_var is empty or unsafe ('$_val'). Aborting."
    exit 1
  fi
done

echo "📍 Uninstalling from: $EDITOR_NAME"
echo "📍 Skills    → $SKILLS_DIR"
echo "📍 Prompts   → $PROMPTS_DIR"
echo ""

# ── Remove agents ─────────────────────────────────────────────────────────────
for agent_file in "$AGENTS_DIR"/devflow*.agent.md; do
  if [ -f "$agent_file" ]; then
    rm -f "$agent_file"
    echo "  ✓ Removed agent: $(basename "$agent_file")"
  fi
done

# ── Remove prompts ────────────────────────────────────────────────────────────
for prompt_file in "$PROMPTS_DIR"/devflow*.prompt.md; do
  if [ -f "$prompt_file" ]; then
    rm -f "$prompt_file"
    echo "  ✓ Removed prompt: $(basename "$prompt_file")"
  fi
done

# ── Remove skills (devflow/, devflow-*, and shared) ──────────────────────────
for skill_dir in "$SKILLS_DIR"/devflow/ "$SKILLS_DIR"/devflow-*/; do
  if [ -d "$skill_dir" ]; then
    rm -rf "$skill_dir"
    echo "  ✓ Removed skill: $(basename "$skill_dir")"
  fi
done

# A PR watch job (devflow-ctl pr watch) that runs this install's devflow-ctl
# would fail on every pass once it is gone: stop it first. A job that runs
# another editor's install is left alone.
_ctl="$SKILLS_DIR/shared/bin/devflow-ctl"
if [ -x "$_ctl" ] && "$_ctl" pr watch status 2>/dev/null | grep -q "^PR watch: on"; then
  _job_ctl="$("$_ctl" memory path 2>/dev/null)/registry/watch.state"
  if [ -f "$_job_ctl" ] && grep -qxF "ctl=$(cd "$(dirname "$_ctl")" && pwd)/devflow-ctl" "$_job_ctl"; then
    "$_ctl" pr watch stop >/dev/null 2>&1 && echo "  ✓ Stopped the PR watch job (it ran this install's devflow-ctl)"
  fi
fi

if [ -d "$SKILLS_DIR/shared" ]; then
  rm -rf "$SKILLS_DIR/shared"
  echo "  ✓ Removed shared rules: shared/"
fi

# ── Remove instructions (only devflow-*) ──────────────────────────────────────
for instr_file in "$INSTR_DIR"/devflow-*.instructions.md; do
  if [ -f "$instr_file" ]; then
    rm -f "$instr_file"
    echo "  ✓ Removed instructions: $(basename "$instr_file")"
  fi
done

# ── Framework memory (kept unless --purge-memory) ────────────────────────────
# Same resolution as devflow-ctl's _mem_home and install.sh — keep in sync.
if [[ -n "${DEVFLOW_HOME:-}" ]]; then
  MEMORY_HOME="$DEVFLOW_HOME"
elif [[ -n "${XDG_DATA_HOME:-}" ]]; then
  MEMORY_HOME="$XDG_DATA_HOME/devflow"
elif [[ "$OS_NAME" == "Windows" && -n "${LOCALAPPDATA:-}" ]]; then
  MEMORY_HOME="$LOCALAPPDATA/devflow"
else
  MEMORY_HOME="$HOME/.local/share/devflow"
fi
if [ -d "$MEMORY_HOME" ]; then
  if $PURGE_MEMORY; then
    if [[ -z "$MEMORY_HOME" || "$MEMORY_HOME" == "/" || "$MEMORY_HOME" == "$HOME" ]]; then
      echo "  ❌ Refusing to purge unsafe memory path '$MEMORY_HOME'"
    else
      rm -rf "${MEMORY_HOME:?}"
      echo "  ✓ Purged framework memory: $MEMORY_HOME"
    fi
  else
    # This profile is gone: drop its entry from the installs registry, so
    # `devflow-ctl update` no longer lists it as an install to update.
    _uninstalled_id="$(parse_yaml_value "$SELECTED_PROFILE" "" "id")"
    if [[ -n "$_uninstalled_id" && -f "$MEMORY_HOME/installs/$_uninstalled_id" ]]; then
      rm -f "$MEMORY_HOME/installs/$_uninstalled_id"
      echo "  ✓ Removed from the installs registry: $_uninstalled_id"
    fi
    echo "  • Kept framework memory: $MEMORY_HOME (shared by every editor; pass --purge-memory to delete it)"
  fi
fi

# ── Global gitignore: remove DevFlow entries, restore previous excludesFile ──
GLOBAL_GITIGNORE="$HOME/.gitignore_global"
for entry in ".agents/" ".github/instructions/devflow-*.instructions.md" ".github/prompts/devflow*.prompt.md"; do
  # Literal entries only (glob patterns stay — they may predate DevFlow).
  if [[ "$entry" != *"*"* ]] && grep -qxF "$entry" "$GLOBAL_GITIGNORE" 2>/dev/null; then
    grep -vxF "$entry" "$GLOBAL_GITIGNORE" > "$GLOBAL_GITIGNORE.tmp" && mv "$GLOBAL_GITIGNORE.tmp" "$GLOBAL_GITIGNORE"
    echo "  ✓ Removed gitignore entry: $entry"
  fi
done
if [[ -f "$HOME/.gitignore_global.devflow-backup-excludes" ]]; then
  _prev="$(cat "$HOME/.gitignore_global.devflow-backup-excludes" 2>/dev/null || true)"
  if [[ -n "$_prev" ]]; then
    git config --global core.excludesFile "$_prev" 2>/dev/null || true
    echo "  ✓ Restored previous core.excludesFile: $_prev"
  fi
  rm -f "$HOME/.gitignore_global.devflow-backup-excludes"
fi

echo ""
echo "✅ DevFlow Framework uninstalled successfully from $EDITOR_NAME!"
echo ""
echo "📝 To reinstall, run:"
echo "   bash <(curl -fsSL https://raw.githubusercontent.com/abdias98/DevFlow/main/install.sh)"
echo ""
