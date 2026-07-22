---
description: Park an out-of-scope finding (tech debt, improvement, bug) in your future-tickets list
argument-hint: <what you found, in your own words>
allowed-tools:
  - Read
  - Write
  - Edit
  - Glob
  - Grep
  - Bash(git branch *)
---

# Command: /future-ticket

Park a finding that deserves its own Jira but does not belong to the ticket you are on. The argument is the finding, in the dev's own words: `$ARGUMENTS`.

Communicate in the dev's chat language (`my-config.md`). Most important: talk simple, clear, short, and direct, with plain examples and a diagram when it helps. No makeup, no buzzwords, no drama, never a wall of text, but not telegraphic. Also be critical: challenge the dev, never agree just to please, verify claims against the code. Apply this, do not just acknowledge it.

**Key principle:** `.claude/future-tickets.md` is **the dev's own file, git-ignored, a buffer of days**. It is not the team's backlog: a file in the repo lives on one branch, so nobody else sees the row until the PR merges, which is exactly when it stops being useful. The row's real destination is Jira, and the dev is the one who creates it. **Never create the Jira ticket yourself.**

## Steps

1. **Resolve the origin ticket.** Run `git branch --show-current` and look for `.claude/specs/<branch>.md`. The key of that spec is the _Origin_: where the dev was standing when they found it. If there is no spec (they are on `master`, or `/ticket` never ran), leave _Origin_ empty and carry on. It never blocks.

2. **Make sure the list exists.** If `.claude/future-tickets.md` is missing, create it with the header below, then add the row. Do not announce the creation as an event, just do it.

   ```markdown
   # Future tickets (parking)

   Out-of-scope findings (improvements, bugs, tech debt) that deserve their own Jira. Yours, git-ignored. A buffer, not the team's backlog.

   - **Status** starts at `Create ticket`. Once the Jira exists, set it to `Ticket created: <KEY>`.
   - To draft the title and description in English: `/draft-ticket <ID>`.

   | ID | Item | Type | Area | Origin | Status |
   | --- | --- | --- | --- | --- | --- |
   ```

3. **Fill the row yourself, do not interview the dev.** Take the next free ID (`FT-<n+1>`, reading the highest one in the table). **The row is written in English**, whatever language the dev spoke it in: it becomes a Jira ticket, and Jira is in English. Never ask. Infer:
   - **Item:** the finding, rewritten concrete and specific. Name the real files, helpers and components, verified against the code, not guessed.
   - **Type:** `Tech Debt`, `Improvement`, or `Bug`.
   - **Area:** the module and the piece of behavior, e.g. `Genetics / Presets`. The dev's team resolves the module (the dev's team, from `my-config.md`).
   - **Origin:** from step 1.
   - **Status:** `Create ticket`.

4. **Show the row and say exactly what the dev can correct:** the text, the Type, the Area, the Origin. Then ask the two questions of step 5 in the same message. One round trip, not four.

5. **Offer the TODO comment.** Ask whether to leave a `TODO` in the code and where.
   - **Untagged by default:** `// TODO: centralize DEFAULT_PRESET across the 3 preset dropdowns`.
   - **A tag says the finding belongs to that ticket or initiative.** Most parked findings are drive-by: the dev tripped over them while doing something else. Those get no tag. Only tag it (`TODO (UDSP-XXX/GT-XXXX): ...`) if the dev says it does belong to that work. Read `team-conventions/<team>.md`, the team has its own rule for what a tagged TODO means.
   - **Never write the parking ID into the code.** `TODO (FT-4)` points at a git-ignored file nobody else has. Same rule as the spec: the workflow's private artifacts never get referenced from `src/`.
   - Comments always in English.

6. **Write it.** Append the row. If a TODO was left, name its file path at the end of the _Item_ cell, so `/draft-ticket` can find it later.

7. **Close.** Say the row is parked and that `/draft-ticket <ID>` turns it into a Jira when they want it. Nothing else. Do not offer to create the ticket.
