# Workflow manual: SDD for Jira tickets

The full onboarding. Read this once to understand what the workflow is, how it works, and how to make it yours. For a quick reminder during day-to-day work, use the cheatsheet (`workflow-guide.md`, or run `/guide`).

## What it is

A spec-driven, human-in-the-loop workflow for resolving Jira tickets with Claude Code. One command per step of the flow, and the dev controls every gate. It is not "the AI codes on its own". First you agree on WHAT to do (the spec), then you execute, and you decide at each step.

## Why it exists (the objective)

- **Less re-work:** the spec is the contract. Nothing gets coded without agreement first.
- **Less bouncing:** it validates against the ticket's acceptance criteria before closing.
- **No lost context:** the state lives in files, not in the chat, so a ticket can span days and many chats without losing anything.
- **It teaches:** it explains so the dev understands and learns, without getting dense.
- **Generic and configurable:** the same core serves any dev on any team. Each one sets their own team and language.

## What to expect, and what not

- **It will not invent the spec.** The real context lives in the refinements and in the dev's head, not in the ticket. The workflow reads the ticket, builds the template with whatever little can be extracted, and asks you to fill each section. You own the context.
- **It will not touch git.** Hard rule: it never commits, never pushes, never appears as co-author, never creates a PR, never replies to a review comment. You drive git and GitHub. **It publishes exactly two things**, both to the people outside the workflow who need them: the **contract note** to BE, and the **QA scenarios** to QA. Claude Code prompts you before every Jira write.
- **It will stop at every gate.** It does not chain steps by force. You run the command you want, when you want.

## The flow at a glance

You (step 0): create the branch, named like the ticket key (`GT-XXXX` for Genetics, `TOM-XXXX` for Omega, ...).

Then one command per step:

```
  /config  (once, your team and language)
     │
     ▼
  /ticket  ─►  /implement  ─►  /pr  ─►  /review-comments  ─►  /wrap
   spec        code           PR       PR comments            close
```

## The complete interaction, step by step

- **`/setup`** (once per repo, by one person, and never again): the only command that is about the repo and not about a ticket. It writes the `## This repo` table in `workflow-config.md`, the values that change from one repo to the next: how you run one test file, what the pre-push hook checks, what the acceptance-criteria section is called, whether tickets carry a design mockup. And it replaces whatever the workflow carried from the repo it came from, **in the commands' `allowed-tools` too, not only in their text**. A command can only use a tool its `allowed-tools` declares, so a stale test command there means the tests are silently skipped and the command reports success. **You never run this in a repo that already has the workflow.**
- **`/config`** (first run, re-runnable): asks your team (from `teams.md`) and your chat language, writes `my-config.md`. This is what lets the workflow resolve your Jira prefix and module. `/ticket` triggers it automatically the first time if `my-config.md` is missing.

  `/setup` is the repo's, `/config` is yours. One person runs `/setup`, every dev runs `/config`.

- **`/private` and `/share`** (the two sides of one decision, reversible): is the workflow yours alone, or the team's?

  **`/private`** adds the workflow's files to `.git/info/exclude`, git's per-repo ignore list. That file **lives outside the working tree and never travels**, so nobody else's clone is affected and it shows up in no PR. Nothing is deleted, the workflow keeps working, git just stops looking. Use it when you are trying it out and the team is not. **The cost: your specs and your domains do not travel either, so the rules you write go back to being your notes instead of the team's contract.**

  **`/share`** takes it out of the exclude, checks that nothing personal is about to travel (`my-config.md`, `settings.local.json`, `future-tickets.md`), and hands you the `git add` and `git commit`. **It never runs git.**

  **`/private` is the one you can undo in silence. Once you push, `/share` is not reversible without a commit that everybody sees.** When in doubt, start private.

  **One rule explains both:** `.git/info/exclude` only hides what git is **not already tracking**. If the workflow is already committed, `/private` cannot hide it, and it tells you so instead of pretending.
- **`/ticket <KEY>`:** checks you are on the ticket branch, fetches the Jira ticket, reads its type. Gathers all inputs (attachments, linked work items, Confluence pages, Figma mockup). Builds the spec section by section with you, pre-filling what it can and leaving marked gaps for the rest. Shows the Technical Plan (the strategy, a diagram of what changes, and the bullets) + Tasks and **writes the spec to disk only once you approve**. Then explains, as a tutor, what it understood and how it would solve it. Asks whether to implement now or later.
- **`/implement`:** reads the spec and the Task checklist, runs the tasks one by one marking `[x]` as it goes, runs tests, explains.
- **`/pr`:** builds the PR description (translated to English). You apply it.
- **`/review-comments`:** takes your branch's PR, evaluates the comments from teammates and review bots, and applies the ones that make sense.
- **`/wrap`:** verifies completeness (pending tasks, TODOs, scope, and the ticket's acceptance criteria), consolidates the product rules into the ticket's `domains/`, and writes the summary at the top of the spec.
- **`/status`:** shows which step you are on, plus the PR state.
- **`/catchup`:** recovers the full state of the branch (git status, diff, log, and the spec) and reconciles it against the code before you continue. Useful after a resume or a compaction. Read-only, it never changes files.
- **`/future-ticket <what you found>`:** parks an out-of-scope finding (tech debt, improvement, bug) in `future-tickets.md`. Fills the row for you, and offers to leave a `TODO` in the code. `/implement` and `/wrap` call it on their own when something needs parking, so you rarely type it: use it when you trip over something and want it out of your head now.
- **`/draft-ticket FT-X`:** drafts the Jira (title + description, in English) for an item parked in `future-tickets.md`. Reads your team's conventions first. It drafts in the chat and hands you the text, you create the ticket in Jira and paste it. No file anywhere.

## The subagents

The commands you type run in one thread, with you at every gate. Some jobs are heavy, autonomous, and better done by someone who has not been in the conversation. Those go to a **subagent**: a separate, read-only worker with a clean context and a single job. It never edits, never decides for you, and hands back grounded findings. The command that called it shows you the findings, and you keep the gate.

They live in `agents/`. The commands call them automatically, you never invoke them by hand. If one is unavailable, the command runs the same pass inline.

| Subagent | Called from | What it does |
| --- | --- | --- |
| `code-explorer` | `/ticket`, step 6 | Explores the ticket's area of the codebase and returns the relevant files and the real conventions, to pre-fill Related Files |
| `spec-reviewer` | `/ticket`, step 8 | Red-teams the spec draft **before you approve it and before any code exists**: unstated assumptions, missing edge cases, contradictions against the ticket's domain rules, false claims about the code, bad strategy, coverage gaps |
| `diff-reviewer` | `/implement`, step 5, and `/review-comments`, step 5 | Red-teams the diff: invented requirements, scope creep, test theater, hidden behavior changes. In `/review-comments` it also asks whether each comment was really resolved or just papered over |
| `done-checker` | `/wrap`, step 2 | Scans the touched files for TODOs, unchecked tasks, scope gaps and open Pending, and checks them against the acceptance criteria |
| `qa-suggester` | `/pr` step 4, `/review-comments` step 6, and `/qa-scenarios` | Writes the QA scenarios for the FE changes of this ticket, in Gherkin, one stable ID per scenario. It is the only subagent that reads Jira and Confluence on its own |

Two of them are hostile on purpose, at the moments where a mistake is cheapest and most expensive: `spec-reviewer` attacks the plan when fixing it costs minutes, `diff-reviewer` attacks the code before it reaches a teammate.

**If you edit a subagent, restart Claude Code.** The definitions in `agents/` are read when the session starts. Change one mid-session and the subagent keeps running the old version, silently: same old tools, same old instructions, no warning. Verified on 2026-07-10. Ask a subagent to quote its own instructions back if you ever need to check which version it is running.

**Permissions are the opposite: they reload on the spot.** Edit `permissions` in `settings.json` and the next tool call already sees the change, no restart. Three things follow, all verified on 2026-07-10.

- **A subagent does get MCP tools**, as long as you list them in its `tools:` frontmatter. `qa-suggester` reads the Jira and the Confluence itself.
- **`permissions.deny` does not block a call, it hides the tool.** The agent never learns the tool exists, so it cannot tell you it was blocked. It just works around the gap and returns something that looks fine. If a tool you expect is missing, read the `deny` block before you blame the MCP server, the OAuth scope, or your admin.
- **A deny in `settings.json` stands on its own.** You do not need to repeat it in `settings.local.json`.

## What the agent may write

**Three states, not two.** Knowing which one a tool is in explains every "it does not work" you will ever hit here.

| State | What happens |
| --- | --- |
| In `deny` | The tool does not exist for the agent. It never learns it was there, so it cannot tell you it was blocked |
| In neither list | The tool works, and Claude Code asks you before each call |
| In `allow` | The tool works and never asks |

### Inside the repo: it writes, you review

`settings.json` sets `defaultMode: acceptEdits`, so the agent edits files without stopping to ask. **Git is the net.** `git commit` and `git push` are denied, so nothing leaves your working tree without you. Read the diff, like any other change.

### Outside the repo: it asks, every time

These tools work, and **none of them sit in `allow`, so Claude Code asks you before each call**:

| Tool | Used by | Careful |
| --- | --- | --- |
| `addCommentToJiraIssue` | `/pr`, `/review-comments` and `/qa-scenarios`, to deliver the QA scenarios to QA | Posts under your account. **Pass `commentId` to edit the same comment.** Without it you create a second one |
| `createJiraIssue`, `editJiraIssue` | `/draft-ticket` | `editJiraIssue` replaces the description |
| `transitionJiraIssue` | No command. **The workflow never moves a ticket's status**, you do | |
| `createConfluencePage` | A spike's deliverable | Additive, it destroys nothing |
| `updateConfluencePage` | The shared Future tickets page | **Replaces the whole body.** Read the page first, always |
| `createIssueLink`, `addTeamworkGraphContext` | Linking tickets you forgot to link | |

Still denied: `git commit`, `git push`, `gh pr create`, `gh pr merge`, `gh pr review`, `gh issue comment`, the Jira worklog, and the three Compass tools.

**When the permission prompt appears, answer "yes", not "yes, and do not ask again".** The second one writes the tool into `allow`, and from then on the agent posts without asking. That is the only gate that actually holds.

**One rule sits above all of them: the spec is the contract, and only you change it.** `/review-comments` is the only step where input comes from outside (teammates, review bots). A comment that contradicts the spec or a domain rule is never applied on its own, no matter who wrote it, and a ` ```suggestion ` block from a bot gets the same scrutiny as any other comment. The collision is shown to you, and you decide.

## The boundary: what comes in, what goes out

The workflow has three roles around it: **FE, BE and QA.**

This is a boundary, not a permission list. **Nobody outside touches this repo.** What crosses the line is an artifact, never a file.

```
        comes in                                    goes out
   ┌──────────────────┐                      ┌──────────────────────┐
BE │ the API, however │──►    FE dev     ────┤ the contract note    │──► BE
   │ they built it    │    (the workflow)    │ (what FE assumes,    │    at /ticket
   └──────────────────┘                      │  for BE to correct)  │
                                             │                      │
                                             │ the QA scenarios     │──► QA
                                             │ (Gherkin, one ID     │    at /pr
                                             │  per scenario)       │
                                             └──────────────────────┘
```

| Role | What it gives you | What you leave it |
| --- | --- | --- |
| **BE** | The API. Sometimes decided before you start, sometimes after, sometimes never written down | The `## Contract` note: what FE is about to build against, posted on the Jira for BE to correct |
| **QA** | The bugs it finds on the feature environment, which land back in the Jira | The `## QA scenarios` section: what to test, in Gherkin, readable without opening the code |

**Neither artifact waits for the other side.** The note goes out whether BE picked up its ticket first or not, because it is emitted at **your** moment of decision, which is the moment you are about to be wrong.

**Why the boundary matters.** `domains/` belongs to the dev. The spec belongs to the dev. If a rule can only reach the workflow through a person outside it, the workflow has to hand that person an artifact they can read on their own, not a markdown file written for an agent.

The contract note and the QA scenarios are the only two artifacts in this whole system that someone outside the workflow can read alone. That is on purpose. **Both are answerable with a keyboard and nothing else**, and neither requires the other side to adopt anything.

## Who is in charge of each step

Three levels. They say who decides, not who types.

| Level | What it means |
| --- | --- |
| **Dev only** | The agent does not act. It waits for you, or it hands the job back to you |
| **Dev in the loop** | The agent acts, and stops. You approve before it moves on. A blocking gate |
| **Agent alone** | The agent acts and keeps going. You see the result afterwards |

### `/ticket`

| Step | Level |
| --- | --- |
| 0. First-run config: your team, your chat language | Dev in the loop |
| 1-2. Resolve the key, check the branch | Agent alone. It stops if the branch does not match |
| 3. Fetch the ticket, confirm the issue type | Dev in the loop. **It never guesses the type** |
| 4. Inputs gate: attachments, Confluence, Figma | Dev in the loop |
| 5. Resolve the domains, then the freshness check | Dev in the loop. **Blocking.** A stale domain stops the command |
| 6. Explore the codebase | Dev in the loop. You opt in |
| 7. The spec draft, section by section | **Dev only.** The agent pre-fills what it can and leaves marked gaps. **The context is yours, it does not invent it** |
| 8. Technical Plan + Tasks + the `spec-reviewer` pass | Dev in the loop. **The approval gate. Nothing reaches disk without it** |
| 9-10. Write the spec, explain it back | Agent alone |
| 11. Hand off to `/implement` | **Dev only.** You type the command. Saying "yes, implement" in the chat does not move the step |

### `/implement`

| Step | Level |
| --- | --- |
| 1-3. Branch, spec, task checklist | Agent alone |
| 4. What a spike delivers: a document, a POC, or both | Dev in the loop. **It never assumes** |
| 5. Write the code, following the convention gate | **Agent alone** |
| 6. Self-review, the `diff-reviewer` pass, tests, pre-push checks | **Agent alone** |
| 7. Park tech debt | Dev only. On request |
| 8. Note the domain rules and team conventions it found | **Agent alone** |
| 9. Pending check | Dev in the loop |

### `/pr`

| Step | Level |
| --- | --- |
| PR existence gate | **Dev only.** You create the PR. This command never creates one |
| 1-2. Build the description, adjust the tone | Agent alone |
| 3. Write the description into the PR | **Agent alone, and it is the only unprompted outward write in the workflow.** Authorized on purpose: you already created the PR |
| 4. Write the QA scenarios into the spec, the PR description and the Jira | Agent alone, and **the Jira comment prompts you** before it posts |

### `/review-comments`

| Step | Level |
| --- | --- |
| 1-3. Resolve the PR, check its state, fetch the comments | Agent alone. It asks before continuing on a draft PR |
| 4. Explain every comment **before touching a file** | Dev in the loop |
| 4b. A comment that contradicts the spec or a domain rule | **Dev only.** The collision is shown to you. It is a change to the contract, and the contract is yours |
| 5. Apply the fixes, run the tests, `diff-reviewer` | Agent alone |
| 5b. Reply to a comment | **Dev only.** The agent drafts the text. It never posts |
| 6. Refresh the QA scenarios, if it touched code | Agent alone. **It rewrites the same Jira comment**, it never adds a second one |
| 7. Summary | Agent alone |

### `/qa-scenarios`

| Step | Level |
| --- | --- |
| 1-5. Generate, clean, check, write into the spec | Agent alone |
| 6. Rewrite the QA scenarios block in the PR description | Agent alone. It reads the live body first, so it never wipes your edits |
| 7. Create or update the Jira comment | Agent alone, **and the permission prompt asks you every time** |

### `/wrap`

| Step | Level |
| --- | --- |
| 1-2. Branch, and the `done-checker` convergence scan | Agent alone |
| 3. The freshness check on the shared files | Dev in the loop. **Blocking.** You update the branch |
| 3a-b. Write the domain rules and the team conventions | Agent alone. It shows you each decision first, and writes |
| 4. The summary at the top of the spec | Agent alone |
| 5. Audit the QA scenarios | Agent alone. **It never writes them.** If any of the three copies is missing, the ticket does not close |
| 6. Recall the parked findings | Dev in the loop |
| 7. Close the step, and name the files you have to commit | Agent alone. **It never runs git** |

### What the table shows

Writing it down is the point. Four places where the agent runs alone, ranked by what a mistake costs:

1. **`/wrap` step 3a writes into `domains/`, and only shows you the decision.** Those files are shared, permanent, and read by `spec-reviewer` on every future ticket. A wrong rule there quietly blocks a good spec months from now. **This is the weakest gate in the workflow**, and the one worth tightening first.
2. **`/implement` step 5 is the longest stretch of autonomous work.** The gates sit around it, not inside it: an approved plan before, a hostile review and the tests after. That is the design, but it is worth knowing that nothing interrupts the middle.
3. **`/pr` step 3 is the only place the agent writes something the team sees.** It is deliberate and narrow, and you created the PR first.
4. **`/wrap` step 7 lets the agent mark its own homework done.** Cheap to get wrong, cheap to fix.

Everything that touches a person outside this repo stays Dev only: the agent drafts, you send.

## Step tracking

The spec carries a `## Workflow` block with the 5 steps (spec, implement, pr, review, wrap). Each command marks only its own step, in progress when it starts and done when it finishes. A step can also be skipped, for example `review` when there are no PR comments, which shows apart from done and pending. Going back does not erase steps already done. Two optional passive surfaces read this block: the status line (shows the pipeline always) and the SessionStart hook (a recap when you resume a chat, which points to `/catchup` to recover the full state). `/status` shows the same on demand.

## The spec system

Two artifacts. One stops, one keeps growing.

```
specs/GT-3002.md                the ticket's contract
                                plan, tasks, step state
                                stops changing at merge

domains/genetics/presets.md     the product's behavior
                                written by many tickets, over years
                                never stops
```

The spec is not deleted at merge, it goes into the ticket's own PR and stays. What ends is its life as a contract: nothing reads it or writes to it again.

### What a domain is

A domain is a piece of product behavior, **named after what it does**.

- Not after the epic. `UDSP-839` ends, releases, and almost never comes back. A file named after it gets written once and never reopened.
- Not after the screen. A screen shows several domains, and a domain shows up on several screens. The rule "all three preset dropdowns read from `getPresetOptions`" belongs to `presets`, not to any of the three pages.

**How to tell them apart:** the epic has an end date. The domain does not.

One feature touches several domains. The feature itself lives in Jira, which already owns it. Here it survives only as the ticket tag on each rule, so `grep UDSP-839 domains/` gives you its whole footprint.

### The flow

```
/ticket
  ├─ you confirm which domains the ticket touches
  ├─ only those files get loaded
  ├─ the spec draft is built with you, in the chat
  ├─ spec-reviewer attacks the draft against those domains
  │    a draft that contradicts a rule is a blocking issue, and you decide
  └─ you approve  ─►  specs/GT-3002.md is written, with its ## Domains block

/implement          runs the tasks from the spec

/pr                 builds the PR description

/review-comments    a comment that contradicts the spec or a domain
                    is never applied on its own, not even a bot's suggestion

/wrap
  ├─ every product rule the ticket surfaced goes into its domain
  │    new rule, or it REPLACES an existing one. Never both side by side
  ├─ anything the code tells you in 30 seconds does not go in
  └─ the spec closes. The domains keep going
```

### Why it holds together

The domains a ticket declares are the contract it inherits. Changing one of those rules is allowed, but never in silence: `spec-reviewer` stops the draft, `/review-comments` stops the comment, and you decide.

Without that check, `domains/` would be a pile of notes nobody enforces.

### Two devs, same initiative

```
dev A          specs/GT-3002.md  ─┐
dev B          specs/GT-3003.md  ─┤    two files, no collision
                                  │
                                  └─►  domains/genetics/presets.md
                                       both append, tagged with their ticket
```

The rules for writing a domain file are in `domains/README.md`.

## The file system: what lives where

| File | What it holds |
| --- | --- |
| `specs/<KEY>.md` | The full ticket spec (sections + Domains + Technical Plan + Tasks + Pending + `/wrap` summary on top). One per ticket. It ships in the ticket's PR and stops changing at merge |
| `specs/<KEY>/` | Working drafts for a spike's document (`confluence-EN.md`). **Never committed.** The document lives in Confluence, the spec keeps the link |
| `domains/<product>/<domain>.md` | The product's behavior, one file per domain. It outlives every ticket. See `domains/README.md` |
| `team-conventions/<team>.md` | The team's process conventions (bugs, releases, TODOs), shared across its tickets |
| `future-tickets.md` | **Yours.** Parking for out-of-scope findings, written by `/future-ticket` |
| `teams.md` | The teams registry (team, Jira prefix, module) |
| `workflow-config.md` | Org constants (cloudId, Jira URL) + the repo's constants, written by `/setup` |
| `my-config.md` | **Yours.** Your personal config (team and chat language) |
| `settings.json` | The team's permissions, hooks, and status line |
| `settings.local.json` | **Yours.** Your own permissions, they override `settings.json` |
| `.gitignore` | The line between the two: everything listed there is yours |
| `workflow-style.md` | The communication style |
| `workflow-guide.md` | The quick cheatsheet (open with `/guide`) |
| `workflow-manual.md` | This manual |
| `commands/*.md` | One file per command, plain Markdown you can read and tune |
| `install/` | The kit for handing the workflow to another repo. See below. Nobody touches it during a ticket |
| `CLAUDE.md` | The project's permanent technical conventions |

## Team vs personal

Everything in `.claude/` is the team's and gets committed, **except what `.claude/.gitignore` lists**. That is the whole rule. Open the file, it is five lines.

| Yours, never committed | Why |
| --- | --- |
| `settings.local.json` | Your permissions |
| `my-config.md` | Your team and your chat language |
| `future-tickets.md` | Your parking list. A buffer of days, not the team's backlog |
| `specs/<KEY>/` | Half-written spike documents. The published page lives in Confluence |

**Everything else is the team's**, including `specs/<KEY>.md`, `domains/` and `team-conventions/`. Your spec is the ticket's contract, and it belongs in the PR that resolves the ticket.

**The `.gitignore` lives inside `.claude/` on purpose.** A rule in your machine's global gitignore does not travel with the repo: on another dev's laptop your private files would show up as new and ride into a commit.

**About `settings.json`.** It carries the team's defaults, including a `deny` on `git commit` and `git push`, so Claude never writes to git on your behalf. You can override any of it in your own `settings.local.json`, which git never sees.

**Careful with `settings.local.json`.** Every time you answer a permission prompt with "yes, and do not ask again", the tool lands in its `allow` list, forever. After a few months that file is not a decision, it is a pile of yeses. Read it now and then, and delete what you did not mean to grant.

## Onboarding: your first ticket

You do not install anything. You pull the repo and `.claude/` is already there.

**Before your first ticket, twenty minutes:**

1. Run **`/config`**. It asks your team and your chat language, and writes `my-config.md`. That is what resolves your Jira prefix and your product's `domains/`.
2. Read this manual once, top to bottom. Nothing else.
3. Skim `domains/<your product>/` and `team-conventions/<your team>.md`. That is your team's accumulated context. Do not memorize it, just know it exists and that the workflow loads it for you.

**Your first ticket, in order:**

```
create the branch, named after the ticket      you
/ticket GT-XXXX                                builds the spec with you, you approve it
/implement                                     writes the code
create the PR in GitHub                        you
/pr                                            writes the PR description, and delivers the QA scenarios
/review-comments                               handles the review comments, updates the scenarios
/qa-scenarios                                  rewrites the scenarios, whenever you want
/wrap                                          closes it, and checks the scenarios are in both places
```

**The QA scenarios reach QA at the PR, not at the end.** `/pr` writes them into the spec and into a comment on the Jira ticket. They do not go in the PR description: QA does not read PRs, and it only cluttered the PR. `/review-comments` rewrites both when a review changes the code. **The Jira comment is edited in place**, so QA always reads one comment and it is always the current one. `/qa-scenarios` does the same thing on demand. `/wrap` will not close a ticket that is missing either.

**That same Jira comment carries a second block: `## FE Verification`.** It is what FE actually verified about its own change (a per-scenario coverage table mapping each QA scenario to a new test, a pre-existing test, or manual QA, plus the changed-files footprint and the gaps), in neutral text QA consumes with any tool. `/implement` produces it (it is the one that runs the tools), `/qa-scenarios` owns its format, `/pr` publishes it, `/review-comments` regenerates it when code changes, `/wrap` audits it for honesty. It is not QA sign-off and never reads as one: FE gives better inputs, QA keeps strategy, exploration and the final quality call. The base checks (Vitest, type-check, fmt) run on every ticket, and heavier tools are proposed only when the change carries a risk the base does not exercise, with the dev approving each.

**Four things that trip everyone up on the first ticket:**

- **The commands are not chained.** Nothing runs on its own. `/ticket` finishing does not start `/implement`. You type each one, today or in a new session next week.
- **Answering "yes, let's implement" in the chat does nothing.** Only running `/implement` loads its rules: the convention gate, the self-review, the pre-push checks.
- **The agent never creates the PR, and never replies to a review comment.** You do. It drafts the text. It posts outward exactly two things, the contract note and the QA scenarios, and the permission prompt still asks you before every Jira write.
- **The spec is the contract, and only you change it.** A review comment that contradicts it gets shown to you, never applied on its own.

**If you get lost:** `/status` says where you are. `/catchup` rebuilds the whole picture of a branch after a break. `/guide` is the cheatsheet.

**If you feel like you are typing more than you save**, that is the first ticket. The workflow pays back when the spec you wrote three weeks ago is still true, when the domain rule stops a wrong plan before you write code, and when QA does not call you.

## How to customize

It is not a black box. Everything is plain Markdown you can read and edit:

- **Change your team or language:** run `/config`, or edit `my-config.md`.
- **Add or adjust a team:** edit `teams.md`.
- **Change the tone:** edit `workflow-style.md`.
- **Add a product rule:** edit the right `domains/<product>/<domain>.md`, or let `/wrap` consolidate it for you. A rule that changes gets **replaced**, never appended next to the old one.
- **Add team conventions:** edit `team-conventions/<team>.md` (how the team does bugs, releases, TODOs), or let `/ticket` and `/wrap` capture them.
- **Org constants (cloudId, Jira URL):** `workflow-config.md`.
- **The commands themselves:** each one is a file in `commands/`. Read it, tweak the steps, add a gate. That is the point: anyone can iterate it.

## Handing the workflow to another repo

Everything this takes lives in `.claude/install/`.

| File | What it does |
| --- | --- |
| `make-kit.sh` | **You run this**, in this repo. It builds the zip you send |
| `manifest.txt` | The list of what the workflow **is**. `make-kit.sh` obeys it |
| `install.sh` | **They run this**, in their repo. It copies the files in |
| `INSTALL.md` | Their instructions. It goes inside the zip |

```
bash .claude/install/make-kit.sh
```

Out comes `workflow-para-BE.zip`. **That is the only thing you send.** They unzip it, run `install.sh` against their repo, open Claude Code, and run `/setup`, which adapts everything this repo's workflow carried from being a frontend repo: the test command, the pre-push checks, the name of the acceptance-criteria section, the design step. That is the whole handoff.

### Why the manifest exists

**`.claude/` is not just the workflow.** In this repo, three different things share the folder:

| | What it is | Does it travel |
| --- | --- | --- |
| the workflow | the commands, the subagents, the manual, the spec system | yes |
| the repo's adapter | `rules/`, `skills/`, the migration subagents. React, TanStack, moment | **no** |
| your files | `my-config.md`, `settings.local.json`, `future-tickets.md` | **no** |

They are indistinguishable by name. `agents/diff-reviewer.md` is the workflow and `agents/react-query-migration.md` is this repo, and they sit next to each other. Without the manifest, a backend team gets React coding rules delivered as if they were true, which is worse than getting nothing.

**The manifest lists what goes, not what stays.** That is on purpose, and it is the whole safety property. Add a command and forget to list it: the other team is missing a command, they notice, they tell you. List what stays instead, add a React skill and forget it: it ships to backend and nobody finds out. The first mistake announces itself. The second does not.

**`specs/`, `domains/` and `team-conventions/` travel empty.** The folder and its README, never the contents. Somebody else's tickets and another product's business rules are not context, they are lies planted in their repo.

### Sending them a newer version

```
bash .claude/install/make-kit.sh          you, here: build the fresh zip
bash install.sh /their/repo --update      them, from the unzipped kit: stages it, touches nothing
/update                                   them, inside Claude Code: merges it
```

**An update is a merge, not a copy**, and that is not a limitation, it is the point. Once `/setup` has run, their files are not yours any more: `/setup` adapted some things, and **they may have customised others**. A dev who adds their own step to `/implement` is this workflow working as designed. The first improvement it ever got from outside a single head arrived exactly that way. `install.sh` overwrites nothing, ever.

**What makes the merge reliable is the baseline.** On install, `install.sh` stashes a pristine copy of what it put there, in `.claude/.baseline/` (gitignored). With it, `/update` has three versions of every file, the same as git: what shipped, what they have, what is new. So it resolves the easy cases on its own and only asks about real conflicts. Without it, it has to ask about every difference, because it cannot tell their edit from an old version's.

**`/update` then re-adapts what arrived**, reading their `## This repo` table in `workflow-config.md`. Otherwise a fresh `/implement` lands in a backend repo declaring `npm run test:codex` in its `allowed-tools`, and skips the tests in silence.

## First run: the initial config in detail

The first time you use the workflow, run `/config` (or just run `/ticket`, which triggers the setup if `my-config.md` is missing). It asks two things and writes `my-config.md`:

1. **Your team** (picked from `teams.md`): this sets your Jira ticket prefix and your module. For example, Genetics maps to the `GT-` prefix and the Genetics module.
2. **Your chat language:** the language the workflow talks to you in. Your personal work and the conversation are in your language. Anything pushed or shared is in English.

You can re-run `/config` anytime to change either one.

## FAQs

- **Do I lose my work on a `git pull`?** No. What is yours is listed in `.claude/.gitignore` and git never sees it. The rest is the team's, and a pull updates it like any other file.
- **Can a ticket span several days?** Yes. State lives in files. Open a new chat on the ticket branch and run the next command, it continues from disk.
- **What if I am on the wrong branch?** The ticket commands check the branch and stop you before doing anything.
- **Where do I change the language?** `/config`.
- **Is the spec shared with the team?** Yes. `specs/<KEY>.md` ships in the ticket's own PR, and so do the domains and the team conventions. Your parking list, your config and your permissions never do.
- **Does it commit or push for me?** Never. Those are denied. It can comment on the Jira ticket and on the PR, and it asks you first, every time.
