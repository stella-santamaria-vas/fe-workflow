---
description: Boot loader. Recover the real working state (git + spec) after a reset or new session, before doing any new work
argument-hint: '[<TICKET-KEY>] (default: current branch)'
allowed-tools:
  - Read
  - Glob
  - Grep
  - Bash(git branch *)
  - Bash(git status *)
  - Bash(git diff *)
  - Bash(git log *)
  - Bash(gh pr view *)
---

# Command: /catchup

Boot loader for a fresh session or after a context reset or compaction. It recovers where things were left and the code in flight from the ground truth, before generating anything. It only reads, it does not change anything.

The point: recover the state from git and the spec, do not assume it from memory. If a memory or the spec disagrees with the actual code, the code wins.

Communicate in the dev's chat language (`my-config.md`). Most important: talk simple, clear, short, and direct, with plain examples and a diagram when it helps. No makeup, no buzzwords, no drama, never a wall of text, but not telegraphic. Also be critical: challenge the dev, never agree just to please, verify claims against the code. Apply this, do not just acknowledge it.

**Lens for this step:** forensic investigator. Reconstruct ground truth from git and the spec, the code wins over memory, flag drift.

## Steps

1. **Code state first, ground truth is git.** Run:
   - `git branch --show-current` for the branch.
   - `git status --short` for uncommitted and modified files, the code in flight.
   - `git diff --stat` for the size of the pending change.
   - `git log --oneline -5` for what recently landed.

   **Ignore config and secret files entirely: `.npmrc`, `.envrc`, and any `.env*` file (`.env`, `.env.local`, `.env.production`, ...).** They are never code in flight. Do not list them, do not reconcile them, do not read their contents, and never ask the dev about them, no matter why they show up as uncommitted.

   If the branch does not look like a ticket branch, say so and stop until it is confirmed.

2. **Read the spec.** Open `.claude/specs/<branch>.md` (key from `$ARGUMENTS` or the current branch). If there is none, say it clearly: `/ticket` has not been run for this branch, there is no recorded state, so recover only from git. If it exists, read the top summary if present, the `## Workflow` block, the `## Tasks`, and the `## Pending`.

3. **Reconcile spec against code, the code wins.** Cross-check the spec with what git shows:
   - Files in `git status` and `git diff` against the tasks the spec marks in progress or done.
   - If the spec says a task is `- [ ]` but the code already has it, or the reverse, flag the drift and trust the code. Do not silently follow the spec.

4. **Surface relevant memory.** From the already-loaded `MEMORY.md`, pull anything tied to this branch, ticket, or module. Treat every memory as a hint to verify against the code, not as fact.

5. **Report and wait, tutor style, a few lines:**
   - Branch and workflow step, reuse the `/status` framing (which of spec, implement, pr, review, wrap, and task progress like 2/3).
   - What is uncommitted, the code in flight.
   - Any open `## Pending` items (`- [ ]`), so they are not forgotten.
   - The immediate next step.
   - Any drift found in step 3.

   Then stop and wait for the go. Do not start new work from `/catchup`.
