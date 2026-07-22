---
description: Show the ticket workflow guide (how the flow works, commands, multi-day)
allowed-tools:
  - Read
---

# Command: /guide

Show the dev this cheatsheet of the Jira ticket workflow. Nothing runs on its own: the dev types each command, one per step.

```
The flow, one command per step:

  /ticket <KEY>     build the spec with the dev (Background, Goal, Feature Toggle,
                    FE Tasks, Technical Plan, Contract). Nothing is coded here.
  /implement        code it, run the base checks, produce the FE Verification
  /pr               write the PR description, publish the QA scenarios and the
                    FE Verification to the Jira ticket (QA does not read PRs)
  /review-comments  apply the PR review, regenerate the scenarios if code changed
  /wrap             close it, consolidate the domain rules, audit the handoff

On demand, anytime:

  /status           where the ticket is in the pipeline
  /catchup          recover the real state after a reset or a new session
  /qa-scenarios     write or refresh the ticket's QA scenarios
  /contract         the assumptions FE builds against, posted to BE
  /config           set your team and your chat language
  /draft-ticket · /future-ticket   park and shape out-of-scope findings
```

The full story (what it is, how it works, how to adapt it) is in the plugin repo's `docs/`: `workflow-manual.md` (onboarding), `workflow-how-it-works.md` (the machinery), `qa-handoff.md` (what FE hands to QA).

If the dev asks something specific after showing it, answer from this cheatsheet.
