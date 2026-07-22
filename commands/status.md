---
description: Show which workflow step the current ticket is on (spec, implement, pr, review, wrap)
argument-hint: '[<TICKET-KEY>] (default: current branch)'
allowed-tools:
  - Read
  - Glob
  - Bash(git branch *)
  - Bash(gh pr view *)
---

# Command: /status

On-demand recap of where the ticket is in the workflow. It does not touch anything, only reads and shows.

Communicate in the dev's chat language (`my-config.md`). Most important: talk simple, clear, short, and direct, with plain examples and a diagram when it helps. No makeup, no buzzwords, no drama, never a wall of text, but not telegraphic. Also be critical: challenge the dev, never agree just to please, verify claims against the code. Apply this, do not just acknowledge it.

## Steps

1. **Identify the ticket.** Run `git branch --show-current`. Take the key from `$ARGUMENTS` or, if empty, from the current branch. Look for the spec at `.claude/specs/<branch>.md`.
   - If there is no spec, say it clearly: `/ticket` has not been run for this branch yet, there is nothing to show.

2. **Read the spec's `## Workflow` block.** It is 5 steps with their state:
   - `- [x] step` is done.
   - `- [~] step` is in progress.
   - `- [ ] step` is pending.

3. **Read the sub-progress of the `implement` step.** If `implement` is in progress or done, count the `## Tasks`: how many are `- [x]` out of the total. That gives the "2/3".

4. **PR state (optional).** Only if the `pr`, `review`, or `wrap` steps already started, look at `gh pr view --json state,isDraft,reviewDecision` to add the real PR state. If it fails or there is no PR, continue without it, it is not blocking.

5. **Show the pipeline** in one line, with the 5 steps and their visual state. Example:

   ```
   spec ✓  →  implement ◉ 2/3  →  pr ◌  →  review ◌  →  wrap ◌
   ```

   - `✓` for done, `◉` (highlighted) for the one in progress, `◌` (dimmed) for the pending ones.
   - Below it, a line with the suggested next step: "You are on implement, 1 task left. When you finish, run `/pr`."

6. **If the record does not match reality** (e.g. the block says `implement` in progress but you already did the PR by hand), flag it and remind that the spec's `## Workflow` block is hand-edited: change the `[ ]`/`[~]`/`[x]` of the step that applies. The commands touch only their own step, so going back does not overwrite the steps already done.
