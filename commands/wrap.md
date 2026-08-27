---
description: Close the ticket, verify completeness, consolidate the domain rules, and write the summary at the top of the spec
argument-hint: '[<TICKET-KEY>] (default: current branch)'
allowed-tools:
  - Read
  - Edit
  - Write
  - Glob
  - Grep
  - Bash(git branch *)
  - Bash(git diff *)
  - Bash(git fetch:*)
  - Bash(git ls-files:*)
  - Bash(git rev-parse *)
  - Bash(git status *)
  - Bash(gh pr view:*)
  - mcp__atlassian__getJiraIssue
  - mcp__atlassian__addCommentToJiraIssue
  - Task
---

# Command: /wrap

Close the working process of the ticket.

Communicate in the dev's chat language (`my-config.md`). Most important: talk simple, clear, short, and direct, with plain examples and a diagram when it helps. No makeup, no buzzwords, no drama, never a wall of text, but not telegraphic. Also be critical: challenge the dev, never agree just to please, verify claims against the code. Apply this, do not just acknowledge it.

**Lens for this step:** completion auditor. Verify the acceptance criteria, hunt gaps, TODOs, and open Pending, do not close over holes.

## Steps

1. **Branch check + identify the ticket.** Run `git branch --show-current`. Take the key from `$ARGUMENTS` or, if empty, from the current branch. If the branch does not look like a ticket branch or there is no spec in `.claude/specs/` that matches, say so and **do not continue** until the branch is confirmed. Read the spec at `.claude/specs/<branch>.md`.
   - If the spec has a `## Workflow` block, mark the `wrap` step in progress there: `- [ ] wrap` to `- [~] wrap`. Touch **only** that step.

2. **Convergence check, before closing verify the ticket is really complete.** Delegate this scan to the `done-checker` subagent (Task tool) to keep this thread clean, it returns the findings. If it is not available, run the checks below here yourself. **Pass it the base branch**, it has no way to know it. Either way the checks are:

   a. **Pending tasks.** If the spec has a `## Tasks` section, list the items still in `- [ ]`. If any are unchecked, show them and ask: do they get parked, are they implemented now, or were they left out of scope on purpose?

   **Whenever something gets parked in this step, follow `/future-ticket`.** It owns the format, the ID and the TODO comment. Never append a row to `.claude/future-tickets.md` by hand.

   b. **TODOs and FIXMEs.** Run `git diff --name-only origin/<base>...HEAD` to list the files touched in the ticket, with the base from `gh pr view --json baseRefName` or the spec's `## Base branch`. Grep `TODO|FIXME` in those files. If you find any, show them. **Do not hardcode `master`:** when the ticket branched off a feature branch, diffing against master lists the whole initiative's files, not this ticket's. **Drop config and secret files from the list: `.npmrc`, `.envrc`, and any `.env*` file. Never read, grep, or ask about them, even if they show up.**

   c. **Scope vs FE Tasks.** Review the spec's _FE Tasks_ section against what was implemented. Did anything get left undone that is not parked in `.claude/future-tickets.md`? If there are gaps, name them before closing.

   d. **Ticket acceptance criteria.** Fetch the Jira ticket with `getJiraIssue` (use the cloudId `8b36e6f8-92db-4fb0-ac8c-ab4122e50083`) and read its acceptance criteria (in the description field, usually as "Acceptance Criteria" or Given/When/Then scenarios). For each criterion, check it against what was implemented and say whether it is covered, partial, or not covered. If the ticket has no explicit ACs, say so and fall back to the scope check (sub-step c). Do not close with an uncovered AC without flagging it.

   e. **Open Pending items.** If the spec has a `## Pending` section with open items (`- [ ]`), show them. The ticket does not close with open Pending. Each one must be resolved now, or the dev decides to drop it or park it. Do not close over an open Pending item without flagging it.

   f. **Spike deliverable.** A spike delivers a document, a POC, or both. The spec says which.

   **If there is a POC:** its PR often never merges to master, and that is not a gap. Do not treat an open or closed-without-merge PR as incomplete work. Ask the dev what happens to it: it merges, it stays as a reference, or it becomes a new ticket. If it merged, it was production code and the checks above already apply to it.

   **If there is a document,** it lives in `.claude/specs/<TICKET-KEY>/`. **The Confluence page has to be published before the ticket closes.** `/implement` already asked, but a spike can sit for days between the two steps, so ask again, in this order:
   - **Did you create and publish the page?** If not, the ticket is not done. Do not close it, and do not go on to the next sub-step.
   - **Ask for the page link** and write it into the spec, near the top, with the page title. If the spec already carries it, check it is the same one.
   - **Then offer to delete `.claude/specs/<TICKET-KEY>/`.** Those drafts never get committed, so once the page is up they are uncommitted clutter that only grows. The document lives in Confluence and the spec keeps the link. **You never delete anything.** If the dev says yes, hand them the command and they run it. If they say no, leave the folder alone and do not bring it up again.

   Only after the convergence check do you continue with the closing steps.

3. **Update the shared registries** (team from `my-config.md`):

   **First, the freshness check. Blocking, before you write a single line.** Many devs write into these files, and your branch holds a photo of them taken the day you cut it. Rewriting a rule on top of a photo is how the domain ends up lying, and git only complains when you touch the same lines.

   The exact procedure is in `.claude/domains/README.md`, section _The freshness check_. In short: `git fetch origin`, then for each file you are about to touch, `git diff HEAD...origin/<base> -- <file>`, and the same against `origin/master` when the base is not master. Untracked file, or `fetch` fails: skip it, carry on. **Anything else non-empty: stop, show the dev exactly what changed, and let them update the branch before you write.**

   **The base branch:** take the live one from `gh pr view --json baseRefName`. Only if there is no PR yet, fall back to the spec's `## Base branch`, and if the spec has neither, ask. Never assume `master`.

   a. **Domains** (`.claude/domains/<product>/<domain>.md`, the ones the spec declares in its `## Domains` block). For each product rule this ticket surfaced, decide **one** of three things, out loud, and show the dev before writing:
   - **New rule:** no existing rule covers this behavior. Add a `##` section, tagged with the ticket, e.g. `` `[<TICKET-KEY>]` ``.
   - **Replaces an existing rule:** the behavior changed. **Rewrite that rule in place and carry both tickets in the tag**, e.g. `` `[GT-2988, <TICKET-KEY>]` ``. Never leave the old version sitting next to the new one. Two versions of the same rule are worse than none, because `spec-reviewer` will enforce the stale one against a good ticket.
   - **Not a rule:** it is a hook's return shape, a planned rename, migration state, or feature-toggle scaffolding. It does not go in. Code notes belong in the code, migration state belongs in its own log.

   A rule earns its place only if the code does not tell you in 30 seconds. If the spec declared a domain as `(new)`, create the file now, named after the behavior, never after the epic and never after the screen. See `.claude/domains/README.md`.

   b. **Team conventions** (`.claude/team-conventions/<team>.md`): any team process convention that came up (how the team does bugs, releases, TODOs). Add or replace, same discipline. Only touch it if something new came up. **The freshness check applies here too**, it is the other file many devs write into.

   Domains are about the product, team conventions are about how the team works, keep them in their own file.

   **Both files are written in English, always**, whatever language the dev is talking to you in. They ship in the PR and someone who does not speak that language will read them. Translate as you write, never write in the dev's language and translate afterwards.

4. **Write the tiny summary** of the ticket as a `## Summary` section at the **top of the same spec** (`.claude/specs/<branch>.md`), above everything. **In English, like the whole spec:**
   - What the ticket was.
   - What had to be done.
   - What we did.
   - A minimal mention of the domain rules touched, saying which were added and which were replaced.
     Very short and grounded.

5. **Audit the QA scenarios. This step never writes them.** `/pr` published them and `/review-comments` kept them current. Here you only check that both copies exist.

   a. **In the spec?** Read the `## Suggested QA scenarios` section of `.claude/specs/<branch>.md` and its marker:

      ```markdown
      <!-- qa-scenarios: jira-comment=446429 -->
      ```

   b. **On the Jira ticket?** The marker carries the comment id. If it says `jira-comment=none`, QA never got them.

   **If either is missing, the ticket does not close.** It means `/pr` was skipped or it failed halfway. Say which one is missing and run `/qa-scenarios`, which rewrites both.

   **Do not compare shas, and do not add a staleness check.** The spec is committed, and every commit moves `HEAD`, so there is no sha you can compare that does not lie about being stale. The scenarios stay current because `/review-comments` rewrites them whenever it touches code, not because something detects rot.

   c. **The `## FE Verification` block, if the ticket produced one.** This step never writes it either, it reads it for honesty:
   - **Nothing reads as QA sign-off.** The `> FE verification only` line is there, and the verdict line is a neutral coverage summary, never "safe to approve".
   - **No fabricated coverage.** A scenario is ➕ or 🛡️ only with a real named test, uncertain is 👀 Manual. No `✅` for a test that did not run, and no green nobody could see.
   - **The table and the prose do not duplicate.** The prose carries only what a cell cannot (the caveats and gaps), never a re-narration of the rows. The changed-files footprint is bounded to the changed code, Material gaps are ticket-specific.
   - **Manual is not hidden or dressed as a failure.** Many 👀 rows in FE is the honest picture, not a gap to paper over.
   - If any of these fails, say so and have the dev fix the block before closing. **Do not check whether it is stale by sha**, same rule as above.

6. **Audit the contract note. This step never writes it.** Read the `## Contract` section of the spec.

   - **No section, and the ticket touched server data?** `/ticket` skipped it or it failed. Say so and run `/contract`.
   - **No section, and the ticket was pure FE?** Fine. Say it out loud, one line, so the skip is on the record.

   **List every assumption still `unconfirmed`.** The ticket does not close in silence over them. For each one, say what FE built and that BE never answered, and ask the dev: did BE confirm it somewhere else, is it wrong, or does it ship as a known guess?

   **A known guess that ships is not a failure**, it is a risk somebody chose. It has to be named, and it should already be a QA scenario. Check that it is. **What is a failure is closing the ticket without anybody noticing the guess was there.**

   **You never mark an assumption `confirmed`.** Only the dev does, quoting what BE actually said.

7. **Recall the parked findings** from this ticket: rows in `.claude/future-tickets.md` with Origin = the current ticket key. If the file does not exist, nothing was parked, skip it. Show them in case the dev wants to turn one into a Jira now, with `/draft-ticket <ID>`.

8. **Close the step and confirm the artifacts.** If the `review` step is still `- [ ]` in the `## Workflow` block (the dev skipped review, no PR comments), mark it skipped: `- [ ] review` to `- [-] review`. Mark the `wrap` step done: `- [~] wrap` to `- [x] wrap`. Then confirm the artifacts at hand: spec with summary, updated Tasks, QA scenarios, the contract note, domain rules, future tickets.

   **Last thing, and it is the one everyone forgets: none of this reaches the team until it is committed.** The spec, the domain rules and the team conventions are files in the working tree. Tell the dev which ones changed, and that they belong in a commit on this branch, or the PR ships the code without the contract that explains it. **You never run `git add`, `git commit` or `git push`.** Name the files, the dev does the rest.
