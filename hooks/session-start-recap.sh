#!/usr/bin/env bash
# SessionStart hook: on session start, clear, compact, or resume, it injects a recap
# of the current branch's ticket (workflow step from the spec) plus the uncommitted
# files, and a directive to run /catchup right away to recover the full state and
# reconcile against the code before any new work. It only prompts /catchup when there
# is a spec or code in flight, so plain master or meta sessions stay quiet.
#
# Wired as a plugin hook in hooks/hooks.json (SessionStart, matcher
# startup|clear|compact|resume), invoked via ${CLAUDE_PLUGIN_ROOT}. The spec it
# reads still lives in the CODE repo's .claude/specs/, not in the plugin.
#
# Test it on your shell first. If it is not Git Bash, adapt the command.

cat >/dev/null 2>&1  # discard the JSON on stdin, we do not need it

branch="$(git branch --show-current 2>/dev/null)"
[ -z "$branch" ] && exit 0

root="$(git rev-parse --show-toplevel 2>/dev/null)"
spec="$root/.claude/specs/$branch.md"
changes="$(git status --short 2>/dev/null | head -n 20)"

if [ -f "$spec" ]; then
  # Current step (the first one in [~]) or, if none, the first pending.
  current="$(grep -E '^- \[~\] ' "$spec" | head -n1 | sed -E 's/^- \[~\] //')"
  [ -z "$current" ] && current="$(grep -E '^- \[ \] ' "$spec" | head -n1 | sed -E 's/^- \[ \] //')"
  pipeline="$(bash "${CLAUDE_PLUGIN_ROOT:-$root/.claude}/statusline.sh" </dev/null 2>/dev/null)"
  printf 'Ticket %s workflow. Pipeline: %s.' "$branch" "$pipeline"
  [ -n "$current" ] && printf ' Current step: %s.' "$current"
  printf '\n'
elif [ -n "$changes" ]; then
  printf 'Branch %s has no spec (/ticket not run), but there is code in flight.\n' "$branch"
else
  # No ticket and nothing uncommitted (e.g. master doing workflow or meta work): stay quiet.
  exit 0
fi

[ -n "$changes" ] && printf 'Uncommitted (code in flight):\n%s\n' "$changes"
printf 'Run /catchup now, before anything else, to recover the full state and reconcile against the code, then wait for the go.\n'
