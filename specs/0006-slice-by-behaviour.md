# spec-clarify slices work by behaviour

| | |
|---|---|
| Type | Improvement (tooling). `spec-clarify` finds a slice at a seam in the behaviour and uses the pull request size guide as a check afterwards, the Work breakdown table says what each slice delivers and how large it is, and a slice the spec keeps whole over the guide is no longer stopped by `slice-deliver`, `pr-preflight` or `pr-review`. The size guide's figure, the spec's other sections and how `slice-deliver` runs ralph do not change. |
| Priority | P2. Nothing is blocked, but every spec written until this merges is sliced by the present rules, and the pull requests built from it are larger and less focused than the team wants. |
| Parent | None. No Jira story. |
| Risk | Medium (see Risks) |
| Source | The author's request and refinement answers, 2 December 2026. A review comment on pull request DEFRA/waste-manage-account-ai-toolkit#14, 2 December 2026. `skills/spec-clarify/SKILL.md`, `skills/slice-deliver/SKILL.md` and `scripts/slice.sh`, `skills/pr-preflight/SKILL.md`, `skills/pr-review/SKILL.md`, `rules/shared/git-workflow.md`, `rules/shared/ai-assisted-development.md` and `rules/shared/quality-assurance.md`, read on 2 December 2026. `ralph --help`, read on 2 December 2026. |

## Problem/Opportunity

The team wants smaller, atomic pull requests: each one a complete piece of behaviour that a
reviewer can judge with one question in mind. Today `spec-clarify` tends to write a few large
slices, and the pull requests built from them go well over the size guide. The causes are in
phase 7, "Size", of `skills/spec-clarify/SKILL.md`:

1. A spec is sliced only when its estimate is over the size guide or it mixes concerns ("Split
   only for the size guide or for mixed concerns"). The guide is the trigger for slicing, so work
   is cut into pieces that are each about as large as the guide allows.
2. "Do not over-slice ... prefer fewer, well-bounded slices to many small ones" biases the skill
   towards the largest slice it can justify.
3. Nothing says how to estimate a slice. An estimate of the production code alone is far below
   the real figure: the size guide counts tests too, and tests are often the larger part.
4. Nothing says how to find a seam, so slices follow size or layers, not behaviour, and one slice
   can carry many acceptance criteria.
5. Nothing stops a slice from mixing a refactor of existing code with new behaviour, although
   `rules/shared/git-workflow.md` step 6 says those are separate pull requests.
6. Nothing says at which test level a rule is proved, so the same cases can be repeated in full
   at every level.
7. The real size is known only when the pull request is written, which is too late to re-slice.

**What is in place.** Checked on 2 December 2026:

- The spec format's Work breakdown table has three columns, `| Slice | Work | Verified by |`.
  `read_slice` in `skills/slice-deliver/scripts/slice.sh` reads them by position: Work is the
  second cell and every later cell is joined into Verified by. A new column would end up inside
  `slice_verified_by`.
- `slice.sh` starts `ralph auto`, which runs plan and build in one detached run. The skill has no
  point between the two at which to compare a plan with an estimate, and a ralph plan lists
  items, not lines.
- An over-guide pull request is already a stop: `pr-preflight` step 1 calls it "a blocking PR
  hygiene finding that needs a manual split", `pr-review` step 1 a "PR hygiene finding with a
  suggested split point", and `slice-deliver`'s Stops table lists "a pull request over the size
  guide" under "Needs your decision". None of them reads the spec to see whether the slice was
  meant to be that large.
- `rules/shared/quality-assurance.md` has the testing pyramid ("Do not reach for a slower test
  when a faster one proves the same thing") but does not say that a rule's cases live at one
  level.
- `verify.sh` checks scripts, manifests, front matter and the generic token lists. It checks no
  skill or rule text.

The Manage Account team benefits: authors get slices that follow the work, and reviewers get
pull requests with one question each and a spec that says why any large one is large. Success is
that a spec written after this merges has slices cut at seams, each with a size band that
counts tests, and that a slice over the guide is either split at a seam or kept whole with a
reason the delivery skills honour.

## Proposed Solution

### Slicing rules in spec-clarify

Phase 7 of `skills/spec-clarify/SKILL.md` is rewritten. Its opening paragraph keeps what holds
today: every spec has the Work breakdown table, also with one slice; a slice is one pull request,
built on its own and in order; the spec stays one file. The sentence "A spec is one pull request
when its non-generated change stays within the size guide ... and mixes no unrelated concerns" is
replaced by: a spec is one slice when its work is one coherent piece of behaviour.

The bullets that follow are replaced by these. Each starts with the bold label shown, which
`verify.sh` pins; the wording under a label may be improved later without a spec.

- **One slice is still a table.** Kept as it is.
- **Seams first.** Look for a seam in the work before thinking about size. Go through this list
  in order and use a seam only when the work has it:
  1. a change to stored data or to a contract other code reads, with whatever keeps existing
     behaviour working;
  2. a refactor of existing code that the new behaviour needs, with no change in behaviour;
  3. the thinnest path that works end to end: one input, one result;
  4. one group of related rules at a time, added to that path;
  5. behaviour that is not a rule: limits, timing, logging, access.

  A count of acceptance criteria is a signal, never a limit: a slice that carries many is a
  reason to look again for a seam.
- **A slice owns behaviours, not files.** A rule and its tests land whole in one pull request,
  never half in one and half in the next. A later slice may add to a file an earlier slice
  created; when it has to rewrite that slice's lines, the seam is wrong.
- **A refactor is its own slice.** A refactor of existing code that the new work needs comes
  before the behaviour that needs it and changes no behaviour. Its Verified by says the existing
  tests pass unedited.
- **Slice a pull request, not a task.** Kept as it is: documentation, tests and the full gate
  belong to every slice.
- **Size is a check, not a target.** After the seams are found, judge each slice's size against
  the size guide in `rules/shared/git-workflow.md` as a coarse band, tests included (see "Size
  estimate" below):
  - over the guide with a seam: split at the seam;
  - over the guide with no sensible seam: keep the slice whole and write the reason in its Size
    cell after the marker `over the guide:`;
  - never split only to reach a number, and never split one behaviour across two pull requests;
  - within the guide with a seam: split when the two sides are reviewed apart; work the author
    reviews as one decision stays one slice, and the line above the table names the seams kept
    together and why;
  - small work stays one slice: nothing says a spec has two or three;
  - a slice with nothing of its own to verify is folded into its neighbour.

  This replaces the "Do not over-slice" bullet.
- **One test level per rule.** Verified by names, for each rule the slice delivers, the test
  level that holds the rule's full set of cases, one case at the level above that proves the
  wiring, and the slowest level only for what needs the real dependency. The levels are the
  testing pyramid's in `rules/shared/quality-assurance.md`: unit, integration and end to end.
  For each level it uses, Verified by names the entry in the Repo profile's `Test projects` that
  holds it.
- **Work says what the slice builds and where it stops.** Kept, with one addition: when the
  slice leaves behaviour that a later slice completes, Work names that interim behaviour and the
  slice that completes it.
- **Order is build order.** A slice may rely only on earlier slices. Every slice leaves main
  passing the gate and safe to release. Behaviour that is incomplete until a later slice is
  allowed only when Work names it.
- **Final check.** Before writing the table: every acceptance criterion is in exactly one
  slice's Criteria cell, except a criterion that holds for every slice, which the line above the
  table names; every slice over the guide has its reason; and the author has confirmed the
  slices. This replaces "Every acceptance criterion is covered by a slice".

The skill's "Do and do not" list is brought in line: "Write the Work breakdown in every spec"
stays, and "slices that each stand alone" becomes "slices cut at seams that each stand alone".

### Size estimate

Phase 7 says how a slice's size is judged. It is a judgement, not a calculation:

- The Size cell holds one of three bands: `well within the guide`, `near the guide`, or
  `over the guide: <reason>`.
- The judgement counts tests as well as production code, because the size guide counts both and
  tests are often the larger part.
- It is made from the code the skill has already read for the spec. The skill reads no further
  code, runs no command and writes no line count to arrive at it.
- A slice judged `near the guide` is a reason to look once more for a seam, not a reason to
  split.

The real count is made by `slice-deliver` on the real diff (see "Over the guide, accepted in the
spec").

### Spec format

The format block in phase 8 changes in two places:

```markdown
### Work breakdown

(one line: how many pull requests the work needs and why, and any criterion that holds for every
slice)

| Slice | Work | Criteria | Size | Verified by |
|---|---|---|---|---|
| n | what the slice builds and where it stops; any interim behaviour and the slice that completes it | the acceptance criteria it delivers, by number | `well within the guide`, `near the guide`, or `over the guide: <reason>` | per rule: the test level with its full cases, the wiring case above it, and what needs the real dependency |
```

The skill's block has `1` in the row's first cell; it is `n` here because `slice.sh` counts every
numbered row under a "### Work breakdown" heading, also inside a code block. The guidance line
under "## Proposed Solution" in the block is unchanged.

`skills/spec-clarify/README.md` is updated: "What happens" step 4 says the slices are cut at
seams and sized as a check, and a new "## Worked example" section shows a Work breakdown for an
invented feature, a library's book reservations, with one slice per seam the feature has and one
slice kept whole with an `over the guide:` reason. The example names no stack, repo or story.

### slice.sh reads the table by header

`read_slice` in `skills/slice-deliver/scripts/slice.sh` finds the header row of the table the
slice's row is in, the last row above it in "### Work breakdown" whose first cell is `Slice`, and
reads a slice's cells by header name, ignoring case and surrounding spaces. A header row in an
earlier table, such as a format example in a code block, is never used for a later table:

| Header | Fact printed by `status` |
|---|---|
| `Work` | `slice_work` |
| `Criteria` | `slice_criteria`, empty when the table has no such column |
| `Size` | `slice_size`, empty when the table has no such column |
| `Verified by` | `slice_verified_by`; when it is the last column, every remaining cell is joined into it, as today |

`status` also prints `size_accepted=yes` when the Size cell holds `over the guide:` followed by
at least one non-space character, and `size_accepted=no` otherwise. A table with no header row
is read by position as today, so a spec written before this change gives the same `slice_work`
and `slice_verified_by` as before, with `slice_criteria` and `slice_size` empty and
`size_accepted=no`. Nothing else in the script changes: not the stages, not how ralph is started.

### Over the guide, accepted in the spec

The size guide stays as it is: about 800 non-generated changed lines, a guide the team checks
against. One sentence is added to step 6 of `rules/shared/git-workflow.md`, after "above that,
split by spec slice before asking for review": a pull request for a slice whose Size cell in the
spec says `over the guide: <reason>` is not split; its `Size:` line gives the figure and repeats
the reason.

The skills that act on the guide apply that sentence:

- `skills/slice-deliver/SKILL.md`:
  - Ground rules gain "Slicing is decided in the spec": the skill never re-slices, never builds
    part of a slice and never merges two.
  - Stage 4, "The full gate", step 1 also counts the non-generated changed lines as
    `rules/shared/git-workflow.md` says. Over the guide with `size_accepted=no` is a stop of the
    kind "Needs your decision", before the gate runs and before a pull request exists: the
    report gives the figure, the slice's Size cell, and the two ways on (the author re-slices the
    spec, or adds the reason to the Size cell). Over the guide with `size_accepted=yes` carries
    on.
  - Stage 5: the `Size:` line of an accepted slice says "over the guide, accepted in the spec:
    <reason>".
  - The Stops table's "Needs your decision" row reads "a slice over the size guide that the spec
    does not accept with `over the guide:`" in place of "a pull request over the size guide".
  - The stopped report's "To continue" for this stop names both ways on.
- `skills/pr-preflight/SKILL.md` step 1: an over-guide pull request is a blocking finding that
  needs a manual split unless the spec's slice says `over the guide:` with a reason; then it is
  not a finding and the report's `Size:` line says "over the guide, accepted in the spec".
- `skills/pr-review/SKILL.md` step 1 and its `Size:` report line: the same exception; the
  reviewer still reads the reason and may disagree with it as a non-blocking comment.
- `skills/slice-deliver/README.md`, `skills/pr-preflight/README.md` and
  `skills/pr-review/README.md`: the lines about the size guide name the exception.
- `templates/PULL_REQUEST_TEMPLATE.md` and `.github/PULL_REQUEST_TEMPLATE.md`: the `Size:`
  comment adds "or: over the guide, accepted in the spec: <reason>".

### Shared rules

- `rules/shared/ai-assisted-development.md`, under Specs: the sentence "A spec whose work would
  exceed the pull request size guide ... or that mixes concerns, stays one spec and is sliced in
  that table before development starts" becomes: the work is sliced in that table at seams in
  its behaviour before development starts; the size guide in `git-workflow.md` is checked
  afterwards, and a slice over it is split at a seam or kept whole with its reason in the table.
- `rules/shared/quality-assurance.md`, under "Writing tests", after the testing pyramid bullet:
  **One level per rule.** A rule's full set of cases lives at one level, the fastest that can
  prove it; the level above holds one case that proves the wiring, and the slowest level only
  what needs the real dependency. The pyramid bullet itself does not change.

### Verification

`verify.sh` gains one check, `check_slicing_rules`, that fails with a message naming the file and
the missing or forbidden text:

- `skills/spec-clarify/SKILL.md` holds each label: `**Seams first.**`,
  `**A slice owns behaviours, not files.**`, `**A refactor is its own slice.**`,
  `**Size is a check, not a target.**`, `**One test level per rule.**` and `**Final check.**`.
- `skills/spec-clarify/SKILL.md` holds the header row
  `| Slice | Work | Criteria | Size | Verified by |`.
- `skills/spec-clarify/SKILL.md` does not hold `Do not over-slice` or `prefer fewer`.
- Each of `skills/spec-clarify/SKILL.md`, `skills/slice-deliver/SKILL.md`,
  `skills/pr-preflight/SKILL.md`, `skills/pr-review/SKILL.md`,
  `skills/slice-deliver/scripts/slice.sh` and `rules/shared/git-workflow.md` holds the marker
  `over the guide:`, so the text an author writes, the text the script matches and the text the
  skills look for stay the same.
- `rules/shared/quality-assurance.md` holds `**One level per rule.**`.

The README's worked example is covered by the existing generic token check on `skills/` and by
the `generic` review lens.

### Work breakdown

One pull request. The change has three seams (the script, the slicing rules, the exception) and
the author keeps it whole: it is one decision about how work is sliced, and the rules, the table
and the exception are reviewed against each other. Criterion 16 holds for the whole change.

The table below is in the new format, as its first use. Until this change merges, `slice.sh`
reads it by position: Work is right and the three later cells are joined into `slice_verified_by`.

| Slice | Work | Criteria | Size | Verified by |
|---|---|---|---|---|
| 1 | Everything above: `read_slice` and the `status` facts in `slice.sh`; phases 7 and 8 and "Do and do not" in `skills/spec-clarify/SKILL.md`, and its README with the worked example; `skills/slice-deliver/SKILL.md` and README; `skills/pr-preflight/SKILL.md` and README; `skills/pr-review/SKILL.md` and README; `rules/shared/git-workflow.md`, `ai-assisted-development.md` and `quality-assurance.md`; both pull request templates; `check_slicing_rules` in `verify.sh`. No interim behaviour. | 1 to 16 | near the guide | `tests/slice.bats` holds the full cases for reading the table: criteria 1 to 7. `tests/verify.bats` holds the full cases for the text checks: criteria 8 to 15. No level above either: the skills' text is read by a person, see the manual checks in Notes. Criterion 16: both gate commands. |

## Acceptance Criteria

`slice.sh status <spec> <slice>`, on fixture specs in `tests/slice.bats`:

- [ ] 1. With a `| Slice | Work | Criteria | Size | Verified by |` table, it prints `slice_work`, `slice_criteria`, `slice_size` and `slice_verified_by` from the cells under those headers.
- [ ] 2. With the same columns in another order, it prints the same four values: cells are read by header, not by position.
- [ ] 3. With a Size cell holding `over the guide: <reason>`, it prints `size_accepted=yes`.
- [ ] 4. Negative: with a Size cell holding no marker, or `over the guide:` with nothing after it, it prints `size_accepted=no`.
- [ ] 5. Negative: with a three-column `| Slice | Work | Verified by |` table, it prints the same `slice_work` and `slice_verified_by` as before this change, `slice_criteria=` and `slice_size=` empty, and `size_accepted=no`.
- [ ] 6. Negative: with a Verified by cell that itself holds a `|`, as the last column, the whole cell is printed in `slice_verified_by`.
- [ ] 7. Negative: with a "### Work breakdown" section that holds a format example in a code block whose header row has another column order above the real table, it prints the values from the real table's cells.

`verify.sh`, on a copy of the repo in `tests/verify.bats`:

- [ ] 8. It prints `PASS` on an unchanged copy.
- [ ] 9. It fails, naming the label, when `skills/spec-clarify/SKILL.md` lacks any one of the six rule labels.
- [ ] 10. It fails when `skills/spec-clarify/SKILL.md` holds `Do not over-slice` or `prefer fewer`.
- [ ] 11. It fails when `skills/spec-clarify/SKILL.md` lacks the header row `| Slice | Work | Criteria | Size | Verified by |`.
- [ ] 12. It fails, naming the file, when the marker `over the guide:` is missing from `skills/slice-deliver/SKILL.md`, `skills/pr-preflight/SKILL.md`, `skills/pr-review/SKILL.md`, `skills/spec-clarify/SKILL.md`, `skills/slice-deliver/scripts/slice.sh` or `rules/shared/git-workflow.md`.
- [ ] 13. It fails when `rules/shared/quality-assurance.md` lacks `**One level per rule.**`.
- [ ] 14. Negative: it still fails when the worked example in `skills/spec-clarify/README.md` holds a repo-specific token from `FORBIDDEN_TOKENS`.
- [ ] 15. Negative: a label present only in `skills/spec-clarify/README.md`, not in `SKILL.md`, does not satisfy criterion 9.

The whole change:

- [ ] 16. `./verify.sh` prints `PASS` and `bats tests/` passes, with every test that existed before the change passing unedited.

## Out of Scope

- The size guide's figure and how lines are counted: `rules/shared/git-workflow.md` keeps "about
  800 non-generated changed lines". No second number, target or criteria limit is added.
- A check in `slice-deliver` between ralph's plan and build, and any change to how `slice.sh`
  starts ralph.
- Specs already written. A delivered spec is never edited; a spec in progress in a consuming
  repo is re-sliced by its author if they choose. A three-column table keeps working.
- `slice.sh` counting the changed lines itself: the skill counts, as `pr-preflight` does.
- A check that a spec's criteria each appear in exactly one slice: the skill's final check and
  review cover it.
- Changes to consuming repos. Their `.github/PULL_REQUEST_TEMPLATE.md` may take the new `Size:`
  comment when they next touch it.
- `templates/AGENTS.md`, `templates/constraints.md` and the stack rules, which say nothing about
  slicing.

## Decisions

| Topic | Decision |
|---|---|
| What decides a slice | The work: a slice is one coherent piece of behaviour that can be built, tested and reviewed on its own, found at a seam. Author, 2 December 2026. |
| Size guide | Unchanged, and the only number. It is a check after the seams are found, not a target and not a hard limit. No per-slice target and no limit on criteria per slice; the author declined both on 2 December 2026. |
| Over the guide | Split at a seam when one exists. Coherent work with no sensible seam stays one slice, also well over the guide, with the reason in its Size cell after `over the guide:`. Never split to reach a number or split one behaviour. Author, 2 December 2026. |
| Seam list | Five seams, in order, each used only when the work has it, worded for any stack. Author's proposal, 2 December 2026. |
| Refactors | A refactor of existing code is its own slice before the behaviour that needs it, verified by the existing tests passing unedited. This applies `git-workflow.md` step 6 to slicing. Author, 2 December 2026. |
| Size estimate | A coarse band per slice (well within, near, or over the guide), judged with tests counted, from the code the skill has already read; no line counts and no test ratio. This replaces the author's earlier choice of production plus tests equals total with a ratio from history, after a review comment on pull request 14 that the calculation asks the spec step to do work that belongs to the build. Author, 2 December 2026. |
| Test level | One level per rule, recorded in Verified by, with no new spec section. `quality-assurance.md` gains one bullet and its pyramid bullet stands. Author, 2 December 2026. |
| Table columns | `Slice`, `Work`, `Criteria`, `Size`, `Verified by`. Interim behaviour is named in Work, not in a column. `slice.sh` reads cells by header and still reads three-column tables. Author, 2 December 2026. |
| Shippable | Every slice leaves main passing the gate and safe to release; incomplete behaviour is allowed when Work names it and the slice that completes it. Author, 2 December 2026. |
| slice-deliver guard | After the build, on the real diff, at stage 4: a stop only when the diff is over the size guide and the spec does not accept that for the slice. It extends the existing over-guide stop; no threshold against the estimate. The author's proposal of a check after the plan step was dropped because `ralph auto` runs plan and build as one run. Author, 2 December 2026. |
| pr-preflight, pr-review, git-workflow.md | All three take the exception, so a slice the spec accepts is not blocked at preflight or flagged in review. Author, 2 December 2026. |
| Gate checks | `verify.sh` pins six rule labels, the table header, the marker in the six files that use it, the absence of the replaced bullet, and the `quality-assurance.md` label. Wording under a label is free. Author, 2 December 2026. |
| Follow-up clarifications | Three points from the review of pull request 14, after it merged: a seam within the guide is split only when its sides are reviewed apart, as this spec's own slicing already does; the test levels are the testing pyramid's, with `Test projects` naming where each lives, because a Repo profile lists projects, not levels; `read_slice` takes the header row of the slice's own table, because a spec can show a format example above its real table. Proposed 2 December 2026; the author to confirm in review. |
| This spec's slicing | One slice, the author's choice over three (script, rules, exception), 2 December 2026. |
| Earlier specs | No earlier toolkit spec decided the slicing rules this spec replaces: they arrived as skill text in slice 2 of `specs/0001-centralise-ai-skills-and-rules.md`, and the size guide's figure was proposed in `git-workflow.md` in November 2026. Spec 0001's decision that `spec-clarify` writes the Work breakdown stands. The three-column table used by specs 0001 to 0005 is superseded as the format for new specs; those specs are not edited. |
| Type, priority, risk | Improvement, P2, medium. Proposed by the skill, 2 December 2026; the author to confirm in review. |

## Open Questions

None.

## Dependencies

- `specs/0004-toolkit-updates-itself.md` and `specs/0005-pre-refine-skill.md` are merged as
  specs and not yet built (checked on `origin/main`, 2 December 2026). Spec 0004 changes the
  Usage lines of each `SKILL.md` and adds checks to `verify.sh`; spec 0005 changes
  `spec-clarify`'s description and `FORBIDDEN_TOKENS`. None of those lines is changed here;
  whichever pull request merges later rebases.
- The ralph loop, as `slice-deliver` needs today.

## Risks

Medium.

- **More slices cost more.** Slicing at seams gives more pull requests than slicing at the guide:
  more reviews, more gate and CI runs, and stacked branches while a slice waits for review. What
  keeps it workable: each review is smaller and has one question; `slice-deliver` already builds
  a slice on the previous slice's branch and holds it as a draft until that one merges; the fold
  rule and "small work stays one slice" stop slices with nothing of their own to verify; and the
  author confirms the slices before the spec is written.
- **The exception becomes the habit.** `over the guide:` with a thin reason would bring back
  large pull requests. The reason is in the spec, which is reviewed before development, and
  `pr-review` shows it to the reviewer again.
- **Pinned text.** `verify.sh` now fails on a reworded label. That is the point for the marker,
  which a script matches, and a small cost for the six labels: a rename changes `verify.sh` in
  the same pull request.
- **A band is a judgement.** A slice judged within the guide can come out over it. The band only
  has to show which side of the guide a slice is expected on; the real count at stage 4 is the
  check, and a slice that is over without a reason stops there.
- **Old and new tables.** A consuming repo has specs in both formats for a while. `slice.sh`
  reads both; an old-format slice has no Size cell, so it stops when over the guide, as today.
- **Two tools.** The skill text changes apply in Claude Code and Codex alike; `slice.sh` must
  keep to awk that macOS and Ubuntu both run.

## Notes

- Manual checks for the pull request, since no test reads the skills' prose:
  - With `claude --plugin-dir .`, run `spec-clarify` on an invented idea that has a refactor and
    two groups of rules: the breakdown has a refactor slice first, a size band in each Size
    cell, and the final check is shown before the spec is written.
  - Run `slice.sh status` on this spec: `slice_size` holds the Size cell and `size_accepted=no`.
  - Repeat the first check in Codex after `bash install.sh --dir .`.
- The spec is reviewed as its own pull request before the build, so the build's pull request is
  the change alone, without this file.
- Branch: `slice-by-behaviour`.
