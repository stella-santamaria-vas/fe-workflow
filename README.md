# fe-workflow

A spec-driven, human-in-the-loop workflow for resolving Jira tickets with Claude Code, packaged as a plugin. One command per step, and the dev holds every gate: the agent proposes, you approve, you commit, you push.

**Status: experimental.** It lives in a personal account for now. Once the FE team adopts it, it moves to the `vas-dev` organization, where the whole team owns and maintains it.

## Install

```
/plugin marketplace add stella-santamaria-vas/fe-workflow
/plugin install fe-workflow@fe-workflow
```

Installed at the user level, but it ships **disabled by default**, so it only runs in the repos you turn it on in (see **Enabling it per repo** below). The first time you run it in a repo, it points you to `/config`, to set your team and chat language.

The marketplace clones over SSH by default. If `/plugin marketplace add` fails and you do not use SSH, set `CLAUDE_CODE_PLUGIN_PREFER_HTTPS=1` and retry.

## Update

```
/plugin marketplace update fe-workflow
/plugin update fe-workflow@fe-workflow
```

Run these by hand when you want the latest.

## The flow

```
/ticket → /implement → /pr → /review-comments → /wrap
```

One command per step. Nothing runs on its own: you type each one. `/status` and `/catchup` show or recover where a ticket is. `/qa-scenarios` and `/contract` are on-demand. `/guide` prints the whole flow in one screen. Read `docs/workflow-manual.md` once to understand how it all fits.

## What ships here, and what does not

This plugin ships the **tooling** only: the commands, subagents, hooks, statusline, and docs. Two kinds of thing stay out of it, on purpose:

| Lives in the CODE repo (committed) | Lives on your machine (local) |
| --- | --- |
| `domains/` — how the product behaves | `my-config.md` — your team and language |
| `team-conventions/` — how the team works | `settings.local.json` — your permissions |
| per-ticket `specs/<KEY>.md` — the ticket's contract, ships in its PR | `future-tickets.md` — your parking list |

The workflow reads and writes those in whatever repo you are working in. They never travel in the plugin.

## Enabling it per repo

The plugin installs **off** (`defaultEnabled: false`), so it shows up only where you enable it. Two ways:

- **Just you:** in that repo, add to `.claude/settings.local.json` (personal, git-excluded):
  ```json
  { "enabledPlugins": { "fe-workflow@fe-workflow": true } }
  ```
- **The whole team on that repo:** commit the same `enabledPlugins` block in the repo's `.claude/settings.json`. Everyone who has the plugin installed gets it enabled there, and nowhere else.

The plugin ships pointed at the FE app repo (test command, feature-toggle skill, acceptance-criteria section names). Adapting those to a non-FE repo is future work, tracked as the multi-repo refactor.

## Contributing

This is the team's shared workflow. Changes go through a **PR to this repo**. Merge = new version. Everyone picks it up with `/plugin update`. Keep changes reviewed, keep the specs magros.

## Docs

- `docs/workflow-manual.md` — full onboarding, read once
- `docs/workflow-guide.md` — the cheatsheet (`/guide`)
- `docs/workflow-how-it-works.md` — how the machinery works: files, state, hooks
- `docs/qa-handoff.md` — what FE hands to QA: the QA scenarios and FE verification
- `docs/workflow-style.md` — the communication style the commands follow
