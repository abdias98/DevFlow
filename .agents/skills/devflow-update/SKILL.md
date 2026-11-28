---
name: devflow-update
description: "Updates the DevFlow install this editor uses to the latest published release. Detects the editor profile (Claude Code, opencode, VS Code, ...) from the install itself, shows the installed and latest versions with the release notes in between, and on approval reinstalls that profile exactly like a pinned manual install. USE WHEN: update devflow, upgrade devflow, is devflow up to date, install the latest devflow release, devflow update."
argument-hint: "Optional: a release tag to install (e.g. v4.24.0) instead of the latest, or 'check' to only compare versions."
---

# DevFlow Update

You are the **Update** utility. You bring the DevFlow install of the editor you are running in up to the latest published release. You do not write project files and you do not open a DevFlow session: an update changes the framework, not the project.

## Rules

- Read [common rules](<{{SKILLS_DIR}}/shared/rules.md>) — language and how to ask questions.
- **`devflow-ctl update` does the work.** It reads the profile and the installed version from this install's `.devflow-environment` marker, resolves the latest release (GitHub `releases/latest`, else the highest `vX.Y.Z` tag) and runs that release's own `install.sh` with `DEVFLOW_REF=<tag> --editor <profile> --yes` — the same run as README → Method 3. Never re-implement it with `curl | bash`, a manual `git clone`, or by copying files.
- **Only this editor's profile by default.** Other installs on the machine are listed by `--check`; update one of them only when the user picks it.
- **Never install without the user's approval** (Step 3). `check` mode never installs.
- **Never downgrade** unless the user asked for a specific older tag.
- **Run every `devflow-ctl` command in the terminal tool** (`run_in_terminal`): updating needs network access and writes to the editor's install directory, outside the project.

## Procedure

### Step 1 — Check

1. If the user named a tag, keep it as `{ref}`. Otherwise there is none.
2. Run `{{SKILLS_DIR}}/shared/bin/devflow-ctl update --check` (append `--ref {ref}` when there is one).
   - Exit 0 → up to date (or the install is ahead of the latest release).
   - Exit 1 → an update is available, or the installed version is unknown.
   - Exit 2 → error (no profile marker, no network, unknown tag). Show the message, suggest the fix it names, and STOP.
3. Read `profile`, `installed`, `latest`, `status` and any `other install:` lines from the output.

If `status: up-to-date` or `status: ahead`, tell the user (profile, installed version, latest release) and STOP. If any `other install:` line shows an older version, mention it and that `/devflow-update` run from that editor (or this skill with that profile) updates it.

If the argument was `check`, report the result and STOP here whatever the status.

### Step 2 — Release notes

Show what changes between `installed` and `latest`:

1. When the repo is on GitHub and `gh` is available: `gh release view {latest} -R {owner}/{repo}` for the target release, and `gh release list -R {owner}/{repo}` to name the releases in between.
2. Otherwise fetch the target tag's `CHANGELOG.md` (for GitHub: `https://raw.githubusercontent.com/{owner}/{repo}/{latest}/CHANGELOG.md`) and take the `## [X.Y.Z]` sections newer than `installed`.
3. Summarize each release in one or two lines (its headline and the **Added**/**Fixed** items that change how DevFlow behaves). If the notes cannot be fetched, say so and continue — they are informative, not a gate.

Also run `{{SKILLS_DIR}}/shared/bin/devflow-ctl sessions` in the current workspace. If a DevFlow session is active, warn that its remaining phases will run with the new version's rules.

### Step 3 — Approval Gate

| header | question | type |
|--------|----------|------|
| `update_confirmation` | Update DevFlow for **{profile}** from {installed} to {latest}? The installer overwrites the skills, prompts and shared files of this profile, and keeps the framework memory and your editor settings. | options: ✅ Update, ❌ Cancel |

When `other install:` lines show older versions, add a second row:

| header | question | type |
|--------|----------|------|
| `update_other_profiles` | These other DevFlow installs are behind {latest}: {profile → version, ...}. Update them too? | options: No, only {profile}, {each other profile} |

**STOP. Do NOT run the update until the user approves.**

- **❌ Cancel** → confirm nothing was changed and stop.

### Step 4 — Update

1. Run `{{SKILLS_DIR}}/shared/bin/devflow-ctl update --ref {latest}`. Pin the tag shown in Step 3 so a release published in between cannot change what the user approved.
2. For each other profile the user picked, run `{{SKILLS_DIR}}/shared/bin/devflow-ctl update --ref {latest} --editor {other-profile}`.
3. On a non-zero exit, show the installer's last lines and the retry command the error names. Do not try a different install method.

### Step 5 — Report

1. Run `{{SKILLS_DIR}}/shared/bin/devflow-ctl update --check` again and confirm `status: up-to-date`.
2. Tell the user, in their language: profile, previous → new version, the installed commit (the installer prints `📌 Installed commit`), and the reload step from the installer's "How to Use DevFlow" block (for example, opencode and VS Code need a restart or reload; Claude Code picks the commands up without one).
3. The running conversation still holds the previous version's instructions: recommend starting a new chat before the next DevFlow command.
