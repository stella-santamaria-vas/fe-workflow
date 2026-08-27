---
description: Write, refresh, or republish the ticket's QA scenarios
argument-hint: '[<TICKET-KEY>] (default: current branch)'
allowed-tools:
  - Read
  - Edit
  - Write
  - Glob
  - Grep
  - Bash(git branch *)
  - Bash(git diff *)
  - Bash(git rev-parse *)
  - Bash(git status *)
  - Bash(gh pr view *)
  - Task
  - mcp__atlassian__addCommentToJiraIssue
---

# Command: /qa-scenarios

Write, refresh, or republish the ticket's QA scenarios. Run it as many times as you want.

**This command owns the procedure.** `/pr` writes and publishes the scenarios by following it, `/review-comments` refreshes them by following it, and `/wrap` audits the result. None of them redefine it. When the rules change, they change here.

Communicate in the dev's chat language (`my-config.md`). Most important: talk simple, clear, short, and direct, with plain examples and a diagram when it helps. No makeup, no buzzwords, no drama, never a wall of text, but not telegraphic. Also be critical: challenge the dev, never agree just to please, verify claims against the code. Apply this, do not just acknowledge it.

**Lens for this step:** the handoff. You are writing for a tester who never opened the code, who may read this eight hours from now, on another continent, with nobody awake to ask.

## The scenarios live in two places

| Where | What it is for | Who reads it |
| --- | --- | --- |
| `## Suggested QA scenarios` in `.claude/specs/<branch>.md` | The versioned copy. Travels in the PR **if the dev commits the spec** | The next dev, and `/wrap` |
| A **comment on the Jira ticket** | The actual delivery | **QA** |

**Both are written together, every time.** They never drift apart, because nothing writes one without writing the other.

**They do not go in the PR description.** QA does not read PRs, and the reviewer already has the diff and the committed spec. A copy in the PR body is noise the dev has to scroll past, and it does not reach the person it was meant for.

## The Jira comment carries two blocks

The QA scenarios, and the **FE Verification** block. Same comment, published together. This file owns the format of both. `/implement` **produces** the FE Verification (it runs the tools), this procedure and `/pr` **publish** it.

- **QA scenarios** = what QA should test (Gherkin). Produced by `qa-suggester`.
- **FE Verification** = what FE actually checked, in neutral text QA consumes with any tool. Produced by `/implement`.

**FE Verification block format.** All text, no attachments. It lives in the spec as `## FE Verification` and is copied into the comment verbatim. Three parts: a one-line verdict, a per-scenario coverage table, and a short prose tail.

```
## FE Verification
> FE verification only. Not QA sign-off.

Coverage: FE automated <N> of <total> scenarios · <M> guarded by existing tests · <K> for QA
Gates: type-check, lints and the affected Vitest specs green (local run, or CI on PR #<num> once it exists).

| QA scenario | Coverage    | Status     | Covered by                         |
| ----------- | ----------- | ---------- | ---------------------------------- |
| @KEY-01     | ➕ New       | ✅ Passed  | <spec file that asserts it>         |
| @KEY-02     | 🛡️ Existing | ✅ Passed  | <pre-existing spec that guards it>  |
| @KEY-03     | 👀 Manual   | Pending QA | <one phrase: why only a human can>  |

Tests that ran (green):
- <spec file 1>
- <spec file 2>

Source files this PR changed:
- <file 1>
- <file 2> (no spec)

Material gaps (this ticket): <the caveat the table cannot hold, or omit>
Suggested for QA: <what only they can confirm>
```

**The three coverage states, one per scenario:**

- ➕ **New**: a test this PR added asserts the scenario.
- 🛡️ **Existing**: no new test, but a named pre-existing test already guards it (regression). Verified by reading it, never assumed from a file existing. Covered, exactly like ➕, never a gap.
- 👀 **Manual**: no test asserts it, QA verifies it by hand. In FE this is most rows (visual, UX, real data and cross-browser have no automated test), and that is the honest picture, not a defect.

**The `Status` column is a separate axis:** `✅ Passed` when the covering test passed, `Pending QA` for a Manual scenario. `Pending QA` is not a failure, it is a check that stays with QA, so it never reads as a dash that looks like it broke. The green check means "passed", never "new". The Coverage column carries no colour, there is no traffic light there.

**The two footprint lists, below the table.** "Tests that ran" names the specs that ran green, one per line, so QA can open them. "Source files this PR changed" is the change footprint, one file per line, flagged `(no spec)` where a changed file has no test. They replace a single "blast radius" arrow line, which was too compressed and hid which files had no coverage.

**The verdict line is a neutral coverage summary, never an approval.** "FE automated X of N, M by existing tests, K for QA". Never "safe to approve": the sign-off is QA's, and the ticket status carries it.

**One row per QA scenario, by its own ID.** The table is the bridge between the two blocks of the comment: the Gherkin above says what to test, the table below says what FE already verified of it, joined by the same `@KEY-NN`.

**The anti-duplication rule, the one that makes table plus prose work.** The table is the map, the prose is only the texture the table cannot hold. The table carries per-scenario coverage (state, result, which test). The prose (Material gaps, Suggested for QA) carries only what a cell cannot: the caveat, the data quirk, the subtle gap. Never narrate the table row by row in prose. Two views of the same fact is duplication QA reads twice, and the two copies drift apart.

**Honesty rules, non-negotiable:** never mark a scenario ➕/🛡️ without a real test that asserts it, uncertain goes 👀 Manual (under-claiming is safe, over-claiming destroys QA trust) · **name the real files: list the actual spec paths, verbatim, never a bare "Vitest passed" — a claim you can open is credible, a claim you cannot reads as invented** · a 🛡️ Existing test is quoted by its real name, never inferred from the fact that a file exists · never claim a green you cannot see, from CI or a local run · the changed-files list bounds "no regression" to the changed code only, never an enumeration of the whole suite · Material gaps are ticket-specific, never a universal boilerplate list QA learns to ignore · **stay inside the ticket's scope: do not name areas the spec declared out of scope. Regression neighbours belong in the QA scenarios, not here.**

**Validity.** A verification result only holds for the code it ran on. If code changes after the block is written, it is stale and gets regenerated before publish or close. `/review-comments` does this when it touches code. This is a written rule, **not** a sha check or a staleness detector (those are forbidden here).

## Who runs this, and when

| Command | What it does with the scenarios |
| --- | --- |
| `/pr` | **Creates them in both places.** They exist and QA has them from the moment the PR does |
| `/review-comments` | **Updates both in place**, and only when it touched code |
| `/qa-scenarios` | Creates or updates both. Run it whenever you want |
| `/wrap` | **Audits them.** Are they in both places? It never writes them |

**Everything is in place from the PR onwards, and every later run edits what is already there.** There is no separate handoff step, and nothing waits for the dev to remember.

**This is safe only because the Jira comment can be edited.** `addCommentToJiraIssue` takes a `commentId` and updates that exact comment. Posting early costs nothing, because every later change rewrites the same comment instead of stacking a new one. QA reads one comment, always the current one.

## Steps

1. **Branch check + identify the ticket.** Run `git branch --show-current`. Take the key from `$ARGUMENTS` or, if empty, from the current branch. If the branch does not look like a ticket branch, or there is no spec at `.claude/specs/<branch>.md`, say so and **do not continue** until the branch is confirmed. Read the spec.

2. **Generate the scenarios.** Delegate to the `qa-suggester` subagent (Task tool). Give it the ticket key, the path to the spec, and the diff, **all relative to the repo root. Never hand it an absolute path**, it tends to echo them back. It fetches the Jira and the Confluence itself. If the subagent is not available, do the work here following the `qa-suggester` agent's own rules.

   **The diff:** `git diff origin/<base>...HEAD`, with the base from `gh pr view --json baseRefName`, falling back to the spec's `## Base branch`. **Never hardcode `master`:** when the ticket branched off a feature branch, diffing against master brings the whole initiative's changes, not this ticket's. **Ignore config and secret files: `.npmrc`, `.envrc`, and any `.env*` file. Never read them or base a scenario on them, even if they appear in the diff.**

3. **Keep only the deliverable: the `Feature` block.** A title, a trailing file list, a closing remark, an "out of scope" list, is not part of it. Drop it.

   **If the subagent returned a `### For the dev — not published` block, that is not part of the deliverable either.** Show it to the dev in the chat, in one line each, and **never** write it into the spec or the Jira comment. It is a heads-up about a discrepancy (the diff carrying another ticket's changes, the spec disagreeing with the code), and QA has no use for it.

4. **Read it before it goes anywhere.** Five checks, and you fix what fails:
   - **No absolute disk path.** Paths are relative to the repo root.
   - **No preamble, no meta-commentary, no sign-off.**
   - **Every `Then` is observable on screen.** Not "the sort helper groups the ICC family first", but "the options appear in this exact order: ...". If a `Then` names a function, QA cannot run it.
   - **One ID and one category tag per scenario, exactly one each.** The tag line is the ID plus a category from the canonical list (`@happy-path`, `@negative`, `@edge`, `@validation`, `@permissions`, `@regression`), e.g. `@GT2998-07 @regression`. The ID is `@<KEY><NN>` and carries nothing else: no area, no acceptance criterion, no toggle state. A `Scenario Outline` carries one ID and one category that cover every row.
   - **The acceptance-criteria banners are there, and so is the legend.** One `# ========== ACn — ... ==========` per acceptance criterion in the ticket's order, a final `# ========== Beyond the AC — found by FE ==========`, and one `# ACn = ...` legend line under `Feature:`. A banner with no scenarios under it is a coverage gap: keep the banner and raise it with the dev. Skip all of this when the ticket has no acceptance criteria, which is the usual shape of a bug.

   This text goes straight into a Jira ticket the whole team reads. A tester will act on it without being able to check it against the code.

   **IDs are stable.** A scenario that survives keeps its ID. Never renumber to close a gap left by a deleted one. QA may already have a test tied to that ID. A ticket whose comment was published before the banners existed keeps its old IDs too: reformat the grouping around them, never restamp them.

5. **Write them into the spec**, as a `## Suggested QA scenarios` section. Its first line is an HTML comment that carries the id of the Jira comment, followed by a one-line note that frames the block as a suggestion, not a mandate, so the next run knows what to edit:

   ```markdown
   ## Suggested QA scenarios

   <!-- qa-scenarios: jira-comment=none -->
   > Suggested by FE. QA decides what to test.
   ```

   **Never overwrite the section in silence.** If it already exists, show the dev what changed, by ID: which are new, which changed, which disappeared. **A scenario that disappears is the one to look at.**

   **Never invent the marker's value.** Read it, carry it forward, and only the Jira-publish step changes it.

   **Do not record a commit sha here**, and do not add a staleness check anywhere. The commit that saves this marker moves `HEAD` past whatever sha you wrote, so the comparison reports "stale" on every clean ticket, and a gate that always fires gets ignored. The scenarios stay current because every command that touches code rewrites them, not because something detects rot.

6. **Publish to the Jira ticket, as one comment that you keep editing.** Use `mcp__atlassian__addCommentToJiraIssue` with the cloudId `8b36e6f8-92db-4fb0-ac8c-ab4122e50083` and `contentFormat: markdown`, so the Gherkin renders as a code block. **QA does not read PRs. This comment is the delivery.**

   **The comment body is both blocks: the `## Suggested QA scenarios` and, if the spec has it, the `## FE Verification` block, verbatim.** `/implement` writes the FE Verification into the spec. Here you only copy it into the comment under the scenarios. If there is no `## FE Verification` section yet, publish the scenarios alone.

   - **The marker says `jira-comment=none`:** call it without `commentId`. It creates the comment. **Write the new id into the marker.**
   - **The marker carries an id:** pass it as `commentId`. It **updates that same comment in place.** No second comment, no thread for QA to dig through.

   ```markdown
   <!-- qa-scenarios: jira-comment=446429 -->
   ```

   The comment posts under the dev's account, with no mention of Claude or AI anywhere.

   If the tool is missing, read `permissions.deny` in `settings.json` before blaming the MCP server: **a denied tool does not appear at all, and you will be tempted to quietly skip this step.** Do not. Say the tool is missing, print the comment ready to paste, and let the dev post it.

   **If the update fails because the comment was deleted**, say so, create a new one, and update the marker with the new id.

## What these scenarios are, and what they are not

| They are | They are not |
| --- | --- |
| What QA should test about the FE that changed | The tests themselves. QA writes and runs those |
| Gherkin, readable without opening the code | Another artifact written for the dev |
| A suggestion. QA decides what to run | A replacement for QA |

**These are what to test, not the tests themselves.** QA writes and runs the tests.

**The acceptance criteria are a floor, not an index.** Cover every one of them, then go hunt for what they do not mention: the state nobody wrote down, the feature toggle turned off, the neighbour that could regress.

**Every unconfirmed assumption in the spec's `## Contract` section becomes a scenario.** Read that section in step 2 and hand it to the subagent along with the spec. An assumption that BE never answered is code built on a guess, and a guess is exactly what QA should be pointed at. Carry its ID into the scenario's notes, so `@GT3021-CONTRACT-02` and the scenario that covers it can be traced to each other.

```gherkin
# from @GT3021-CONTRACT-02, unconfirmed
Scenario: the toggle is off and the field arrives anyway
  Given the newGenexPresets toggle is off
  When the presets list loads
  Then no ICC column is shown
```

**That is the whole point.** The bug where BE ships new data with no toggle and the FE renders it raw, untranslated and unformatted, is an unconfirmed Timing assumption that nobody tested. Now somebody does.

**If the spec's `## Feature Toggle` section names a toggle, the feature gets scenarios in both states.** Read that section in step 2 and hand it to the subagent along with the spec. Cover what the ticket adds with the toggle **on**, and cover that nothing moved with it **off**.

**The off state is the one that ships first.** It reaches every user the moment the code is deployed, before anybody flips the flag, and it is exactly the state nobody thinks to test. A feature that works on but breaks the old screen off is a bug that ships to everyone and is found by a user.

```gherkin
Scenario: the itemConfiguration toggle is off
  Given the itemConfiguration toggle is off
  When the item list loads
  Then the list behaves exactly as it did before this ticket
```

**If the section says `N/A`, there are no toggle scenarios.** Do not invent a toggle the spec never declared.

**A bug has no acceptance criteria.** It has Steps to Reproduce, Expected, Actual, and sometimes a Root Cause. The Root Cause is the richest input there is: it tells you the conditions that make the bug visible, and those conditions are the scenarios.

The full rules of format and inputs live in the `qa-suggester` agent.
