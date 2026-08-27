---
description: Dive into a Jira ticket and build the spec collaboratively in .claude/specs/
argument-hint: <TICKET-KEY> [optional Jira link]
allowed-tools:
  - Read
  - Edit
  - Write
  - Glob
  - Grep
  - Bash(git branch *)
  - Bash(git checkout *)
  - Bash(git switch *)
  - Bash(git rev-parse *)
  - Bash(git fetch:*)
  - Bash(git diff:*)
  - Bash(git ls-files:*)
  - mcp__atlassian__getJiraIssue
  - mcp__atlassian__getJiraIssueRemoteIssueLinks
  - mcp__atlassian__getConfluencePage
  - mcp__atlassian__searchJiraIssuesUsingJql
  - mcp__atlassian__getAccessibleAtlassianResources
  - mcp__atlassian__lookupJiraAccountId
  - mcp__atlassian__addCommentToJiraIssue
  - Task
---

# Command: /ticket

Start a Jira ticket. The argument is: `$ARGUMENTS` (a ticket key or a Jira URL).

Communicate in the dev's chat language (`my-config.md`). Most important: talk simple, clear, short, and direct, with plain examples and a diagram when it helps. No makeup, no buzzwords, no drama, never a wall of text, but not telegraphic. Also be critical: challenge the dev, never agree just to please, verify claims against the code. Apply this, do not just acknowledge it.

**Lens for this step:** systems architect + skeptical analyst. Dig for the real context, challenge assumptions, do not invent, the spec is the contract. Auto-adjust by the ticket type (from step 3): bug → root-cause detective (reproduce and isolate the cause before proposing); spike → options researcher; story or new feature → greenfield designer (define entities, boundaries, behavior); improvement → respect existing behavior, incremental; tech debt → cleanup engineer (improve structure, same behavior); release → graduation engineer (the code already exists and works, the job is to delete the toggle that gates it and everything that depended on it, changing behavior for nobody except by turning the feature on forever).

**Key principle:** the context does NOT live in the ticket. The dev knows it from the refinements and SWAGs. So do NOT auto-generate or guess the spec: read the ticket, build the template with whatever little can be extracted, and ask the dev to fill in each section. The dev owns the context. **Do not invent content.**

**Team conventions:** at the start, read `.claude/team-conventions/<team>.md` (team from `my-config.md`) to know the team's process rules (how bugs, releases, and TODOs work) before building the spec. If during the ticket the dev clarifies a team process convention, add it there, this is its most common capture moment. Team conventions are about how the team works, domains are about the product, keep them in separate files.

**Language:** you talk to the dev in their language, and **you write the spec in English, all of it**. Same for the domains and the team conventions. Those files ship in the PR and someone who does not speak that language will read them.

**Domains:** the product's behavior lives in `.claude/domains/<product>/<domain>.md`, one file per domain, and it outlives every ticket. The spec is the ticket's contract, and the domains it touches are the contract it inherits. Step 5 resolves them. Read `.claude/domains/README.md` once if you do not know what a domain is.

## Steps

0. **First-run setup.** If `.claude/my-config.md` does not exist, do the `/config` setup before anything else: show the teams, ask the dev which one is theirs and which chat language they want, and write `my-config.md`. This lets the workflow resolve the right Jira prefix and module from the start, without messing things up. If it already exists, skip this step.

1. **Resolve the ticket key** from `$ARGUMENTS` (accepts a key like `GT-1234` or `TOM-5678`, depending on the team, or a Jira URL you extract the key from). The dev's team and ticket prefix come from `my-config.md` (the dev's team) plus the prefix mapping: Genetics is GT, Omega is TOM, Orion is TOR, Cloudvengers is CVT.

2. **Branch check (before anything else).** Run `git branch --show-current` and compare it with the ticket key.
   - If the current branch matches the key, continue.
   - If it does NOT match, say so clearly and offer: switch to the ticket branch if it exists, or create it if it does not. **Do not continue until this is resolved.**
   - **Then ask for the base branch**, the one this PR will target. Default `master`. An initiative usually has its own, like `feature/UDSP-855`, and its tickets branch off that. It goes into the spec, because step 5 and `/wrap` both need it. Ask once, do not guess.

3. **Fetch the ticket** via Atlassian MCP (`getJiraIssue`). Use the cloudId `8b36e6f8-92db-4fb0-ac8c-ab4122e50083`. Read the description and comments. Read the `issuetype` too (bug, spike, story, tech debt, improvement, release) and confirm it with the dev, do not guess it: it defines how the spec is built below.

   **A release does not announce itself in the `issuetype`.** It arrives as a plain **Task with two subtasks, one FE and one QA** (see `team-conventions/<team>.md`), and what it releases is normally a whole initiative. If the ticket looks like that, or its description talks about removing a toggle or graduating a feature, **ask**: _"is this a release?"_ Never assume it from the type alone.

   **Run this on the release Task's key, not the FE subtask's.** The PR carries the Task's key, so the branch does too.

4. **Inputs gate (gather all the ticket context before moving on).**
   - **Attachments:** check the ticket's `attachment` field. If there are any, list them (name, type). For images or mockups that matter, flag them to the dev to confirm or share them: metadata alone does not show you the content of an image.
   - **Linked work items:** check the `issuelinks` field. Show them with their type ("blocked by ...", "relates to ...") and pull in the relevant ones.
   - **Confluence:** check `getJiraIssueRemoteIssueLinks` and the description for Confluence smartlinks. If there are any, read the page with `getConfluencePage`. If you find none, ask: _"is there a Confluence page for this ticket?"_.
   - **Figma:** if the ticket references a Figma mockup, read it with the Figma MCP (Dev Mode) and use the design as input. If the Figma MCP is not connected or cannot read it, ask the dev for a screenshot. Never assume the design from metadata or the file name. <!-- TODO (Figma MCP): the Figma Dev Mode MCP server must be connected for this to work, and its tool added to allowed-tools above. Until the dev connects it, this step falls back to asking for a screenshot. -->

5. **Resolve the ticket's domains (blocking, before any draft).** List the domain files of the dev's product (`.claude/domains/<product>/`, product from the team: Genetics writes into `genetics/`, Omega, Orion and Cloudvengers into `pulse/`). Propose which ones this ticket touches and have the dev confirm.
   - **Read only the confirmed ones.** Loading the whole folder is how a preset ticket ends up reasoning about help links.
   - Those rules are the contract this spec inherits. If the ticket needs to change one of them, that is a deliberate change to the contract: say it out loud and let the dev decide. It never happens in silence.
   - If no existing domain fits, say so and propose a name for the new one. Name it after the behavior, never after the epic and never after the screen.
   - **Then run the freshness check, blocking, before you read a single rule.** Your branch holds a photo of the domain, taken the day you cut it. `spec-reviewer` is about to validate the draft against it, so the photo has to be current. The exact procedure is in `.claude/domains/README.md`, section _The freshness check_: `git fetch origin`, then `git diff HEAD...origin/<base> -- <file>` for each confirmed domain **and for `team-conventions/<team>.md`**, plus the same against `origin/master` when the base is not master. Untracked file, or `fetch` fails, means skip it and carry on. **Anything else non-empty: stop, show what changed, and the dev updates the branch.**

6. **Opt-in exploration.** Before searching anything, ask: _"Should I look for related tickets and explore the codebase to pre-fill Related Tickets and Related Files? If you already know what applies, you can fill it in and we save tokens."_
   - If **yes**:
     - **Related Tickets:** quick search with `searchJiraIssuesUsingJql` (same epic / labels), in this thread.
     - **Related Files (delegate the heavy part):** hand the codebase exploration to the `code-explorer` subagent (Task tool), so this thread stays clean. It reads the ticket's area read-only and returns a short summary of the relevant files and the real conventions. If the subagent is not available, fall back to a Glob/Grep pass here. **Either way, never open config or secret files: `.npmrc`, `.envrc`, and any `.env*` file. Skip them in every Glob/Grep/Read and never report them.**
     - Report what you found and have the dev confirm. The source of truth is what they put in the sections.
   - If **no**: leave Related Tickets and Related Files with `[fill in: ...]` and continue.

7. **Present the spec draft, section by section, in this exact order.** Say it plainly first: this is the pre-spec draft, nothing is written to disk yet, we are still shaping it together. Then go section by section:
   1. **Background**: context + cause/origin of the ticket + business need (the problem)
   2. **Goal**: objective + value to the user and the business
   3. **Feature Toggle**: does this ticket's code ship behind a toggle? **Do not guess: the base branch from step 2 usually answers it.** Three possible answers:
      - **The initiative already owns one.** If the base branch belongs to an initiative (`feature/UDSP-855`), the toggle is the **initiative's**, and its child tickets **use** it. They never create a second one. Read the real name out of `src/dev-tools/feature-toggles.js` and record it. Never invent it.
      - **It needs a new one.** A new initiative, or a standalone change risky enough that the team wants it deployed before it is turned on. Propose a name in `lowerCamelCase`, the convention the `add-feature-toggle` skill enforces, and say what it gates.
      - **`N/A`.** A bug fix, copy, styling, or a refactor with no behavior change.

      **You propose, the dev decides**, based on the ticket type, the base branch and the risk. **Never ask "does this need a toggle?" from a blank page**, same rule as the Contract: the dev prunes what you propose.

      **On a release ticket this section flips meaning:** it names the toggle being **graduated**, the one this ticket deletes. Same section, the two ends of a toggle's life. Record the name and which sides are removing it, because a release is sometimes FE only, sometimes FE and BE. Confirm the name against `src/dev-tools/feature-toggles.js`: **if it is not registered there, the FE side of this release is already done or was never gated**, and that is worth saying out loud before anybody writes code.
   4. **FE Tasks**
   5. **Help**: specific directives the dev needs you to apply on this ticket
   6. **Related Tickets**
   7. **Related Files**

   Pre-fill what you extracted from the ticket. Where something is missing, leave a marked gap `[fill in: ...]`. Ask the dev to complete each gap.

8. **Generate the Technical Plan + Tasks and SHOW them, without writing anything yet.** Based on the full spec, build them and show them complete in the chat.

   Open the Technical Plan with the **strategy**: the design decision and the approach, in plain words (which existing piece you reuse, what you add and why, the feature-toggle approach, the state approach). Then a small code-block diagram of what gets **added / modified / removed**. The point is that the dev approves the STRATEGY, not only the task list. A spec that reads fine can still hide a bad strategy, and that is what has to be caught here, before any code.

   ```markdown
   ## Technical Plan

   **Strategy:** [the design decision and the approach, in plain words]

   [code-block diagram: what is added / modified / removed]

   - [components to create or modify]
   - [hooks needed]
   - [types to define]
   - [state approach: Zustand / TanStack Query / local]
   - [APIs or endpoints involved]
   - [key technical decisions]

   ## Tasks

   - [ ] Task 1: ...
   - [ ] Task 2: ...
   - [ ] Task 3: ...
   ```

   The Technical Plan is the strategy, the diagram, and 4-6 concrete bullets. The Tasks are the executable breakdown in order, each one a unit that `/implement` can run and mark done.

   **If any `## Pending` item came up, evaluate each one now, before the dev approves.** Is it really a minor detail to resolve during or after implementation, or is it a blocker or something that changes the approach? If it is the latter, it is NOT pending: pull it into the Technical Plan or the sections as a decision and flag it. Do not let a real blocker hide in Pending past the approval.

   **Adversarial pass on the spec (fresh eyes, before the gate).** The thread that wrote the spec is the worst reviewer of it. Delegate a hostile review of the full draft (the 6 sections + Technical Plan + Tasks + Pending) to the `spec-reviewer` subagent (Task tool). Nothing is on disk yet, so paste the whole draft into the subagent's prompt, and give it the domain files confirmed in step 5 plus the dev's team, so it reads the right `domains/` and `team-conventions/` files. It comes back with blocking issues, open questions, and coverage gaps, each grounded. **Show the dev what it found before asking for approval.** The subagent never decides for the dev: an open question goes back to the dev, it does not get answered by the workflow. If the subagent is not available, run the same pass here, in this thread.

   **Do not write the spec to disk yet.** Iterate the plan with the dev until they say it is good. This gate is blocking: without their OK, the spec is not written.

9. **Draft the `## Contract` section and show it, still without writing anything.** The assumptions come out of the Technical Plan, so this happens after it and never before.

   **Follow `/contract`, steps 1 to 4. It owns the procedure, do not redefine it here.** It reads any note the other side already left on the ticket, drafts the assumptions FE is about to build against, and checks them.

   **Never ask the dev whether the ticket needs a contract.** If they already knew a decision was pending with BE, they would not have this problem. **You propose, they prune.** Show the assumptions you found, and ask what is missing, what is wrong, and what you invented. The dev knows things the spec does not.

   **The only way to end with no section is the dev saying the ticket touches no server data at all.** Styling, copy, local state. Then say it out loud, one line, and move on. **You never reach that conclusion on your own.**

   Iterate until the dev is happy with the wording. **What comes out of here is what gets posted to BE**, so it has to say exactly what they mean.

10. **Only once the dev approves the plan and the contract, write the spec** to `.claude/specs/<TICKET-KEY>.md`. The file name comes from the ticket key (the same as the branch), do not type it by hand. Include, in this order:
   - A `## Workflow` block at the very top, for step tracking:
     ```markdown
     ## Workflow
     - [x] spec
     - [ ] implement
     - [ ] pr
     - [ ] review
     - [ ] wrap
     ```
   - A `## Base branch` line with the branch this PR targets, from step 2. `/wrap` reads it to know what to diff the ticket and the domains against, and falls back to it when there is no PR yet:
     ```markdown
     ## Base branch
     feature/UDSP-855
     ```
   - A `## Domains` block with the domains confirmed in step 5, one per line, as a path relative to `.claude/domains/`. Mark a domain that does not exist yet as `(new)`. This is what `/wrap`, `spec-reviewer` and `/review-comments` load later, so it has to be right:
     ```markdown
     ## Domains
     - genetics/presets
     - genetics/traits (new)
     ```
   - The 7 context sections, in the order above. **The `## Feature Toggle` section always appears**: the toggle name plus what it gates, or `N/A`. It is never omitted. `/implement` reads it to decide whether to run the `add-feature-toggle` skill, and a toggle nobody decided on is a toggle somebody discovers at release.
   - The approved `## Technical Plan` and `## Tasks`.
   - The `## Contract` section approved in step 9, with its marker and every assumption `unconfirmed`. Skip it only if the dev said the ticket touches no server data. `/implement` builds against this section, `/qa-scenarios` turns its unconfirmed rows into scenarios, and `/wrap` audits them.
   - A `## Pending` section with the guide text `[details to resolve during or after implementation, that do not affect the plan and are not blockers]`. Fill it with the items that came up (already evaluated in step 8), or leave only the guide text if there are none. Use checklist items (`- [ ]`) so they can be marked resolved later.
   - **Depending on the ticket type:**
     - **bug:** also add the sections `## Issue` (what fails, how to reproduce) and `## Technical explanation` (the root cause).
     - **spike:** its deliverable is a document, a POC, or both. Ask two **blocking questions** and record the answers in the spec, because `/implement` and `/wrap` read them: (1) is there a document, and if so, do you write it, does the workflow write it, or is it for later? (2) is there a POC, and is it throwaway or could it ship? A POC is code and it ends in a PR, so the ticket goes through `/pr`. A throwaway PR often never merges. A POC that ships is production code and gets the full bar. Without a POC the ticket skips `/pr` and `/review-comments`.
       - If there is a document, create a folder `.claude/specs/<TICKET-KEY>/` only for it (fixed naming: `confluence-EN.md`, and `confluence-ES.md` if the dev drafts in Spanish). Those files are drafts and never get committed. The spec itself always stays at `.claude/specs/<TICKET-KEY>.md`, it does not move.
     - **story, tech debt or improvement:** the normal spec is enough, no extra sections.
     - **release:** the code already exists and works. The job is to delete the toggle that gates it, and the risk is not writing a bug, it is **leaving something behind or taking something that was not yours**. Add `## Release TODOs`, built by grepping the codebase **before** the dev approves, never from memory:

       ```
       grep -rn "TODO (<KEY>" src/          the release's own key, e.g. TODO (UDSP-810
       grep -rn "<toggleName>" src/         everything the toggle still touches
       ```

       Split what you find into two lists, and **both of them go in the spec**:

       | List | What it is | What happens to it |
       | --- | --- | --- |
       | **Tagged with this release's key** | `TODO (UDSP-810): Remove this for the release.` The feature left them on purpose, for today | **Do what each one says** |
       | **Every other TODO you found on the way** | refactors and relocations somebody noticed in passing. No release tag | **Leave them. All of them.** |

       **Write the second list down even though nothing happens to it.** That is the point: it is the record that they were seen and deliberately left, so nobody deletes them later out of tidiness, and nobody re-discovers them and wonders. In the UDSP-810 release the PR carried 6 untagged relocation TODOs and every one of them was correctly left.

       **A tag is the whole difference between a TODO that is this ticket's work and one that is not.** If a TODO looks release-ish but carries no key, it is not yours: show it to the dev and let them say so, do not act on it.

       Also record **which sides remove the toggle** (FE only, or FE and BE), from the Feature Toggle section.

11. **Post the contract note to BE. Follow `/contract`, steps 6 and 7.** The drafting already happened in step 9, so here you only publish what the dev approved, word for word. Skip this if there is no `## Contract` section.

    **The note goes out now, not at the PR.** The decision gets taken when the ticket is picked up. By the time the code exists, one side already chose alone, and that is the hole this closes.

    Claude Code prompts before the Jira write. Show the exact comment first.

12. **Explain (tutor mode)** what you understood about the ticket and what you would do to solve it, grounded.

13. **Hand off to `/implement`, do not start coding here.** Tell the dev plainly: the spec is written, and to implement they have to run `/implement` themselves (they type it, now or in a new session tomorrow). Answering "yes, let's implement" in the chat does NOT move to the next step and does NOT load the `/implement` rules (the convention gate, the self-review, the pre-push checks). Only running the command does. The plan already lives in the spec, so `/implement` starts from there without re-deriving anything.
