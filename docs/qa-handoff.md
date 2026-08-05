# The QA Handoff

At the PR, FE leaves two things for QA in **one comment on the Jira ticket**: the **Suggested QA scenarios** (what QA should test) and the **FE Verification** (what FE already checked). Both are plain text, so QA consumes them with any tool.

## What it is for

Give QA better inputs the moment the code exists, without doing QA's job or signing off. FE narrows the surface: here is what to test, here is what is already covered, here is the short list only a human can check.

## Agnostic by design

The handoff is deliberately **agnostic to any QA tool or process**. It does not assume TestRail, Xray, a spreadsheet, or a particular AI workflow. It is plain, ID-tagged text, so it adapts to whatever each QA team already uses. That matters here: the teams do not all work the same way, and a handoff coupled to one tool would fit one team and fail the rest.

**FE's output is meant to be QA's input.** FE does not run QA's process. It produces a clean, structured artifact (the QA Scenarios and the FE Verification) that QA feeds into their own tool, their own AI workflow, or their own manual pass. The stable IDs and the neutral text are what make it consumable that way, by a person or by a machine.

It is a floor QA builds on, not a ceiling that dictates how they test.

## What it does, and what it does not

| It does | It does not |
| --- | --- |
| List what QA should test about the FE that changed | Run the tests, or replace QA |
| State what FE already verified, and the gaps | Sign off on quality (that is QA's call) |
| Stay neutral text any QA tool can read | Integrate with a QA tool (TestRail, Xray, ...) |
| Live in one Jira comment, edited in place | Go in the PR description (QA does not read PRs) |
| Point at unconfirmed assumptions and neighbours | Claim coverage is complete |

## Where it belongs in the workflow

The handoff is not a step of its own. It rides on the ticket's Jira comment, and the normal steps produce, publish, and audit it:

```
  /ticket → /implement → /pr → /review-comments → /wrap
                 │         │           │              │
                 │         │           │              └─ audits both blocks (honesty)
                 │         │           └─ regenerates both if the review changed code
                 │         └─ publishes both blocks to the Jira comment
                 └─ produces the FE Verification block (it runs the tools)

  /qa-scenarios  →  owns the format, and creates or refreshes both on demand
```

## How it works

The two blocks are built from different data, written into the spec, and copied into **one** Jira comment. That comment is edited in place, never duplicated, so QA always reads the current one.

```
  spec + diff + Jira/Confluence ─────▶  ## Suggested QA scenarios  ┐
                                                                   ├─▶  one Jira comment  ─▶  QA
  tests that ran + diff + CI result ─▶  ## FE Verification         ┘     (edited in place)
```

## Where the data comes from

| Block | Built from |
| --- | --- |
| QA Scenarios | the spec (Background, Feature Toggle, the `## Contract` unconfirmed assumptions), the PR diff, and the Jira/Confluence the ticket links |
| FE Verification | the tests that actually ran, the PR diff (changed files), and the CI result (`gh pr checks`) |

## Which command does what

Created at the PR by `/pr`, updated in place by `/review-comments` and `/qa-scenarios`, audited by `/wrap`.

| Command | Role in the handoff |
| --- | --- |
| `/qa-scenarios` | **Owns the format** of both blocks. Creates or refreshes them on demand |
| `/implement` | **Produces** the FE Verification (it is the step that runs the tools) |
| `/pr` | **Publishes** both blocks to the Jira comment, following `/qa-scenarios` |
| `/review-comments` | **Regenerates** both when a review changed the code |
| `/wrap` | **Audits** both are present and honest. It never writes them |

`qa-suggester` (a subagent) writes the Gherkin. The dev approves every Jira write.

## Output 1 — Suggested QA scenarios

What QA should test about the FE that changed, in Gherkin, one stable ID per scenario, readable without opening the code. The block is headed `## Suggested QA scenarios`, with a one-line note under it that keeps it a suggestion: `> Suggested by FE. QA decides what to test.`

```gherkin
Feature: The Trait filter offers the standardized traits
  # AC1 = Traits must follow the naming and grouping defined in the ticket

  # ========== AC1 — Traits must follow the naming and grouping ==========

  @GT1234-01 @happy-path
  Scenario: The Trait filter offers the new option when the toggle is on
    Given the "newTraits" feature toggle is on
    When I open the Trait dropdown
    Then a "Stature" option is listed

  # ========== Beyond the AC — found by FE ==========

  @GT1234-06 @regression
  Scenario: The neighbouring Variables screen keeps the old trait names
```

- One ID per scenario (`@KEY-NN`), plus a category tag (`@happy-path`, `@negative`, `@edge`, `@validation`, `@permissions`, `@regression`) so QA can read it as a categorized checklist. IDs are stable, never renumbered. The ID is a plate, not a title: what a scenario is about is the `Scenario:` line.
- **Banner comments group the scenarios by the ticket's acceptance criteria**, with a final `Beyond the AC` group for what FE found on its own. That split is what tells QA which scenarios the ticket asked for and which ones are extra risk FE surfaced. A legend under `Feature:` says what each `ACn` is.
- Every `Then` is observable on screen, never "the helper returns X".

## Output 2 — FE Verification

What FE already checked, in neutral text. It maps each QA scenario to how it is covered.

```
## FE Verification
> FE verification only. Not QA sign-off.

Coverage: FE automated 6 of 15 scenarios · 0 by existing tests · 9 for QA
Gates: CI on PR #NNNN ran type-check, lints and the full Vitest suite green.

| QA scenario | Coverage  | Status     | Covered by              |
| @KEY-01     | ➕ New     | ✅ Passed  | Widget.spec.tsx          |
| @KEY-08     | 👀 Manual | Pending QA | visual, only in the app  |

Tests that ran (green):          Source files this PR changed:
- Widget.spec.tsx                - Widget.component.tsx
                                 - Widget.styled.tsx (no spec)

Material gaps (this ticket): <the caveat a table cell cannot hold>
Suggested for QA: <what only QA can confirm>
```

Coverage, one state per scenario:

| State | Meaning |
| --- | --- |
| ➕ New | a test this PR added asserts the scenario |
| 🛡️ Existing | a pre-existing named test already guards it (regression) |
| 👀 Manual | no test asserts it, QA verifies it by hand |

**Status** is a separate axis: `✅ Passed` (the covering test passed) or `Pending QA` (a manual scenario, QA's to verify). It is never a bare dash that looks like a failure. In FE most rows are `👀 Manual`, because visual and UX behavior has no automated test. That is the honest picture, not a defect.

## Why QA Scenarios are not Acceptance Criteria

They answer different questions, and one is a floor for the other.

| Acceptance Criteria | QA Scenarios |
| --- | --- |
| The product contract: what must be true for the feature | Concrete things to test about the FE that changed |
| Written by the PM/BA, live in the ticket | Written from the spec plus the diff (by `qa-suggester`) |
| Not tied to a specific code change | Tied to what this PR actually changed |
| A floor | Go past the floor |

The ACs are the **floor, not the index**. The QA Scenarios cover every AC, then hunt for what the ACs never mention: the toggle turned off, the neighbour that could regress, an unconfirmed BE assumption, the state nobody wrote down.

## The rules that keep it clean

- **One Jira comment, edited in place.** Never a second comment, never duplicated.
- **Not in the PR description.** QA does not read PRs.
- **All text, no attachments.** Any QA tool can consume it.
- **FE Verification is never sign-off.** FE gives better inputs, QA keeps strategy, exploration, and the final quality call.

The full format and honesty rules for both blocks live in `commands/qa-scenarios.md`, which owns them.
