# fe-workflow

A spec-driven, human-in-the-loop workflow for resolving Jira tickets with Claude Code, packaged as a plugin. One command per step, and the dev holds every gate: the agent proposes, you approve, you commit, you push.

## Install

```
/plugin marketplace add stella-santamaria-vas/fe-workflow
/plugin install fe-workflow@fe-workflow
```

Installed at the user level, so it works in every repo you open. After installing, run `/config` once to set your team and chat language.

## Update

```
/plugin marketplace update fe-workflow
/plugin update fe-workflow@fe-workflow
```

## The flow

```
/ticket → /implement → /pr → /review-comments → /wrap
```

One command per step. Nothing runs on its own: you type each one. `/status` and `/catchup` show or recover where a ticket is. `/qa-scenarios` and `/contract` are on-demand. `/guide` prints the whole flow in one screen. Read `docs/workflow-manual.md` once to understand how it all fits.

## What ships here, and what does not

This plugin ships the **tooling** only: the commands, subagents, hooks, statusline, and docs. Two kinds of thing stay out of it, on purpose:

| Lives in the CODE repo (committed) | Lives on your machine (local) |
| --- | --- |
| `domains/` — how the product behaves | per-ticket specs (`.claude/specs/`, gitignored) |
| `team-conventions/` — how the team works | `my-config.md`, `settings.local.json`, `future-tickets.md` |

The workflow reads and writes those in whatever repo you are working in. They never travel in the plugin.

## Per-repo setup

The plugin ships pointed at the FE app repo (test command, feature-toggle skill, section names). In a different repo, run `/setup` once to adapt those, or the commands will run the wrong build steps. See `commands/setup.md`.

## Contributing

This is the team's shared workflow. Changes go through a **PR to this repo**. Merge = new version. Everyone picks it up with `/plugin update`. Keep changes reviewed, keep the specs magros.

## Docs

- `docs/workflow-manual.md` — full onboarding, read once
- `docs/workflow-guide.md` — the cheatsheet (`/guide`)
- `docs/workflow-how-it-works.md` — how the machinery works: files, state, hooks
- `docs/qa-handoff.md` — what FE hands to QA: the QA scenarios and FE verification
- `docs/workflow-style.md` — the communication style the commands follow
