---
description: "Update utility — updates this editor's DevFlow install to the latest published release. Detects the profile from the install, shows the release notes, asks for approval, then reinstalls like a pinned manual install."
agent: workspace
---

# DevFlow — Update

Update the DevFlow install of this editor to the latest release.

## Active Instructions

1. **Read common rules:** `{{SKILLS_DIR}}/shared/rules.md`
2. **Read Skill:** `{{SKILLS_DIR}}/devflow-update/SKILL.md`
3. **Follow the procedure** defined in the SKILL.md

## Summary

1. `devflow-ctl update --check` — profile, installed version, latest release, other installs.
2. Show the release notes between the installed version and the latest.
3. Ask for approval (and whether to update other outdated installs too).
4. `devflow-ctl update --ref <tag>` — runs that release's `install.sh` for this profile.
5. Confirm the new version and tell the user how to reload the editor.

**It never installs without approval and never downgrades unless a tag is requested.**

## Tag or `check` (optional)

${input}
