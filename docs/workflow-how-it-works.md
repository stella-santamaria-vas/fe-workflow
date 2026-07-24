# How the workflow works: files, state, and hooks

A technical reference for how this workflow is built under the hood. For anyone who wants to understand the machinery, or adapt it to another repo or another agentic tool. It is not a how-to-use guide (that is `workflow-manual.md`). This explains what the Manual takes for granted: where the state is stored, how a run starts, how it knows to resume, and how each step is detected.

Everything here describes the real files in `.claude/`. Nothing is invented.

---

## 1. The one idea: the files are the engine

There is no engine process. No daemon, no server, no state-machine code running in the background. If you go looking for "the program that runs the workflow", there is none. The workflow is three plain things plus a reader:

```
   ┌─────────────────────────────────────────────────────┐
   │                    THE WORKFLOW                       │
   ├─────────────────────────────────────────────────────┤
   │   spec file      →   the STATE      (markdown)        │
   │   command files  →   the STEPS      (markdown prompts)│
   │   the agent      →   the RUNTIME    (reads + acts)    │
   │   grep           →   the STATE READER                 │
   └─────────────────────────────────────────────────────┘
          no engine  ·  no daemon  ·  no database
```

The reader of the state is `grep`. When something needs to know which step a ticket is on, it greps a block of checkboxes in the spec file. That is the whole trick, and it is why so many things a reader might expect are simply not there:

| You might expect | What is actually there |
| --- | --- |
| An engine or daemon | Nothing runs in the background |
| A database | One markdown file per ticket |
| A state machine | `grep` on a block of checkboxes |
| An orchestrator | The agent reading a prompt file |

Because the core is just files and grep, it ports to any agentic tool. What depends on Claude Code specifically is a thin layer of plumbing, and section 13 draws that line.

---

## 2. The spec file is the database

Every ticket has exactly one spec file, and it is the single source of truth. It is not a scratch note. It is a durable contract that travels in the PR and freezes at merge.

```
.claude/specs/<TICKET-KEY>.md
    born    →  /ticket writes it
    lives   →  every step reads and edits it
    frozen  →  at merge, it travels in the PR
```

Everything about the ticket's life is written in this file, so that a fresh session, or a different person, can pick it up from the file instead of from memory. Its anatomy:

| Section | What it holds | Who reads it |
| --- | --- | --- |
| `## Workflow` | The 5 steps and their state (checkboxes) | Statusline, SessionStart hook, every step command |
| `## Base branch` | The branch the PR targets | `/wrap`, `/qa-scenarios` (for diffing) |
| `## Domains` | The product-behavior files this ticket inherits | `spec-reviewer`, `/wrap`, `/review-comments` |
| Context sections | Background, Goal, Feature Toggle, tasks, Help, Related | The dev, and every command |
| `## Technical Plan` | The strategy and shape of the change | `/implement` |
| `## Tasks` | The executable breakdown, one checkbox each | `/implement`, the statusline |
| `## Contract` | Assumptions FE builds against, each `unconfirmed` | `/qa-scenarios`, `/wrap` |
| `## Pending` | Loose ends that do not block | `/catchup`, `/wrap` |
| `## Suggested QA scenarios` | Gherkin for QA + the Jira comment id marker | `/pr`, `/review-comments`, `/wrap` |
| `## FE Verification` | What FE actually checked, in neutral text | `/pr` publishes it, `/wrap` audits it |

Some sections only exist for some ticket types. A bug adds `## Issue` and `## Technical explanation`, a release adds `## Release TODOs`.

---

## 3. The join key: branch = ticket key = filename

One naming rule ties the whole system together: the branch name, the ticket key, and the spec filename are the same string. If you are on branch `GT-2965`, the spec is `.claude/specs/GT-2965.md`. That is the only link between git state and workflow state, and everything else derives from it.

```
   git branch  ─────────────────┐
   "GT-2965"                     │   the same string
                                 ▼
   .claude/specs/GT-2965.md   ◄──┘
       │
       │  the ## Workflow block inside
       ▼
   ┌──────────────┬─────────────────────┬───────────────────┐
   │  statusline  │  SessionStart hook   │  step commands    │
   │  (renders)   │  (recaps)            │  (read + edit)    │
   └──────────────┴─────────────────────┴───────────────────┘
```

Every reader (the statusline, the hook, each command) starts by running `git branch --show-current`, then opens `specs/<branch>.md`. There is no lookup table that maps branches to tickets. The name is the map. If the branch has no matching spec, the reader says so and stops.

---

## 4. The state model: the `## Workflow` block

At the top of every spec is a five-line block. The five steps are fixed, and the state of each is a single character inside the brackets.

```markdown
## Workflow
- [x] spec
- [~] implement
- [ ] pr
- [ ] review
- [ ] wrap
```

| Mark | State | Meaning |
| --- | --- | --- |
| `[x]` | done | the step finished |
| `[~]` | in progress | the ticket is on this step now |
| `[ ]` | pending | not started |
| `[-]` | skipped | deliberately not done (for example a spike with no PR) |

A step command moves its own mark forward as it runs: pending when it starts, in progress while it works, done when it finishes.

```
   [ ]  ──command starts──▶  [~]  ──command finishes──▶  [x]
 pending                 in progress                    done

   [-] skipped   ← set by hand, or by a command that decides the step does not apply
```

The reason going back and redoing a step never clobbers the others is that each command touches only its own line and leaves the other four alone.

```
   /pr   edits only:   - [~] pr   →   - [x] pr
         never touches:  spec · implement · review · wrap
```

Nothing enforces the block, so it can also be edited by hand when reality and the record disagree. "Which step is the ticket on" is answered by reading it: the `[~]` line, or if there is none, the first `[ ]`.

---

## 5. How a ticket starts

Nothing auto-starts. A human runs a command. That is the honest answer to "how does it know to begin". There is no trigger watching git, no webhook, no scheduler.

The start command is `/ticket <KEY>`. It confirms the branch, fetches the Jira ticket, builds the spec with the dev section by section, runs an adversarial review of the draft, and only after the dev approves, writes the spec file with the `## Workflow` block initialized.

```
   human runs:  /ticket GT-2965
        │
        ▼
   fetch Jira ─▶ build spec with dev ─▶ adversarial review ─▶ dev approves
        │
        ▼
   write specs/GT-2965.md
        ## Workflow
        - [x] spec          ◀── only this is done
        - [ ] implement
        - [ ] pr
        - [ ] review
        - [ ] wrap
```

From that moment the file exists and every reader can find the ticket's state. The remaining steps have the same shape, one command each, run by the dev when they are ready:

| Step | Command the human runs | What it flips |
| --- | --- | --- |
| spec | `/ticket` | creates the block, `spec` → `[x]` |
| implement | `/implement` | `implement` `[~]` → `[x]` |
| pr | `/pr` | `pr` `[~]` → `[x]` |
| review | `/review-comments` | `review` `[~]` → `[x]` |
| wrap | `/wrap` | `wrap` `[~]` → `[x]` |

Answering "yes, let's implement" in chat does nothing. Only running the command loads that step's rules (the convention checks, the self-review, the pre-push gates) and flips its checkbox.

---

## 6. How it knows to resume (and why nothing auto-runs)

Sessions end and context gets compacted. A fresh session tomorrow has no memory of yesterday. The workflow handles this with one hook that only orients, and one command that reconciles.

```
   session starts / clears / compacts / resumes
        │
        ▼
   SessionStart hook   (session-start-recap.sh)
        │   reads:   branch, spec, current step
        │   prints:  recap  +  "run /catchup"
        │   changes: NOTHING
        ▼
   human runs /catchup
        │   reads:   git (ground truth)  +  spec
        │   reconciles → the CODE WINS
        ▼
   reports where things are, then STOPS (starts no work)
```

The hook reads three things (the branch, the spec, the current step) and prints a recap. It does no work: it never changes the spec, runs a test, or moves a step. It exists so a new session opens already knowing what ticket it is on, instead of starting blind. What it prints depends on what it finds:

| Situation | What the hook prints |
| --- | --- |
| Spec exists | ticket + pipeline + current step, then "run /catchup" |
| No spec, code uncommitted | "code in flight, no spec", then "run /catchup" |
| No spec, nothing uncommitted | nothing (stays silent on plain master or meta work) |

It is wired in the plugin's `hooks/hooks.json`:

```json
"SessionStart": [
  { "matcher": "startup|clear|compact|resume",
    "hooks": [ { "type": "command", "command": "bash ${CLAUDE_PLUGIN_ROOT}/hooks/session-start-recap.sh" } ] }
]
```

The hook only points at `/catchup`, which is the real recovery. `/catchup` reads git first (git is ground truth), then the spec, and reconciles the two. If the spec says a task is undone but the code already has it, it trusts the code and flags the drift. It does not remember where things were left, it reconstructs it from git and the file, every time.

---

## 7. How each step is detected

Step detection is `grep` on the `## Workflow` block. There is no state machine underneath. The same block is read three different ways, and the step commands read their own line a fourth way:

| Reader | What it greps | What it produces |
| --- | --- | --- |
| Statusline | `^- \[[ x~-]\] <step>$` | color + icon per step |
| SessionStart hook | `^- \[~\] ` , else `^- \[ \] ` | the one live step |
| `implement` sub-progress | `^- \[x\] Task` over `^- \[[ x]\] Task` | the "2/3" counter |
| Each step command | its own line | reads it, marks `[~]`, then `[x]` |

The important part is that detection lives inside the readers, not inside the hooks. A command greps the block whether or not any hook is installed. Remove the hooks and the workflow still runs, you only lose the auto-recap and the colored pipeline. That is why the core ports cleanly to a tool that has no hooks at all.

---

## 8. The hooks in detail

There are exactly two hooks. Both are optional conveniences, and both are declared in the plugin's `hooks/hooks.json`. This is the one part of the workflow that is specific to Claude Code's hook contract, so it is the first thing an adapter looks at.

The contract, in general: the tool runs your script at a defined moment, hands it a JSON payload on stdin, and reads what the script prints on stdout to inject back into the agent's context. A hook can also block a tool call, though neither of these two does.

```
   tool ──JSON on stdin──▶ hook script ──stdout──▶ injected into the agent's context
                                │
                                └─ a hook may also BLOCK the call (neither of these does)
```

The two hooks side by side:

| | Hook 1: session recap | Hook 2: pre-write verify |
| --- | --- | --- |
| Wired as | `SessionStart` | `PreToolUse` |
| Matcher | `startup\|clear\|compact\|resume` | `Write\|Edit` |
| Script | `session-start-recap.sh` (bash) | `pre-write-verify.js` (node) |
| Input (stdin) | JSON, discarded | JSON, reads `file_path` |
| Output | plain text → context | `hookSpecificOutput.additionalContext` |
| Fires | every session boot | before a write to a source file |
| Blocks? | never | never |
| Purpose | orient a fresh session | nudge: verify the convention first |

Hook 2 nudges the agent to confirm the codebase convention before writing to a source file. It decides what counts as a source file with a regex, and this is the line an adapter has to repoint:

```js
const normalized = filePath.replace(/\\/g, '/')
const isSrcSource = /\/src\/.*\.(ts|tsx|js|jsx)$/.test(normalized)   // src/**/*.{ts,tsx,js,jsx}
if (!isSrcSource) process.exit(0)
```

That pattern matches a JavaScript or TypeScript frontend tree. A backend repo in another language has to change the path (`/src/`) and the extensions, or the hook silently never fires.

---

## 9. The statusline

Wired by `/config` into the repo's `.claude/settings.local.json` as `"statusLine"` (a plugin cannot set that field itself, so `/config` copies the script to `~/.claude/` and points the setting at it), it reads the same `## Workflow` block on every draw and prints the colored pipeline. It is pure presentation: it reads state, it never writes it.

```
spec ✓  →  implement ◉ 2/3  →  pr ◌  →  review ◌  →  wrap ◌
```

| Mark | Renders as |
| --- | --- |
| `[x]` | green `✓` |
| `[~]` | yellow `◉` (#fcba03) |
| `[ ]` | gray `◌` |
| `[-]` | dim `»` |

Nothing depends on it. If a shell cannot run it, the tool's native statusline does the same job, given the same instructions.

---

## 10. Commands are prompts, subagents are workers

Commands (`.claude/commands/*.md`) are markdown, not scripts. Each is a small frontmatter plus numbered steps written in plain language, and the agent reads the file and follows the steps.

```yaml
---
description: ...
argument-hint: <TICKET-KEY>
allowed-tools:
  - Read
  - Edit
  - Bash(git diff:*)
  - mcp__atlassian__getJiraIssue
---
```

The `allowed-tools` line is a gate: a command can only use the tools it declares. If a command is supposed to run tests but its `allowed-tools` does not list the test command, it silently skips the tests and reports success. This is the most dangerous thing to get wrong when adapting, and section 13 flags it.

Subagents (`.claude/agents/*.md`) are read-only workers a command calls on its own, through the Task tool. Each runs in a clean context with one job, and returns findings without deciding anything. The human still holds every gate.

| Subagent | Job | Called by |
| --- | --- | --- |
| `code-explorer` | find the relevant files | `/ticket` |
| `spec-reviewer` | red-team the draft spec | `/ticket` |
| `diff-reviewer` | red-team the diff | `/implement` |
| `done-checker` | scan for loose ends | `/wrap` |
| `qa-suggester` | write the Gherkin | `/qa-scenarios` |

---

## 11. The permissions model

`settings.json` carries an allow and deny list. The syntax is Claude Code specific, but the intent is universal and worth copying however a tool allows: the human owns every write to the shared world.

| List | Contains | Effect |
| --- | --- | --- |
| `deny` | `git commit`, `git push`, `gh pr create/merge/review`, `gh issue comment` | the agent never writes to the shared world |
| `allow` | tests, type-check, format, `git diff`, `gh pr view` | run without a prompt each time |

`settings.local.json` is a personal override of `settings.json`, and it is git-excluded, so each dev can widen or narrow their own permissions without touching the team's.

---

## 12. The file system: shipped, committed, and personal

Three kinds of thing, in three different homes. The machinery ships in the plugin; the product context and the specs live in the code repo; your own files stay on your machine.

```
the plugin     →  commands/  agents/  hooks/  statusline.sh  settings.json  docs/
the code repo  →  specs/            (ephemeral, freezes at merge)
                  domains/          (committed, the team's contract)
                  team-conventions/ (committed)
your machine   →  my-config.md  settings.local.json  future-tickets.md
```

| Path | Home | Lifecycle |
| --- | --- | --- |
| `commands/` `agents/` `hooks/` `statusline.sh` `settings.json` | plugin | the machinery, updated with `/plugin update` |
| `specs/<KEY>.md` | code repo | one per ticket, frozen at merge, travels in the PR |
| `domains/<product>/<domain>.md` | code repo | the product's behavior, outlives every ticket, the team's contract |
| `team-conventions/<team>.md` | code repo | how a team works, committed |
| `settings.local.json` | your machine | your permissions and plugin enablement, git-excluded |
| `my-config.md` | your machine | your team and chat language, git-excluded |
| `future-tickets.md` | your machine | your parking list, git-excluded |
| `specs/<KEY>/` | code repo (local) | a spike's draft deliverable, never committed |

The one distinction an adapter must preserve is `specs/` versus `domains/`. A spec is ephemeral: it describes one ticket and stops mattering once merged. A domain is permanent: it describes how the product behaves, and the next person to touch that code inherits it. Lose that split and the domains turn into throwaway notes, which is the whole value gone.

---

## 13. What is portable, and what is Claude Code specific

The useful line for adapting is not "frontend versus backend". It is the tool-agnostic core versus the Claude Code plumbing. Any agentic tool (Claude Code, Codex, Copilot) can run the left column, because it is just files and grep. The right column is Claude Code's specific machinery, and if a tool has no equivalent you lose only the convenience, not the workflow.

| Tool-agnostic core (this is "the workflow") | Claude Code plumbing (extension point) |
| --- | --- |
| State lives in the spec file | The `hooks/hooks.json` declaration + the 2 scripts |
| `## Workflow` block = the state | `statusLine` + `statusline.sh` |
| branch = ticket key = filename | `permissions.allow` / `deny` |
| Commands are markdown prompts | `allowed-tools` frontmatter |
| Agent = runtime, `grep` = state reader | |
| `specs/` (ephemeral) vs `domains/` (living) | |

When the same plugin is pointed at a new repo, a handful of FE-specific strings have to be repointed, or a command misbehaves quietly. Grep for each and replace every hit:

| # | Repoint | Where | If you skip it |
| --- | --- | --- | --- |
| 1 | test-one-file command | `implement.md`, `review-comments.md` (body **and** `allowed-tools`), `settings.json` allow | tests silently skipped, reports green |
| 2 | pre-push gate commands | `implement.md` | push fails after the workflow said "clean" |
| 3 | `permissions.allow` list | `settings.json` | a prompt on every command |
| 4 | section name `FE Tasks` | `ticket.md` `implement.md` `wrap.md` `draft-ticket.md` `done-checker.md` | `/wrap` audits a section that does not exist |
| 5 | Figma design step | `ticket.md` | a leftover step nobody uses |
| 6 | feature-toggle skill wiring | `ticket.md` `implement.md` `qa-scenarios.md` | a command invokes a skill that is not there |
| 7 | `pre-write-verify.js` regex | `hooks/pre-write-verify.js` | the hook never fires |

These are the FE-specific strings baked into the plugin today. Adapting them to a non-FE repo (so the same plugin can serve a backend) is the multi-repo refactor: future work, and this section is the map of what would have to change.

---

## The whole loop, in one picture

```
   human ──runs──▶ command ──greps──▶ ## Workflow block ──tells──▶ where it is
                      │                                              │
                      └──────────── does work, flips its checkbox ◀──┘

   hooks + statusline = convenience on top of files and grep
```

The workflow is a spec file per ticket whose `## Workflow` block holds the state as checkboxes, a set of markdown command files the agent follows one per step, and two small hooks that orient a fresh session and nudge before writes. The branch name, the ticket key, and the spec filename are the same string, and that is what ties git to the workflow. Nothing runs on its own: a human runs a command, the command greps the block to know where it is, does its work, and flips its own checkbox. Everything else, the hooks, the statusline, the permissions, is convenience on top of files and grep.
