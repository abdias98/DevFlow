#!/usr/bin/env bats
#
# Behavioral suite for `devflow-ctl update` — reinstalling an editor profile at
# the latest published release, the way a pinned manual install does.
#
# Releases come from throwaway git repositories with vX.Y.Z tags (and, for the
# GitHub path, a releases/latest JSON served over file://), so nothing here
# touches the network or the real HOME.
#
# Run: npm test   (or: ./node_modules/.bin/bats tests/devflow-update.bats)

setup() {
  REPO="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
  CTL="$REPO/.agents/skills/shared/bin/devflow-ctl"
  export DEVFLOW_SESSION_ROOT="$BATS_TEST_TMPDIR/session"
  export DEVFLOW_HOME="$BATS_TEST_TMPDIR/devflow-home"
  export DEVFLOW_MEMORY_VIEW="$BATS_TEST_TMPDIR/framework-memory-view.md"
  export DEVFLOW_RELEASE_API=off
  export GIT_CONFIG_NOSYSTEM=1
  export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
}

# install_ctl <marker-lines> — a devflow-ctl next to a .devflow-environment marker,
# laid out like an install (shared/bin/devflow-ctl + shared/.devflow-environment).
install_ctl() {
  mkdir -p "$BATS_TEST_TMPDIR/shared/bin"
  cp "$CTL" "$BATS_TEST_TMPDIR/shared/bin/devflow-ctl"
  printf '%b' "$1" > "$BATS_TEST_TMPDIR/shared/.devflow-environment"
  ICTL="$BATS_TEST_TMPDIR/shared/bin/devflow-ctl"
}

# tag_repo <dir> <tag>... — an empty-ish git repo with the given tags.
tag_repo() {
  local dir="$1" t; shift
  git init -q "$dir"
  git -C "$dir" commit -q --allow-empty -m init
  for t in "$@"; do git -C "$dir" tag "$t"; done
}

@test "update --check: up to date when the marker version is the latest tag" {
  install_ctl 'profile: claude-code\nversion: 4.24.0\n'
  tag_repo "$BATS_TEST_TMPDIR/rel" v4.23.1 v4.24.0
  DEVFLOW_REPO="$BATS_TEST_TMPDIR/rel" run "$ICTL" update --check
  [ "$status" -eq 0 ]
  [[ "$output" == *"profile: claude-code"* ]]
  [[ "$output" == *"latest: v4.24.0 (tag)"* ]]
  [[ "$output" == *"status: up-to-date"* ]]
}

@test "update --check: exits 1 when a newer release exists" {
  install_ctl 'profile: opencode\nversion: 4.23.1\n'
  tag_repo "$BATS_TEST_TMPDIR/rel" v4.23.1 v4.24.0
  DEVFLOW_REPO="$BATS_TEST_TMPDIR/rel" run "$ICTL" update --check
  [ "$status" -eq 1 ]
  [[ "$output" == *"installed: 4.23.1 (marker)"* ]]
  [[ "$output" == *"status: update-available"* ]]
}

@test "update --check: tags compare as versions, not text (v4.10.0 > v4.9.0)" {
  install_ctl 'profile: claude-code\nversion: 4.9.0\n'
  tag_repo "$BATS_TEST_TMPDIR/rel" v4.9.0 v4.10.0 v4.2.0 not-a-release
  DEVFLOW_REPO="$BATS_TEST_TMPDIR/rel" run "$ICTL" update --check
  [ "$status" -eq 1 ]
  [[ "$output" == *"latest: v4.10.0 (tag)"* ]]
}

@test "update --check: GitHub releases/latest wins over the highest tag" {
  install_ctl 'profile: claude-code\nversion: 4.23.1\n'
  mkdir -p "$BATS_TEST_TMPDIR/api/repos/o/r/releases"
  printf '{\n  "url": "x",\n  "tag_name": "v4.24.0",\n  "draft": false\n}\n' \
    > "$BATS_TEST_TMPDIR/api/repos/o/r/releases/latest"
  DEVFLOW_RELEASE_API=on DEVFLOW_GITHUB_API="file://$BATS_TEST_TMPDIR/api" \
    DEVFLOW_REPO="https://github.com/o/r.git" run "$ICTL" update --check
  [ "$status" -eq 1 ]
  [[ "$output" == *"latest: v4.24.0 (release)"* ]]
}

@test "update: never downgrades an install that is ahead of the latest release" {
  install_ctl 'profile: claude-code\nversion: 5.0.0\n'
  tag_repo "$BATS_TEST_TMPDIR/rel" v4.24.0
  DEVFLOW_REPO="$BATS_TEST_TMPDIR/rel" run "$ICTL" update
  [ "$status" -eq 0 ]
  [[ "$output" == *"status: ahead"* ]]
  [[ "$output" == *"not downgrading"* ]]
}

@test "update: falls back to the machine-wide version for installs without a marker version" {
  install_ctl 'profile: claude-code\n'
  mkdir -p "$DEVFLOW_HOME"
  printf 'source_dir=\nsource_repo=x\nversion=4.23.1\n' > "$DEVFLOW_HOME/config"
  tag_repo "$BATS_TEST_TMPDIR/rel" v4.24.0
  DEVFLOW_REPO="$BATS_TEST_TMPDIR/rel" run "$ICTL" update --check
  [ "$status" -eq 1 ]
  [[ "$output" == *"installed: 4.23.1 (machine-wide config"* ]]
}

@test "update --check: lists the other installs from the installs registry" {
  install_ctl 'profile: claude-code\nversion: 4.24.0\n'
  mkdir -p "$DEVFLOW_HOME/installs"
  printf 'skills_dir=/x/skills\nversion=4.23.1\n' > "$DEVFLOW_HOME/installs/opencode"
  printf 'skills_dir=/y\nversion=4.24.0\n' > "$DEVFLOW_HOME/installs/claude-code"
  tag_repo "$BATS_TEST_TMPDIR/rel" v4.24.0
  DEVFLOW_REPO="$BATS_TEST_TMPDIR/rel" run "$ICTL" update --check
  [ "$status" -eq 0 ]
  [[ "$output" == *"other install: opencode 4.23.1 → /x/skills"* ]]
  [[ "$output" != *"other install: claude-code"* ]]
}

@test "update: no marker and no --editor is a usage error" {
  mkdir -p "$BATS_TEST_TMPDIR/shared/bin"
  cp "$CTL" "$BATS_TEST_TMPDIR/shared/bin/devflow-ctl"
  run "$BATS_TEST_TMPDIR/shared/bin/devflow-ctl" update --check
  [ "$status" -eq 2 ]
  [[ "$output" == *"no profile"* ]]
}

@test "update: rejects a --ref or --editor that is not a plain name" {
  install_ctl 'profile: claude-code\n'
  run "$ICTL" update --ref 'v1;rm -rf x'
  [ "$status" -eq 2 ]
  [[ "$output" == *"invalid --ref"* ]]
  run "$ICTL" update --editor '../x'
  [ "$status" -eq 2 ]
  [[ "$output" == *"invalid --editor"* ]]
}

@test "update: unreachable repository is an error, not a silent no-op" {
  install_ctl 'profile: claude-code\nversion: 4.23.1\n'
  DEVFLOW_REPO="$BATS_TEST_TMPDIR/missing" run "$ICTL" update --check
  [ "$status" -eq 2 ]
  [[ "$output" == *"could not resolve the latest release"* ]]
}

# ── End to end: a real install, then an update to a newer tagged release ─────

@test "update: reinstalls the profile at the latest tag and records it" {
  home="$BATS_TEST_TMPDIR/home"
  mkdir -p "$home"
  # 1. A local install, the way a user installs from a clone (Method 2).
  env -u DEVFLOW_HOME -u XDG_DATA_HOME HOME="$home" \
    bash "$REPO/install.sh" --editor claude-code --yes >"$BATS_TEST_TMPDIR/install.log" 2>&1
  marker="$home/.claude/commands/shared/.devflow-environment"
  grep -q '^ref: local$' "$marker"
  grep -q "^source_dir=$REPO$" "$home/.local/share/devflow/config"

  # 2. A newer release: this tree, versioned 9.9.9 and tagged v9.9.9.
  rel="$BATS_TEST_TMPDIR/rel"
  mkdir -p "$rel"
  (cd "$REPO" && tar --exclude=./.git --exclude=./node_modules --exclude=./eval --exclude=./docs -cf - .) | tar -C "$rel" -xf -
  awk '!d && /"version":/ { sub(/"version": *"[^"]*"/, "\"version\": \"9.9.9\""); d = 1 } 1' \
    "$rel/package.json" > "$rel/package.json.new" && mv "$rel/package.json.new" "$rel/package.json"
  git -C "$rel" init -q && git -C "$rel" add -A && git -C "$rel" commit -q -m release && git -C "$rel" tag v9.9.9

  # 3. Update from the installed devflow-ctl.
  run env -u DEVFLOW_HOME -u XDG_DATA_HOME HOME="$home" DEVFLOW_REPO="$rel" \
    "$home/.claude/commands/shared/bin/devflow-ctl" update
  [ "$status" -eq 0 ]
  [[ "$output" == *"claude-code updated"*"v9.9.9"* ]]
  grep -q '^profile: claude-code$' "$marker"
  grep -q '^version: 9.9.9$' "$marker"
  grep -q '^ref: v9.9.9$' "$marker"
  grep -q '^version=9.9.9$' "$home/.local/share/devflow/installs/claude-code"
  # A remote install keeps the clone the local install recorded.
  grep -q "^source_dir=$REPO$" "$home/.local/share/devflow/config"

  # 4. Nothing left to do.
  run env -u DEVFLOW_HOME -u XDG_DATA_HOME HOME="$home" DEVFLOW_REPO="$rel" \
    "$home/.claude/commands/shared/bin/devflow-ctl" update
  [ "$status" -eq 0 ]
  [[ "$output" == *"already at v9.9.9"* ]]
}
