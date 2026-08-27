---
description: Implement the current ticket following the approved spec and the CLAUDE.md standards
allowed-tools:
  - Read
  - Edit
  - Write
  - Glob
  - Grep
  - Bash(git branch *)
  - Bash(git diff *)
  - Bash(npm run test:codex *)
  - Bash(npm run fmt)
  - Bash(npm run type-check)
  - Task
---

# Command: /implement

Implement the current ticket from the spec already built.

Communicate in the dev's chat language (`my-config.md`). Most important: talk simple, clear, short, and direct, with plain examples and a diagram when it helps. No makeup, no buzzwords, no drama, never a wall of text, but not telegraphic. Also be critical: challenge the dev, never agree just to please, verify claims against the code. Apply this, do not just acknowledge it.

**Lens for this step:** careful builder. Grep conventions, smallest change, no drive-by refactors, self-review the diff. Auto-adjust by the ticket type: bug → minimal surgical fix, do not touch neighbors; spike → prototype to learn, mark what is throwaway; story or new feature → build clean with the codebase convention; improvement → incremental, watch for regressions; tech debt → refactor behind a test net, behavior unchanged; release → graduation engineer, you are deleting a toggle, not writing a feature, and the only two ways to fail are leaving a trace of the flag behind or touching something that was not tagged for you.

## Steps

1. **Branch check (before anything else).** Run `git branch --show-current`. If it does not look like a ticket branch, say so and **do not continue** until the correct branch is confirmed.

2. **Read the spec.** Read the spec at `.claude/specs/<branch>.md`. If it does not exist, **stop**: either you are on the wrong branch, or `/ticket` has not been run. Say so and do not implement without a spec.

   **If it has a `## Contract` section, that is what you build against.** Those assumptions were posted to BE and BE may have corrected them. Never invent a payload shape, a toggle behavior or a null-handling rule that contradicts a row in there. If the code needs something the contract does not name, **that is a new assumption**: say so, and tell the dev to run `/contract` so it reaches BE instead of living in your head.
   - If the spec has a `## Workflow` block, mark the `implement` step in progress there: `- [ ] implement` to `- [~] implement`. Touch **only** that step, not the others.
   - Read the `## Pending` section too. If it has open items (`- [ ]`), list them before starting and keep them in view. They must be resolved before the ticket closes.

3. **Feature Toggle.** Read the spec's `## Feature Toggle` section. `/ticket` already took this decision with the dev, so **do not re-open it and do not ask for the name again.**

   - **If it says `N/A`:** skip this step entirely.
   - **If it names a toggle:** do this **before writing any feature code**, so the code is gated from its first line instead of being retrofitted at the end.

     1. **Check whether the toggle already exists** in `src/dev-tools/feature-toggles.js`. An initiative's toggle is normally registered already, and its child tickets share it.
        - **Already there:** do **not** register it again. Follow the `add-feature-toggle` skill from its Step 2 on: wire `useFeatureFlag`, propagate the boolean into the helpers, gate the new properties, type the new fields optional.
        - **Not there:** invoke the `add-feature-toggle` skill in full, from its Step 1. The name is in the spec, pass it straight through.
     2. **Leave the release TODOs.** The convention is in `team-conventions/<team>.md`: tag them with the initiative's or the story's key and say what the release needs.

        ```
        // TODO (UDSP-855): Remove this for the release.
        ```

        **That tag is the only thing that makes the release find them.** A TODO without it is read as an unrelated improvement and gets left behind on purpose.
        - **One short TODO per gated block**, not one per line.
        - **Never on the `useFeatureFlag` const.** The const is not what the release removes, the guards are.
     3. Confirm the skill's checklist before moving on.

4. **If the ticket is a release, this step IS the implementation.** The spec says so, `/ticket` asked. The code already exists and works: the job is to delete the toggle that gates it, so the feature is on forever.

   **`remove-feature-toggle` does most of it, and the spec's `## Feature Toggle` section names which toggle.** The skill removes the flag from `feature-toggles.js`, unwraps every guard bottom-up, promotes the optional types, deletes the toggle-off test cases, cleans the translation keys that only lived in the off branch, and runs the specs. Follow it and confirm its checklist.

   **Then do the part the skill does not do, and this is the whole reason this step exists.** Read `team-conventions/<team>.md`: the skill **never looks at the release's TODO comments**. The spec's `## Release TODOs` section has them, split in two lists, and they are treated in opposite ways:

   - **Tagged with this release's key** (`TODO (UDSP-810): ...`): do what each one says, then delete the comment. Re-grep at the end: `grep -rn "TODO (<KEY>" src/` must come back empty.
   - **Every other TODO:** **leave them. Do not touch one.** They are somebody's future ticket, not yours. Deleting them "while you are in there" is the mistake this list exists to prevent.

   **If you find a tagged TODO the spec did not list, stop and tell the dev.** It means the grep in `/ticket` missed it, and a missed release TODO ships a half-graduated feature.

   **Last, prove the toggle is gone:** `grep -rn "<toggleName>" src/` must return nothing. The skill checks its own work, but a reference in a file it never opened is exactly what this catches. **A toggle is either there or it is not**, and a leftover reference to a flag that no longer exists in `APP_CONFIG` reads as `undefined`, which is falsy, which silently turns the feature back off for everybody.

5. **Review the Task checklist.** If the spec has a `## Tasks` section:
   - Show the pending tasks (`- [ ]`) before starting.
   - Run them one at a time, in order. After completing each task, edit the spec and mark `- [ ]` to `- [x]`.
   - If there is no `## Tasks` section (older spec format), implement the full FE Tasks scope as before.
   - When **all** tasks are `- [x]`, also mark the `implement` step done in the `## Workflow` block: `- [~] implement` to `- [x] implement`.

6. **If the ticket is a spike, its deliverable is a document, a POC, or both.** The spec says which, `/ticket` asked. Neither one is production code.

   **The document.** It is not a byproduct of the spike, it **is** the implementation.
   - Write it to `.claude/specs/<TICKET-KEY>/confluence-EN.md`. The dev may also want a `confluence-ES.md` to draft in, which is a working copy of the same document.
   - **Say it once, plainly: these files never get committed.** They are drafts. The document's real home is the Confluence page, and a copy in the repo goes stale the day someone edits the page. The spec is what stays, and it carries the link to the page.
   - **The page has to be published before the ticket closes.** Before you report this step done, ask the dev whether they created and published it, and ask for the link. Put the link in the spec. If it is not published, say the ticket is not done. `/wrap` asks again, but a spike can sit for days between the two, so it gets caught here first.

   **The POC.** It is code and it ends in a PR. **Ask the dev which of the two it is, do not assume.**
   - **Throwaway, the usual case.** The PR is there to be read, and it often never merges to master. Build only what answers the spike's question and do not let it grow past that. Say which parts are throwaway. It is still code a human reads, so keep it honest: no fake data passed off as real, no test that asserts nothing.
   - **It ships, which does happen.** Sometimes the POC turns out to solve the problem and merges. Then it is production code and it gets the full bar of the **Implement** step, tests included. **The moment it crosses over, say so out loud.** A throwaway must never drift into master by inertia.

   **Where the ticket goes next.**
   - **With a POC:** the dev opens the PR and runs `/pr`, same as any ticket. If it is throwaway, say in the chat that the PR may never merge, and that is fine.
   - **Without a POC:** there is no diff to review, so it goes straight to `/wrap`. In the `## Workflow` block, mark both `pr` and `review` as skipped (`- [-] pr`, `- [-] review`), so the status line shows them skipped and not pending.

   For every other ticket type, continue below. A spike's POC uses the rules below too, at the bar the dev just set.

7. **Implement** following the rules in `CLAUDE.md` and the spec:
   - **Convention gate, before writing.** Before introducing any name, type, or pattern, grep how the codebase already does the equivalent (the toggle const name, an enum vs a string literal, an existing helper) and match it. Show the grep. Do not name or type from memory.
   - **Prefer `Edit` over `Write` on existing files.** `Edit` forces a match against the current file, so it catches a stale mental model. If you must use `Write`, re-read the file right before.
   - No `any`, separation of concerns, hooks/helpers where it fits.
   - Reuse what already exists in `src/helpers/` before writing new utilities.
   - Respect the directives in the spec's _Help_ section.
   - Do not invent APIs, props, or behaviors that do not exist in the code.
   - **Pending items.** Resolve the `## Pending` items that can be resolved during implementation and mark them `- [x]`. If any Pending item (an existing one or one that surfaces now) turns out to be a blocker or to change the approach, stop and tell the dev, it is not a detail.

8. **Self-review, tests, and pre-push gates, before reporting done.**
   - Run `git diff` and re-read each touched hunk against the current file. Verify the change matches the real code, not your memory. Fix any drift you find. **Skip config and secret files: `.npmrc`, `.envrc`, and any `.env*` file (`.env`, `.env.local`, ...). Never read, review, or ask about them, even if they show up in the diff.**
   - **Adversarial pass (fresh eyes, optional):** delegate a hostile review of the diff to the `diff-reviewer` subagent (Task tool), so a clean context red-teams your work. Address the blocking findings it returns. If the subagent is not available, skip it, the self-review above already ran.
   - Review and update the tests related to the changes. Run only the specific spec:
     `npm run test:codex -- path/to/spec.tsx`
     Never `npm test` or `npm run lint` (timeouts, see `docs/ai/command-policy.md`).
   - **Run the same checks the pre-push hook runs** so the dev's push never fails on them. Today that is `npm run fmt` and `npm run type-check` (the hook runs `type-check` then `fmt:check`). Do not hardcode a tool: if the repo swaps these later, run whatever the pre-push hook checks. If `fmt` rewrites files it is only spacing, that is fine. Fix any type error before reporting done.
   - Do not report the task as done until the diff is clean, the specific tests pass, and `fmt` + `type-check` are green.

9. **Produce the FE Verification declaration.** A neutral summary of what FE actually checked, for QA. It rides in the same Jira comment as the QA scenarios, and `/pr` publishes it. Write it into the spec as a `## FE Verification` section. **`qa-scenarios.md` owns the exact format and states, follow it.**

   - **Build the coverage table, one row per QA scenario the ticket has** (the same IDs `qa-suggester` produced). Give each a state:
     - ➕ **New** if a test this ticket added or changed asserts the scenario. Name its spec file, verbatim.
     - 🛡️ **Existing** if there is no new test but a named pre-existing test already asserts it. Open it, quote its file verbatim, never assume coverage from a file merely existing.
     - 👀 **Manual** if no test asserts it (visual, UX, real data, cross-browser). In FE this is most rows, and it is the honest picture, not a defect.

     The `Status` column: `✅ Passed` for a scenario whose covering test passed in the base run above, `Pending QA` for Manual (QA verifies it, it is not a failure, so never a bare dash). **When unsure, the scenario is 👀 Manual, never a hopeful ➕. Under-claiming is safe, over-claiming destroys QA trust.**
   - **The gates line, one line:** type-check, lints and the affected Vitest specs green from the base run. Once the PR exists, `/review-comments` can cite the CI run instead.
   - **Two footprint lists, below the table.** "Tests that ran (green)": the specs that ran, one per line. "Source files this PR changed": the changed files, one per line, flagged `(no spec)` where a changed file has no test. This bounds "no regression" to the changed code and shows what is not covered. Never enumerate the whole suite.
   - **The prose tail is only Material gaps and Suggested for QA.** Material gaps: the caveat the table cannot hold (a browser not run, prod-sized data, a staging data quirk), only this ticket, never boilerplate. Suggested for QA: what only they can confirm, hints not tests. **Never narrate the table row by row in prose:** the table is the map, the prose is only what a cell cannot hold.
   - **The verdict line is a neutral coverage summary:** "FE automated X of N scenarios, M by existing tests, K for QA". Never "safe to approve", the sign-off is QA's.
   - **Extra tools: propose, do not auto-run.** The base is enough for most tickets. Suggest an extra ONLY when the change carries a risk the base does not exercise, in one line for the dev to approve:

     | If the change... | propose |
     | --- | --- |
     | touches how the UI handles API responses | MSW (states via a test) |
     | touches real wiring / integration / a toggle with a request risk | Playwright Test |
     | depends on real browser behavior | Vitest Browser Mode |
     | has a performance risk | Lighthouse CI |
     | is a runtime bug (console, duplicate request) | Chrome DevTools MCP |
     | only reproduces by exploring | Playwright MCP |
     | pure logic with a clear invariant (rare) | fast-check |
     | critical logic with suspicious tests (rare) | StrykerJS |

     Before running any extra, answer: what concrete risk is left, why the base does not cover it, does this tool exercise it, is the cost proportional. **No clear answer, do not run it.** What an extra covers turns a scenario's row into ➕ (or a finding in the prose for the exploratory MCPs). **The two MCPs are exploration/inspection, never written as a passed test.**
   - **Rules that keep it honest:** lead with `> FE verification only. Not QA sign-off.` · **never mark a scenario covered without a real named test, name the spec files verbatim, and never claim a green you did not see** · show the dev the block before it is published.
   - **Validity:** if code changes after this (a manual edit, a rebase), the block is stale, regenerate before `/pr` or `/wrap`. Inside the commands it is automatic.

10. **Tech debt, on request.** If during implementation something cannot be solved well right now (workaround, limitation, scope that shrank), **tell the dev in the chat** and ask whether to park it. Only if they ask, park it by following `/future-ticket`, which owns the format, the ID, and the TODO comment. Do not record it on your own.

11. **Note domain rules and team conventions.** If a product rule comes up, note which domain it belongs to (`.claude/domains/<product>/<domain>.md`, the ones the spec declares) so `/wrap` can consolidate it as new or as a replacement. If a team process convention comes up (how the team does bugs, releases, TODOs), note it for `.claude/team-conventions/<team>.md`. Domains are about the product, team conventions are about how the team works, keep them separate. **Both are written in English**, like the spec and the code comments, whatever language you are talking in.

12. **Pending check, then close.**
   - If `## Pending` still has open items, ask the dev whether to resolve any now. Mark resolved ones `- [x]` so they stop being reminded.
   - **Explain the ticket in plain, human language, with these three fixed sections, in order** (titles in the dev's chat language). This is the most important part of the closing, and the _how_ matters as much as the sections:
     - Talk like a person, not a tech doc. Simple from the very first sentence: do NOT go fancy and then apologize and translate to human, do it human from the start. If you never talked fancy, there is nothing to apologize for.
     - Low-level and concrete, never abstract: name things you can see ("the screen", "the trait list", "the names", "a switch on/off"), never architecture concepts or pattern names. Banned words: "canonical", "vocabulary", "layer", "entry point", "scaffolding", "byte-identical", "propagate", "gated".
     - Translate every technical term into everyday words (toggle = a switch on/off). One idea per short sentence. Real inline examples always (`"BC" → "BWC"`).
     - Assume the dev does NOT have the ticket in their head (they did not solve it, the assistant did): it is onboarding from zero, not a summary for experts. Test: would someone who never touched the code, just waking up, get it? If a sentence needs re-reading, it is wrong.

     The three sections:
     1. **What the ticket asked** — which screen or feature, and 1-2 points of what it wanted, with the key detail (e.g. "this only happens with the toggle on; off, nothing changes").
     2. **What you did** — numbered points, one per real change, what and why, short.
     3. **The files (N)** — one bullet per touched file, a plain one-line description of each.

     Close by offering to go deeper, simply: "if you want, I explain any point further, but simple."
   - **Then, SEPARATELY (never mixed into the human explanation), the hard facts:** tests run, gates green, the `## FE Verification` block, the step you are on now (implement done), and the exact next command. Answering in the chat does not advance, they run the command.
     - **If the ticket produced code** (including a spike's POC): the dev creates the PR in GitHub and then runs `/pr`.
     - **If it produced no code** (a spike whose only deliverable is the document): there is nothing to review, so it goes straight to `/wrap`. Do not send them to `/pr`.
