# spec-clarify

Turns a Jira story, bug or idea into a spec in the `Specs folder` of the Repo profile, in the
format the team already uses, by asking you questions one topic at a time. It is the first step of
every story: the spec is what reviewers approve and what development is planned from.

The agent-facing procedure is in [SKILL.md](SKILL.md); this file is for developers.

## When to use it

- A new story is ready for refinement and needs a spec before development.
- A bug needs a spec with reproduction steps and acceptance criteria.
- An idea is still vague and you want it shaped into something actionable, or found to be an
  epic whose stories each need their own spec.

## How to start it

| Tool        | How                                                                                              |
| ----------- | ------------------------------------------------------------------------------------------------ |
| Claude Code | `/wma-ai-toolkit:spec-clarify <ticket-id> <one-line idea>`                                       |
| Codex       | `$wma-ai-toolkit:spec-clarify` (or pick it from `/skills`), then give the story key and one line |
| Either      | Ask in plain words: "write the spec for `<ticket-id>`"; the skill loads from its description     |

Have the Jira story text, its comments and the relevant Confluence section to hand. The agent
cannot read Jira or Confluence, so it will ask you to paste what matters and will cite them by
title and date.

## What happens

1. It reads `AGENTS.md`, the latest specs and the code the story touches, then asks about the
   problem, who benefits, scope, acceptance criteria, risks, priority and size. Answer one topic
   at a time; say "don't know" where you don't and it becomes an Open Question.
2. It writes the spec to the `Specs folder`, named by `Spec file naming`, with the standard
   sections: metadata table, Problem/Opportunity, Proposed Solution, Acceptance Criteria, Out of
   Scope, Decisions, Open Questions, Dependencies, Risks, Notes.
3. It shows you the summary and adjusts until the spec says what you meant.
4. It cuts the work into slices at seams in its behaviour, then checks each slice's size against
   the pull request size guide, tests included, and writes them in the spec's "Work breakdown"
   table, one pull request each. Size is a check, not a target: a slice over the guide is split
   at a seam, or kept whole with its reason after `over the guide:` in its Size cell. Every spec
   has the table, with a single slice when the work is one coherent piece of behaviour. With more
   than one, it agrees the slices with you first; the spec stays one file.

It never writes code, never touches another spec, and never edits a delivered spec; a change to
something an earlier spec decided is recorded in the new spec's Decisions, naming that spec.

## What you get

A spec shaped like the ones already in the repo: the latest spec in `Specs folder` is the example
to compare it with.

## Worked example

An invented feature: a library lets members reserve a book that is on loan, and holds it for them
when it comes back. Its Work breakdown could read:

Four pull requests, one per seam: the stored reservations, one reservation end to end, the rules
for who may reserve, and expiry. Criterion 10 holds for every slice.

| Slice | Work | Criteria | Size | Verified by |
|---|---|---|---|---|
| 1 | The reservation record and its storage, with the change that creates it; nothing reads it yet. | 1 | well within the guide | Integration: the record is saved and read back, in the `Test projects` entry for integration tests. |
| 2 | One member reserves one book on loan and sees the reservation; any member may reserve any book until slice 3 adds the rules. | 2, 3 | near the guide | Unit: the reservation is created from a request. Integration: one case from request to stored reservation. End to end: one case through the real storage. |
| 3 | The rules for who may reserve: membership in good standing, a limit of reservations per member, no second reservation of the same book. | 4 to 7 | over the guide: the three rules share one decision table and one error response, and are reviewed as one set | Unit: every case of each rule, in the `Test projects` entry for unit tests. Integration: one refused request that proves the wiring. |
| 4 | Expiry: a held book is released after the holding period and the next member is told. | 8, 9 | well within the guide | Unit: the expiry timing with a fixed clock. Integration: one expired reservation released. |

Each slice is one pull request that leaves main passing the gate. Slice 2 names its interim
behaviour, and slice 3 says why it stays whole over the guide.

## Afterwards

- Open the spec as its own pull request if the work is more than one slice, so the team reviews
  the plan before the code.
- Start development, by hand or with an AI coding tool; the review skills check the pull request
  against the spec's acceptance criteria.
- Build one slice of the spec's Work breakdown at a time ("build slice 1 of spec NNNN") and open
  a pull request per slice; [slice-deliver](../slice-deliver/README.md) does both for one slice.
  Development is complete when every slice is merged.
