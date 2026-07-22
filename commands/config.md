---
description: Set up or edit your personal workflow config (your team and your chat language)
allowed-tools:
  - Read
  - Write
  - Edit
---

# Command: /config

Set up or edit your personal config in `.claude/my-config.md`. Run it the first time you use the workflow so it knows your team (to resolve your Jira prefix and module from the VAS team registry) and the language to talk to you in. Re-run it anytime to edit.

Communicate in the dev's chat language (`my-config.md`). Most important: talk simple, clear, short, and direct, with plain examples and a diagram when it helps. No makeup, no buzzwords, no drama, never a wall of text, but not telegraphic. Also be critical: challenge the dev, never agree just to please, verify claims against the code. Apply this, do not just acknowledge it.

## Steps

1. **Read the current config** if `.claude/my-config.md` exists, to show what is set today. If it does not exist, this is a first-time setup.

2. **Ask for the team.** Show the VAS teams and ask which one the dev belongs to. The team resolves their Jira prefix and their domains folder:

   | Team | Jira prefix | Domains folder |
   | --- | --- | --- |
   | Genetics (also called UDS) | GT | `domains/genetics/` |
   | Omega | TOM | `domains/pulse/` |
   | Orion | TOR | `domains/pulse/` |
   | Cloudvengers | CVT | `domains/pulse/` |

   Rules are organized per product, not per team: the three Pulse teams share `domains/pulse/`.

3. **Ask for the chat language.** Ask which language the workflow should talk to them in (e.g. Spanish, English).

4. **Write `.claude/my-config.md`** with the answers:

   ```markdown
   # My workflow config (personal, never shared, git-excluded)

   This file is yours. It tells the workflow which team you belong to (so it resolves your Jira prefix and module from the VAS team registry) and which language to talk to you in.

   | Key | Value |
   | --- | --- |
   | Team | <team> |
   | Chat language | <language> |
   ```

5. **Confirm** what was saved and remind that they can re-run `/config` anytime to change it.
