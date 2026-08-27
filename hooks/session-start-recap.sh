#!/usr/bin/env bash
# SessionStart hook: on session start, clear, compact, or resume, it injects a recap
# of the current branch's ticket (workflow step from the spec) plus the uncommitted
# files, and a directive to run /catchup right away to recover the full state and
# reconcile against the code before any new work. It only prompts /catchup when there
# is a spec or code in flight, so plain master or meta sessions stay quiet. On the very
# first run in a repo (no .claude/my-config.md yet) it greets the dev and points them
# to /config before anything else.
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

# First run in this repo: no personal config yet. Point to /config before anything else.
if [ -n "$root" ] && [ ! -f "$root/.claude/my-config.md" ]; then
  printf 'fe-workflow is not configured in this repo yet (no .claude/my-config.md). Run /config first to set your team, which resolves your Jira prefix and domains, and your chat language, before any other workflow command.\n'
  exit 0
fi

spec="$root/.claude/specs/$branch.md"

# Config and secret files are never "code in flight": .npmrc, .envrc (direnv), and
# any .env* file (.env, .env.local, .env.production, ...). We drop them from the recap
# so the session never surfaces or asks about them, and .env values stay out of the log.
ignore='([ /])(\.npmrc|\.envrc|\.env(\..*)?)$'
changes="$(git status --short 2>/dev/null | grep -vE "$ignore" | head -n 20)"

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
