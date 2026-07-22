# Workflow cheatsheet: Jira tickets

Quick reminder to move fast during day-to-day work. For the full story (what it is, why it exists, how it works, how to customize), read the **Manual**: `.claude/workflow-manual.md`.

> **Hard rule (non-negotiable):** the assistant never runs `git commit` or `git push`, never appears as a co-author, never creates a PR, and never replies to a review comment. You drive git and GitHub. The one thing it posts is the QA scenarios, and it shows you the exact text and waits for your yes.

## First run

**`/setup`, once per repo, by one person.** Only if the workflow is new in this repo. It writes the repo's constants into `workflow-config.md` (the test command, what the pre-push hook checks, the name of the acceptance-criteria section) and replaces whatever the workflow carried from the repo it came from. **You do not run this in a repo that already has the workflow.**

**`/config`, once per dev.** Pick your team and your chat language. It writes `.claude/my-config.md`, and from there the workflow knows your Jira prefix and module (from `teams.md`) and the language to talk to you in. If `my-config.md` is missing, `/ticket` triggers this automatically. Re-run `/config` anytime to change it.

`/setup` is the repo's. `/config` is yours. They are not the same thing.

**To hand the workflow to another team:** `bash .claude/install/make-kit.sh`. It builds the zip, and the zip is the only thing you send. The Manual explains what goes in it and what does not.

## The commands

You (step 0): create the branch, named like the ticket key (`GT-XXXX`, `TOM-XXXX`, ...). Then one command per step, run when you want, not force-chained.

| Command | Use it to |
| --- | --- |
| `/ticket <KEY>` | Fetch the Jira ticket, gather inputs, build the spec with you, show the Technical Plan + Tasks, **draft the contract note for BE**, write the spec only once you approve |
| `/implement` | Run the Task checklist one by one, mark `[x]`, run tests |
| `/contract` | Rewrite the contract note, on demand, when the assumptions change or BE answers |
| `/pr` | Build the PR description (translated to English), **and publish the QA scenarios** |
| `/review-comments` | Evaluate and apply PR comments from teammates and review bots, **and update the QA scenarios if the code changed** |
| `/qa-scenarios` | Write, refresh, or republish the QA scenarios. Run it whenever you want |
| `/wrap` | Validate against the ticket's acceptance criteria, consolidate the domain rules, write the summary on top of the spec, audit the QA scenarios and the contract |
| `/status` | Show which step you are on (spec, implement, pr, review, wrap) + PR state |
| `/catchup` | Recover the full state (git + spec) and reconcile it against the code before continuing, after a resume or a compaction |
| `/config` | Set or change your team and chat language |
| `/setup` | **Install the workflow in a new repo.** Once, by one person, never again |
| `/update` | Merge a newer version of the workflow in, keeping your adaptations and whatever you customised |
| `/private` | The workflow stops showing up in git. Yours alone, nobody else sees it |
| `/share` | The workflow goes back into git, so the team can have it |
| `/guide` | Show this cheatsheet |
| `/future-ticket <what you found>` | Park an out-of-scope finding, and optionally leave a `TODO` in the code |
| `/draft-ticket FT-X` | Draft the Jira (English) for a parked item |

`/implement` and `/wrap` call `/future-ticket` on their own when something needs parking. Type it yourself when you trip over something and want it out of your head now.

## The contract note

**Some decisions need two sides, and one side can take them alone, in silence, the moment it picks up the ticket.** The payload shape. Which toggle gates the new data, and what arrives when it is off. Units, timezones, null against absent. What a failure looks like. The other side finds out when it integrates, or in production.

So `/ticket` writes down what FE is about to build against, and posts it on the Jira for BE to correct:

```
   [FE -> BE] Contract check, GT-3021

   I am about to build against these assumptions.
   If any of them is wrong, reply here.

   @GT3021-CONTRACT-01  SHAPE
     `Preset.icc` is `number | null`. Empty array when
     there are none, not a 404.

   @GT3021-CONTRACT-02  TIMING
     `icc` ships behind the BE toggle `newGenexPresets`.
     With the toggle off the field is ABSENT, not null.
```

**It states, it does not ask.** A question makes BE think and write, and costs nothing to ignore. A statement makes it a review: cheap to answer, uncomfortable to ignore. And it is useful even when nobody answers, because the assumption is now in writing, on the ticket, with a date.

**You are never asked whether the ticket needs one.** If you knew a decision was pending with BE, you would not have this problem. The workflow proposes the assumptions, **you prune them.** The only way to end without a note is you saying the ticket touches no server data.

**Nobody waits for anybody.** The note goes out at your moment of decision, whether BE picked up its ticket first, later, or never. If BE runs this workflow too, it posts its own `[BE -> FE]` note and yours is written against it. That is a bonus, not a requirement: **the note is answerable with a keyboard and nothing else.**

Then `/pr` turns every unconfirmed assumption into a QA scenario, and `/wrap` will not close the ticket without naming the ones nobody ever answered.

**What it does not catch.** A BE change with no FE ticket. Nobody runs `/ticket`, so no note exists. Catching that needs a schema diff in CI, and that is the next step, not this.

## The QA scenarios

**They live in two places, and they are always written together.**

```
   the spec        the versioned copy, travels in the PR if you commit it
   a Jira comment  the delivery. QA reads this, and only this
```

```
   /pr               creates both. QA has them from the moment the PR exists
   /review-comments  rewrites both, if it touched code
   /qa-scenarios     creates or rewrites both, whenever you want
   /wrap             audits: are they in both places?
```

`/qa-scenarios` owns the procedure. The other three follow it, they never redefine it.

**They do not go in the PR description.** QA does not read PRs, and it only cluttered the PR with text the dev had to scroll past.

**The Jira comment carries a second block: `## FE Verification`.** What FE actually checked, as a per-scenario coverage table (new test, pre-existing test, or manual QA) plus the changed-files footprint and the gaps, in neutral text. `/implement` produces it, `/pr` publishes it next to the scenarios, `/wrap` audits it. It is not QA sign-off, it is better inputs so QA keeps its scope. The full format lives in `qa-scenarios.md`.

**The Jira comment is edited, never duplicated.** The spec's marker carries its id, and every later run passes that id back. QA reads one comment, and it is always the current one. That is what makes it safe to publish at the PR instead of waiting for the ticket to be ready.

`/wrap` does not close the ticket if either is missing.

## The subagents (they run on their own)

Read-only helpers with a clean context. The commands call them, you never invoke them by hand. You still hold every gate. Full explanation in the Manual.

| Subagent | Runs during | What it gives you |
| --- | --- | --- |
| `code-explorer` | `/ticket` | The relevant files and conventions for the ticket's area |
| `spec-reviewer` | `/ticket` | A hostile review of the spec **before you approve it**, and before any code exists |
| `diff-reviewer` | `/implement`, `/review-comments` | A hostile review of the diff before the PR, and of the code you write answering comments |
| `done-checker` | `/wrap` | What is left unfinished, against the acceptance criteria |
| `qa-suggester` | `/pr`, `/review-comments`, `/qa-scenarios` | The QA scenarios, in Gherkin, one ID each |

**The spec is the contract, and only you change it.** In `/review-comments`, a comment that contradicts the spec or a domain rule is never applied on its own, not even a bot's ` ```suggestion ` block. You get shown the collision and you decide.

## Remember

- **State lives in files, not the chat.** A new chat + the correct branch + the next command continues exactly where you left off. A ticket can span days and many chats.
- **Be on the correct branch before a command.** The ticket commands (`/ticket`, `/implement`, `/pr`, `/qa-scenarios`, `/wrap`) check it and stop you if it is wrong. `/review-comments` takes your branch's PR. `/draft-ticket` works by item ID, not branch.
- **Commit the spec.** `specs/<KEY>.md`, `domains/` and `team-conventions/` are files in your working tree. Nothing reaches the team until you commit them on the branch. `/wrap` reminds you and names them, and it never runs git for you.
- **Step tracking:** the spec carries a `## Workflow` block (spec, implement, pr, review, wrap). Each command marks only its own step (done, in progress, pending, or skipped). The status line and `/status` read it.

## Where things live (quick)

| File | What it holds |
| --- | --- |
| `agents/` | The subagents the commands call (see the table above) |
| `specs/<KEY>.md` | The full ticket spec (sections + Domains + Technical Plan + Tasks + Pending + `/wrap` summary) |
| `domains/<product>/<domain>.md` | The product's behavior, one file per domain. Outlives every ticket |
| `team-conventions/<team>.md` | The team's process conventions (bugs, releases, TODOs) |
| `future-tickets.md` | **Yours.** Parking for out-of-scope findings, via `/future-ticket` |
| `teams.md` | Teams registry (team, Jira prefix, module) |
| `workflow-config.md` | Org constants (cloudId, Jira URL) |
| `my-config.md` | **Yours.** Your personal config (team and chat language) |
| `.gitignore` | The line between the team's files and yours |
| `workflow-style.md` | The communication style |
| `workflow-manual.md` | The full manual (read once) |
