---
description: Write or refresh the ticket's contract note, the FE assumptions that BE has to correct
argument-hint: '[<TICKET-KEY>] (default: current branch)'
allowed-tools:
  - Read
  - Edit
  - Write
  - Glob
  - Grep
  - Bash(git branch *)
  - Bash(git diff *)
  - mcp__atlassian__getJiraIssue
  - mcp__atlassian__getJiraIssueRemoteIssueLinks
  - mcp__atlassian__lookupJiraAccountId
  - mcp__atlassian__addCommentToJiraIssue
---

# Command: /contract

Write or refresh the ticket's **contract note**: the assumptions FE is about to build against, posted where BE will see them, early enough to be corrected for free.

**This command owns the procedure.** `/ticket` emits the note by following it, `/qa-scenarios` reads it, and `/wrap` audits it. None of them redefine it.

Communicate in the dev's chat language (`my-config.md`). Most important: talk simple, clear, short, and direct, with plain examples and a diagram when it helps. No makeup, no buzzwords, no drama, never a wall of text, but not telegraphic. Also be critical: challenge the dev, never agree just to please, verify claims against the code. Apply this, do not just acknowledge it.

**Lens for this step:** the other side of the wire. You are writing for a BE dev who never opened the FE code, who will read this between two other tickets, and who has to spot in ten seconds whether FE got it wrong.

## The problem this exists for

Some decisions need two sides, and **one side can take them alone, in silence, the moment it picks up the ticket.** The other side finds out when it integrates, or in production.

Four classes. A ticket usually has one or two, never all four:

| Class | The question nobody asks out loud |
| --- | --- |
| **Shape** | Which fields, which types, nullable or not, which enum values |
| **Timing** | Who gates the new data, behind which toggle, what arrives when it is off |
| **Meaning** | Units, timezone, null against absent against zero, empty list against error |
| **Failure** | Status codes, partial data, what the FE shows when it breaks |

## Why it is a statement, not a question

**Never ask "what shape is the payload?"** That makes BE think and write, and it costs nothing to ignore.

**State what you are about to build, and ask them to correct it.** That turns an open question into a review: cheap to answer, uncomfortable to ignore. It also means the note is useful even when nobody answers, because the assumption is now in writing, on the ticket, with a date.

**This is not a blame clause.** The note never says "if you do not answer it is your fault". FE commits its assumptions in writing and invites correction. That is all. A note that reads as offloading blame does not get answered, it gets resented.

## Where it lives

| Where | What for | Who reads it |
| --- | --- | --- |
| `## Contract` in `.claude/specs/<TICKET-KEY>.md` | The versioned copy, and what `/implement` builds against | The dev, `/qa-scenarios`, `/wrap` |
| A **comment on the Jira ticket** | The delivery | **BE** |

**BE does not read your PRs**, the same way QA does not. The ticket is the only surface both sides already open.

## Who runs this, and when

| Command | What it does |
| --- | --- |
| `/ticket` | **Drafts the section with the dev (step 9), then posts the note (step 11).** Both before `/implement` |
| `/contract` | Rewrites it, on demand, when the assumptions change or BE answers |
| `/implement` | Builds against the section. It never invents a shape the contract does not name |
| `/qa-scenarios` | **Turns every unconfirmed assumption into a QA scenario** |
| `/wrap` | **Audits.** Assumptions still unconfirmed do not close in silence |

**The dev writes the assumptions, you draft them.** Steps 3 and 4 produce a proposal. It goes into the spec draft, the dev corrects it, and **what they approve is what gets posted, word for word.** You never post something the dev has not read.

**Why at `/ticket` and not later.** The decision gets taken when someone picks up the ticket. An artifact that arrives with the PR arrives after the decision was already made alone. **The note is emitted at the moment of the decision, not at the moment of the code.**

## Steps

1. **Branch check + identify the ticket.** Run `git branch --show-current`. Take the key from `$ARGUMENTS` or, if empty, from the current branch. Read the spec at `.claude/specs/<branch>.md`. If there is no spec, say so and stop: the note is built from it.

   **Then read the ticket's comments (`getJiraIssue`) and look for a contract note that is already there.** Two kinds, and they change what you do next:

   - **A note from the other side** (`[BE -> FE] Contract check`). BE picked up the ticket first and wrote down what **it** is about to build. **Read it before you draft a single assumption.** Yours are written against theirs, not against the air. Where you disagree, say so in your note, quoting their ID. Where you agree, do not restate it, reference their ID and move on.
   - **A note from a previous run of this command** (`[FE -> BE] Contract check`). Take its comment id into the marker if the spec lost it, and edit that comment instead of creating a second one.

   **Also read any reply under the note.** A BE answer is the only thing that moves an assumption out of `unconfirmed`.

   **Neither side waits for the other.** Each emits its note at its own moment of decision. If BE never wrote one, you write yours anyway. The order in which the two tickets get picked up does not change anything.

2. **Decide whether this ticket crosses the FE-BE boundary. The default is yes.**

   **Never ask the dev "does this need something defined with BE?"** If they knew, there would be no problem to solve. That decision is invisible from where they stand, which is the whole reason this command exists. **You propose the assumptions, the dev prunes them.**

   **Skip only when the dev confirms the ticket touches no server data at all**: styling, copy, local state, a refactor with nothing from the API in it. **You never reach that conclusion on your own.** Say what you found and why, out loud, and let the dev overrule you.

   Signals that it crosses, any one is enough:
   - The plan touches a service, an API client, or a hook that fetches.
   - It adds or changes a type that mirrors a server payload.
   - The ticket or its Confluence names an endpoint, a field, or a payload.
   - A feature toggle appears anywhere, in the ticket, the spec, or the code.
   - The Jira has a linked BE ticket (`getJiraIssueRemoteIssueLinks`, or the issue links).

   **A note that was not needed costs a comment nobody reads. A note that was needed and never went out is a production bug.** When in doubt, write it.

3. **Draft the assumptions.** One per joint decision, never more than four or five. Each one:
   - **Is a statement, in the present tense.** Never a question, never "should we".
   - **Names the exact thing:** the endpoint, the field, the toggle. Not "the response", but `GET /genetic-plans/{id}/presets`.
   - **Says what happens in the boring case:** toggle off, list empty, value missing.
   - **Can be proven wrong by a BE dev reading it**, without opening the FE code.
   - **Carries one stable ID:** `@<TICKET-KEY>-CONTRACT-01`, `-02`. Same scheme as the QA scenarios, so a single ID travels across the spec, the note, a QA scenario and a bug.

   **The spec is the source, not your imagination.** Every assumption comes from the plan, the ticket or the Confluence. If the spec does not say what happens when the toggle is off, **that is the most valuable assumption in the note**, because nobody has decided it yet.

4. **Read it before it goes anywhere.** Four checks, and you fix what fails:
   - **No question marks.** Every line is an assertion.
   - **No FE internals.** No component names, no hooks, no file paths. BE cannot check any of it.
   - **One ID per assumption, exactly one.**
   - **No blame, no deadline, no "otherwise".** Ask for a correction, nothing else.

5. **Write it into the spec** as a `## Contract` section, right after `## Background`. Its first line carries the id of the Jira comment, so the next run edits that comment instead of stacking a new one:

   ```markdown
   ## Contract

   <!-- contract: jira-comment=none -->

   | ID | Class | Assumption | Status |
   | --- | --- | --- | --- |
   | `@GT3021-CONTRACT-01` | Shape | `Preset.icc` is `number | null`. Empty array when there are none, not a 404 | unconfirmed |
   | `@GT3021-CONTRACT-02` | Timing | `icc` ships behind the BE toggle `newGenexPresets`. With it off the field is **absent**, not null | unconfirmed |
   ```

   **Status is one of `unconfirmed`, `confirmed`, `corrected`.** New assumptions start `unconfirmed`. When BE answers on the Jira, the dev tells you and you set it, quoting what BE actually said. **You never mark something confirmed because it sounds right.**

   **Never invent the marker's value.** Read it, carry it forward, and only step 6 changes it.

6. **Post it to the Jira ticket, as one comment that you keep editing.** `addCommentToJiraIssue`, with the cloudId `8b36e6f8-92db-4fb0-ac8c-ab4122e50083`.

   - **Marker says `jira-comment=none`:** call it without `commentId`. It creates the comment. **Write the new id into the marker.**
   - **Marker carries an id:** pass it as `commentId`. It **updates that same comment in place.**

   The body, in English, and nothing else:

   ```
   [FE -> BE] Contract check, <TICKET-KEY>

   I am about to build against these assumptions. If any of them is wrong, reply here.

   @<KEY>-CONTRACT-01  SHAPE
     GET /genetic-plans/{id}/presets returns `presets: Preset[]`,
     `Preset.icc: number | null`. Empty array when there are none, not a 404.

   @<KEY>-CONTRACT-02  TIMING
     The `icc` field ships behind the BE toggle `newGenexPresets`.
     With the toggle off the field is ABSENT, not null.

   Owner FE: <the dev>    Owner BE: <the BE dev, or unassigned>
   ```

   **About the mention, and this is a real trap.** With `contentFormat: markdown`, an `@name` is **plain text and notifies nobody**. A real Jira mention needs `contentFormat: adf` and a mention node carrying the BE dev's `accountId`, which you get from `lookupJiraAccountId`.

   - **Look up the BE owner** from the linked BE ticket's assignee, or ask the dev who it is.
   - **If you find the accountId**, post as `adf` with a real mention, so Jira notifies them.
   - **If you do not**, post as `markdown`, and **say plainly that nobody was notified**, so the dev adds the mention by hand in Jira. Do not pretend the note went out to a person.

   The comment posts under the dev's account, with no mention of Claude or AI anywhere.

7. **Tell the dev what happens next**, in two lines. The note is on the ticket. The unconfirmed assumptions become QA scenarios at `/pr`. `/wrap` will not close the ticket without naming the ones that never got an answer.

## What this note is, and what it is not

| It is | It is not |
| --- | --- |
| What FE is about to build against | A spec of the API. BE owns that |
| An invitation to correct, cheap to answer | A question, which is expensive to answer and free to ignore |
| Useful even when nobody replies, because the assumption is in writing | A guarantee that anybody replied |
| Emitted from one side, at that side's moment of decision | A negotiation. It works whether FE or BE picked up the ticket first |
| Agnostic. Answerable with a keyboard and nothing else | Something BE has to adopt. If BE runs this workflow too, it emits its own `[BE -> FE]` note and the two meet on the ticket. That is a bonus, not a requirement |

**It does not catch a BE change that has no FE ticket.** If BE adds a field to an existing endpoint on its own, no `/ticket` ever runs, and no note is ever written. **Do not claim otherwise.** Catching that needs a schema diff in CI, comparing the API contract between builds. This note is the human layer, not the mechanical one.
