---
description: Generate and apply the PR description
allowed-tools:
  - Read
  - Edit
  - Glob
  - Grep
  - Bash(git rev-parse *)
  - Bash(git rev-list *)
  - Bash(git log *)
  - Bash(git diff *)
  - Bash(git branch *)
  - Bash(gh pr view *)
  - Bash(bash .github/skills/pr-generation/scripts/collect_pr_context.sh *)
  - Bash(bash .github/skills/pr-generation/scripts/write_description.sh *)
  - Bash(bash .github/skills/pr-generation/scripts/apply_description.sh *)
  - Task
  - mcp__atlassian__addCommentToJiraIssue
---

# Command: /pr

Communicate in the dev's chat language (`my-config.md`). Most important: talk simple, clear, short, and direct, with plain examples and a diagram when it helps. No makeup, no buzzwords, no drama, never a wall of text, but not telegraphic. Also be critical: challenge the dev, never agree just to please, verify claims against the code. Apply this, do not just acknowledge it.

**Lens for this step:** clear technical writer. Faithful to the spec, to the bone, no fluff.

**Branch check (before anything else):** run `git branch --show-current`. If it does not look like a ticket branch or has no commits over the base, say so and **do not continue** until the correct branch is confirmed.

**PR existence gate (blocking):** run `gh pr view <branch> --json number,state,url`. The PR must already exist and be created by the dev, this command never creates it.

- If a PR exists, continue.
- If there is no PR, say so clearly and **stop**. Do not generate the description, do not write a draft, do not create the PR. Explain the flow to the dev: they create the PR in GitHub (from GH Desktop or the web) and re-run `/pr`, no heads-up needed. When `/pr` runs with the PR already existing, you write the description directly into the PR. Make it explicit that this part you apply yourself (you do not hand over a draft for them to paste).

## Step 1: Generate the description using the repo skill

Invoke the repo skill `pr-generation` (that is the real name, see `name:` in `.github/skills/pr-generation/SKILL.md`):

```
Skill(skill="pr-generation")
```

This generates the description following `.github/skills/pr-generation/SKILL.md` and `.github/PULL_REQUEST_TEMPLATE.md`.

## Step 2: Adjust the tone

Use the spec (`.claude/specs/<branch>.md`) as the main source. If the spec has a `## Workflow` block, mark the `pr` step in progress there (`- [ ] pr` to `- [~] pr`), touching only that step. Rewrite with this criteria:

- **First line of Background:** the full Jira ticket link (the Jira base URL `https://vasdev.atlassian.net` plus `/browse/<TICKET-KEY>`), only that, before any text.
- **Background:** translate the spec's Background faithfully, in English. If the spec says it one way, the PR says it the same way.
- **Goal (subsection inside Background):** one or two sentences. The value to the user and the direct technical objective.
- **Changes done:** always in past tense. Format: `Component or element name: past-tense verb + what changed and what for`.
- **Always to the bone:** one idea per sentence. If something shows in the diff, do not repeat it.
- **Ignore config and secret files: `.npmrc`, `.envrc`, and any `.env*` file. Never describe or mention them in the PR, even if they appear in the diff.**
- **No em dashes and no semicolons.**

## Step 3: Write and apply the PR

Use a heredoc (not `echo`) to avoid problems with backticks and quotes. **Both scripts take the branch name, not the ticket key.** `apply_description.sh` compares the argument against the current branch and refuses to run when they differ, which is what stops it from overwriting another PR:

```bash
BRANCH=$(git rev-parse --abbrev-ref HEAD)

bash .github/skills/pr-generation/scripts/write_description.sh "$BRANCH" << 'EOF'
<description>
EOF

bash .github/skills/pr-generation/scripts/apply_description.sh "$BRANCH"
```

Do not appear as the author or add any mention of Claude/AI anywhere in the description.

## Step 4: Write and publish the QA scenarios

**Follow `/qa-scenarios` end to end. It owns the procedure, do not redefine it here.** It delegates to the `qa-suggester` subagent, keeps only the deliverable, checks it, and then writes it into the **two** places: the spec and a comment on the Jira ticket. The scenarios do not go in the PR description.

**The Jira comment also carries the `## FE Verification` block that `/implement` produced** (the per-scenario coverage table, the change footprint, and the gaps). `/qa-scenarios` publishes both blocks together. You do not generate it here, you publish what `/implement` left in the spec. If the spec has no `## FE Verification` yet, publish the scenarios alone.

**Go all the way through the Jira publish. QA gets the scenarios now, not later.** Do not stop early, do not ask whether the ticket is ready, do not leave the Jira comment for the dev to remember. This step is the delivery.

**Why here.** The scenarios describe the code, and the code exists now. Publishing them at the PR means they are never forgotten. Publishing this early is safe because **the Jira comment is edited in place, never duplicated:** `/review-comments` rewrites that same comment when the review changes the code, and so does `/qa-scenarios`.

**The spec is not committed by this command.** Remind the dev: `.claude/specs/<branch>.md` has to be in a commit for the PR to carry the scenarios and the spec.

Once the description is applied and the scenarios are written, mark the `pr` step done in the spec's `## Workflow` block: `- [~] pr` to `- [x] pr`.
