---
description: Set up or edit your personal workflow config (your team and your chat language)
allowed-tools:
  - Read
  - Write
  - Edit
  - Bash
---

# Command: /config

Set up or edit your personal config in `.claude/my-config.md`, and wire the workflow's status line into this repo. Run it the first time you use the workflow so it knows your team (to resolve your Jira prefix and module from the VAS team registry) and the language to talk to you in. Re-run it anytime to edit, or to refresh the status line after a plugin update.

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

5. **Set up the status line.** The workflow ships a status line that shows the ticket's step pipeline (`spec ✓ → implement ◉ 2/3 → pr ◌ → review ◌ → wrap ◌`). A plugin **cannot** set the `statusLine` field itself (Claude Code only lets a plugin contribute `agent` and `subagentStatusLine`), so this command wires it into the dev's settings, once, with no manual step for the dev.

   a. **Copy the plugin's `statusline.sh` to a stable path.** The plugin's own copy lives at a path that changes on every update, so copy it to `~/.claude/`, which is stable:

      ```bash
      SRC="$HOME/.claude/plugins/marketplaces/fe-workflow/statusline.sh"
      [ -f "$SRC" ] || SRC="$(ls -t "$HOME"/.claude/plugins/cache/fe-workflow/fe-workflow/*/statusline.sh 2>/dev/null | head -n1)"
      if [ -f "$SRC" ]; then cp "$SRC" "$HOME/.claude/fe-workflow-statusline.sh"; echo "status line script copied"; else echo "statusline.sh not found, skipping the status line"; fi
      ```

      If it prints "not found", skip b and c, tell the dev the status line could not be wired, and continue (the rest of `/config` still worked).

   b. **Add the `statusLine` to `.claude/settings.local.json`** (project level, so it only shows in this repo). **Merge, do not clobber the other keys** (`permissions`, `enabledPlugins`, ...): read the file, add or update this one key, keep everything else, write it back. If the file does not exist, create it with just this key:

      ```json
      { "statusLine": { "type": "command", "command": "bash ~/.claude/fe-workflow-statusline.sh" } }
      ```

   c. **Tell the dev the status line appears after a restart** of Claude Code, since settings are read at startup.

6. **Confirm** what was saved and remind that they can re-run `/config` anytime to change it or to refresh the status line.
