---
description: Review the PR comments on the current branch (teammates and bots like Copilot), evaluate each one and apply those that fit
argument-hint: '[PR# or URL] (optional; default: PR of the current branch)'
allowed-tools:
  - Read
  - Edit
  - Grep
  - Glob
  - Bash(git branch *)
  - Bash(git diff *)
  - Bash(git rev-parse *)
  - Bash(gh pr view *)
  - Bash(gh api *)
  - Bash(npm run test:codex *)
  - Bash(npm run fmt)
  - Bash(npm run type-check)
  - Task
  - mcp__atlassian__addCommentToJiraIssue
---

# Command: /review-comments

Review the PR comments. Optional argument: `$ARGUMENTS` (number or URL). If empty, the PR of the current branch is used. Meant to run with the PR in **Ready for Review**.

Communicate in the dev's chat language (`my-config.md`). Most important: talk simple, clear, short, and direct, with plain examples and a diagram when it helps. No makeup, no buzzwords, no drama, never a wall of text, but not telegraphic. Also be critical: challenge the dev, never agree just to please, verify claims against the code. Apply this, do not just acknowledge it.

**Lens for this step:** fair adversarial reviewer. Judge each comment on its merit, apply what is right, push back on what is not.

**Hard limit:** `gh`/API for **reading** only. **NEVER** post, reply, or resolve comments on GitHub. When a reply is needed, **give the text to the dev** and they send it. Do not commit or push either.

**One carve-out, and only one:** step 6 rewrites the ticket's **QA scenarios comment on Jira**. That is the delivery to QA, not a reply to anyone on GitHub. Everything else above still holds.

**Ignore config and secret files: `.npmrc`, `.envrc`, and any `.env*` file (`.env`, `.env.local`, ...).** Never read them or act on a comment about them, even if they appear in the diff.

**The spec is the contract, and this is the only step where input comes from outside.** A teammate or a review bot can propose something that contradicts the spec or a domain rule. That is not a fix, that is a change to the contract, and only the dev decides it. So before judging any comment, read `.claude/specs/<TICKET-KEY>.md` in full, then read the domain files listed in its `## Domains` block (`.claude/domains/<product>/<domain>.md`). **A comment that contradicts either is never applied on your own.**

## Steps

1. **Resolve the PR + branch check.**
   - No argument: use the PR of the current branch, `gh pr view` resolves it. Confirm you are on a ticket branch with an open PR.
   - Explicit argument: check that the PR's branch matches your current branch. If they do not match, say so and **do not apply changes** until confirmed.
   - If there is a spec at `.claude/specs/<branch>.md` with a `## Workflow` block, mark the `review` step in progress there: `- [ ] review` to `- [~] review`. Touch **only** that step.
   - If the spec has a `## Pending` section with open items (`- [ ]`), remind them before starting.

2. **Check the PR state.** Look at `gh pr view --json isDraft,state`.
   - If it is in **draft**: say so and ask whether to continue anyway or wait for Ready for Review.
   - If it is **Ready for Review**: continue.

3. **Fetch all the comments.** Use `gh pr view --comments` and `gh api` (`.../pulls/{n}/comments` for inline, `.../pulls/{n}/reviews` for reviews). Identify the author of each one. **Include Copilot and other review bots too, not just teammates.** Copilot's usually come as comments from a bot-type reviewer and sometimes carry a ` ```suggestion ` block with the change already written.

4. **Before touching any file, analyze and explain ALL the comments.** For each one:
   - What it says and what it means in concrete terms.
   - Whether it applies to the current diff or is outdated.
   - **Whether it contradicts the spec or a domain rule.** Name the section or the rule it collides with. This check comes before judging the comment on its technical merit: a comment can be technically right and still be asking you to break the contract.
   - Whether it is valid, nice-to-have, or to discard, and why.
   - What you will do: apply, ignore, or ask the dev.
   - If the comment carries a ` ```suggestion ` block, it is a diff already written. **It goes through the same checks as any other comment, it is not applied blind.** Verify that the change is correct, that it applies to the current diff, and that it does not contradict the spec or a domain rule. Only then apply it as-is. Otherwise discard it and say why. A suggestion block being ready to paste says nothing about whether it should be pasted.

   **A comment that contradicts the spec or a domain rule is NEVER applied on your own, no matter who wrote it.** Stop, show the dev the collision (the comment on one side, the spec section or the domain rule on the other), and let them decide. It is a change to the contract, and the contract is theirs. If they decide the comment is right, the spec or the rule gets updated too, not silently bypassed.

   Only after explaining all of them, apply the fixes. For comments worth replying to, **draft the text for the dev to paste**, never post it yourself.

5. If you touched code, **run the affected tests** (`npm run test:codex -- path/to/spec.tsx`) **and the same checks the pre-push hook runs** so the push does not fail later (today: `npm run fmt` and `npm run type-check`). Do not hardcode a tool, run whatever the pre-push hook checks. All must be clean before you report done.

   **Adversarial pass on what you just wrote (only if you touched code).** Delegate a hostile review of the new changes to the `diff-reviewer` subagent (Task tool), telling it which comments you were addressing. Two questions: did you actually resolve each comment, or paper over it? Did you touch only what was asked, or slip in unrelated edits? Address the blocking findings. If the subagent is not available, skip it. If you touched no code, skip it.

6. **Refresh the QA scenarios, only if you touched code.** If you touched no code, skip this step and say so.

   A review comment that changes behavior makes the QA scenarios describe code that no longer exists, and **QA already has them**, because `/pr` published them. They are wrong right now, on a ticket someone may already be testing.

   **Follow `/qa-scenarios` end to end.** It regenerates them, shows the dev what changed by ID, and rewrites both places: the spec and the Jira comment.

   **Also regenerate the `## FE Verification` block.** You just re-ran the affected tests in the step above, so you have fresh results: rewrite the block following `/implement`'s FE Verification step (the per-scenario coverage table, the gates line, the change footprint and the gaps, plus any extra the change still warrants). The PR exists by now, so the gates line can cite the CI run. The old block described code that no longer exists, exactly like the scenarios. Both get republished in the same comment.

   **The Jira comment is updated, not duplicated.** The spec's marker carries its id, and the Jira-publish step passes that id back as `commentId`. QA keeps reading the same comment, and it is correct again.

   A comment that only changed naming, formatting or a type does not change what QA tests. Regenerate anyway, then tell the dev nothing moved. It costs one subagent run and it removes the doubt.

7. **Final summary**: what was applied, what was discarded, and what is left for the dev. Close the `review` step in the `## Workflow` block:
   - If there were comments to act on, mark it done: `- [~] review` to `- [x] review`.
   - If there were **no** comments to act on, mark it skipped instead: `- [~] review` to `- [-] review`. Tell the dev it was skipped, nothing to review. The status line shows it as skipped (`»`), not done.
