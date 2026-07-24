#!/usr/bin/env bash
# Workflow status line: shows the current ticket's step pipeline, colored.
# Reads the `## Workflow` block of the branch's spec and prints:
#   spec ✓  →  implement ◉ 2/3  →  pr ◌  →  review »  →  wrap ◌
# Colors: done green, in progress yellow (#fcba03), pending gray, skipped dim gray (»).
# (no branch: the terminal already shows that natively)
#
# /config wires this in automatically: it copies this file to ~/.claude/fe-workflow-statusline.sh
# and sets "statusLine" in the repo's .claude/settings.local.json to run it. A plugin cannot set
# the statusLine field itself (only agent and subagentStatusLine), so /config does it.
#
# Note: if this does not run well on your shell, use the native /statusline
# command and describe what you want (read the ## Workflow block and the ## Tasks
# of the branch's spec and print the colored pipeline). Claude Code generates the
# script for your shell.

# Claude Code passes JSON on stdin; we do not need it, the branch comes from git.
cat >/dev/null 2>&1

branch="$(git branch --show-current 2>/dev/null)"
[ -z "$branch" ] && { printf 'no branch'; exit 0; }

root="$(git rev-parse --show-toplevel 2>/dev/null)"
spec="$root/.claude/specs/$branch.md"
[ -f "$spec" ] || { printf '(no spec, run /ticket)'; exit 0; }

# ANSI colors. Each state has its own color, the icon reinforces it.
GREEN=$'\033[32m'    # done
YELLOW=$'\033[38;2;252;186;3m'   # in progress (#fcba03, NOT bold; bold made it pale and washed out)
GRAY=$'\033[37m'     # pending
DIM=$'\033[90m'      # skipped and arrows (least important)
RESET=$'\033[0m'

# One colored segment for a step: reads its line in the ## Workflow block,
# picks color + icon by state, prints "step icon extra" in that color.
#   done ✓ (green)  in progress ◉ (yellow)  skipped » (dim)  pending ◌ (gray)
seg() {
  local step="$1" extra="$2" line color icon
  line="$(grep -E "^- \[[ x~-]\] $step$" "$spec" | head -n1)"
  case "$line" in
    *"[x]"*) color="$GREEN";  icon='✓' ;;
    *"[~]"*) color="$YELLOW"; icon='◉' ;;
    *"[-]"*) color="$DIM";    icon='»' ;;
    *"[ ]"*) color="$GRAY";   icon='◌' ;;
    *)       color="$GRAY";   icon='·' ;;
  esac
  printf '%s%s %s%s%s' "$color" "$step" "$icon" "$extra" "$RESET"
}

# Implement sub-progress: tasks done / total.
sub=""
done_n="$(grep -cE '^- \[x\] Task' "$spec" 2>/dev/null)"
all_n="$(grep -cE '^- \[[ x]\] Task' "$spec" 2>/dev/null)"
[ "${all_n:-0}" -gt 0 ] && sub=" $done_n/$all_n"

arrow="${DIM}  →  ${RESET}"
printf '%s%s%s%s%s%s%s%s%s' \
  "$(seg spec)" "$arrow" \
  "$(seg implement "$sub")" "$arrow" \
  "$(seg pr)" "$arrow" \
  "$(seg review)" "$arrow" \
  "$(seg wrap)"
