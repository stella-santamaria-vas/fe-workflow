---
description: Draft the title and description in English of an item parked in future-tickets
argument-hint: <item ID, e.g. FT-3>
allowed-tools:
  - Read
  - Edit
  - Write
  - Glob
  - Grep
  - Bash(git branch *)
  - mcp__atlassian__getJiraIssue
---

# Command: /draft-ticket

Draft the Jira of an item parked in `.claude/future-tickets.md`. The argument is the ID: `$ARGUMENTS` (e.g. `FT-3`).

Communicate in the dev's chat language (`my-config.md`). Most important: talk simple, clear, short, and direct, with plain examples and a diagram when it helps. No makeup, no buzzwords, no drama, never a wall of text, but not telegraphic. Also be critical: challenge the dev, never agree just to please, verify claims against the code. Apply this, do not just acknowledge it.

**Key principle:** the draft never becomes a file in this repo. It lives in the chat while you shape it, and then it lives in Jira. `future-tickets.md` holds the table only. **The dev owns Jira. You read it, they write it.** That is a rule, not a limitation: even if the Atlassian MCP is authorized for write, you hand over the text and the dev pastes it.

## Steps

1. **First: review where the item came from.** Identify the row by its ID in `.claude/future-tickets.md`. Look at its _Origin_ column (the source ticket key), read that ticket's spec in `.claude/specs/` and the related context. If the row names a TODO comment, read it in the code. If needed and useful, fetch the source ticket from Jira (use the cloudId `8b36e6f8-92db-4fb0-ac8c-ab4122e50083`). This is to have real info, not invented.

   **The Origin is where the dev was standing, not what the finding belongs to.** Most parked findings are drive-by. Use that spec for context, never assume the item is part of that ticket's work.

2. **Read the team's conventions** in `.claude/team-conventions/<team>.md` (the dev's team comes from `my-config.md`). A team has rules about how its tickets get created, and the draft has to respect them. Today Genetics has one: every bug goes under the generic epic `UDSP-528`. Do not hardcode that rule here, read the file, because it grows.

3. **Draft it in the chat.** No file, anywhere:
   - A short first line with the **Title** of the ticket in English. **Not as an H1 heading**, Jira treats the title as a separate field, not as part of the body.
   - Then only three sections, **nothing else**, each with an **H1 heading**:
     - `# Background`
     - `# Goal`
     - `# FE Tasks`

   Where info is missing, leave a gap `[complete: ...]` and ask the dev to fill it (same collaborative style as `/ticket`).

4. **Mandatory style:** very high-level, concrete, and grounded. **No filler, no abstraction.** It has to actually be usable to paste into Jira. All in English.

5. **Iterate with the dev** until they say it is good.

   **If it takes more than one round, stop iterating in the chat.** The chat is not durable and a compaction eats the draft. Ask the dev to create the Jira now, even half-baked, and paste in what you have. From then on the Jira ticket is the file: read it back with `getJiraIssue`, propose the next version, they paste it.

6. **Hand off to Jira.** Once the draft is approved:
   - Ask the dev to **create the ticket in Jira themselves** and pass you the created key (e.g. `GT-1234`). Remind them of whatever the team's conventions demand at creation time, e.g. the parent epic for a bug.
   - **Hand them the text to paste.** Never write it into Jira yourself, and never claim you loaded it.
   - Update the item's row in `future-tickets.md`: set Status to `Ticket created: <KEY>`.

7. **That is the end.** There is nothing to clean up. The source of truth is the Jira ticket.
