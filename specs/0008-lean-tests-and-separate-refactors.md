# Lean tests and separate refactors

| | |
|---|---|
| Type | Improvement (tooling). The shared rules say how many tests a rule needs at each level, when a test is redundant, and that a slice does not refactor code that was there before it; the skills that write, build and review a slice follow them. The size guide, the coverage figures, how specs are sliced and how ralph is started do not change. |
| Priority | P2. Nothing is blocked, but every pull request built until this merges can repeat tests and carry refactors that make it larger than it needs to be. |
| Parent | None. No Jira story. |
| Risk | Medium (see Risks) |
| Source | The author's request and decisions, 15 and 16 December 2026. A review of the merged pull requests of one consuming repo, 15 December 2026. `rules/shared/quality-assurance.md`, `common-coding.md`, `ai-assisted-development.md` and `git-workflow.md`, the `spec-clarify`, `slice-deliver`, `pr-review` and `pr-preflight` skills, `slice.sh`, `verify.sh`, `tests/verify.bats` and specs 0006 and 0007, read on `origin/main` (`717c729`) on 16 December 2026. |

## Problem/Opportunity

Developers say that pull requests are too large to review well. `specs/0006-slice-by-behaviour.md`
fixed how work is sliced, and it helped: in one consuming repo the median pull request fell from
1,176 changed lines (13 pull requests) to 324 (8 pull requests). What is left is mostly inside the
slice. In the same 8 pull requests there were about 4 lines of test for each line of production
code, up from 2.6. The sample is small, but reading the code showed the same causes each time:

1. **The wiring is tested once per rule.** "One level per rule" asks for one case at the level
   above for each rule. An endpoint with six ways to refuse a request gets six more tests there,
   although the first already shows that a refusal reaches the caller.
2. **A shared rule is tested again by each caller.** The boundaries of one rule were covered in
   full by four separate tests, one for each operation that uses it.
3. **Cases that differ only in input are separate tests**, and several tests repeat the same
   arrangement and action to check different parts of one result.
4. **Rules sit next to data access.** To test them, the class opens members only so that a test
   can replace them, and the tests carry the code that does it.
5. **The review loop only adds.** Of 19 findings in the saved ralph plans, about 8 added or
   strengthened a test and none merged or removed one. The `testing` lens looks for missing and
   weak tests only.
6. **Refactors of earlier code land in a feature slice.** Two ralph review findings about
   duplicated test helpers moved about 270 lines in a pull request that was about 990 lines in
   all.

**What is in place.** Checked on 16 December 2026:

- `rules/shared/quality-assurance.md` calls a near-duplicate scenario "a liability", under
  Coverage. It does not say how to recognise one or what to do about it.
- `rules/shared/git-workflow.md` step 6 says a pull request that mixes a schema change, an
  endpoint and a refactor is three pull requests, and `spec-clarify` has "A refactor is its own
  slice". Both work before the build. Neither says what to do with a refactor found during it.
- Ralph's plan, build and review steps read the rules that a repo's `AGENTS.md` points to, so a
  change to the shared rules reaches the loop without a change to anyone's ralph prompts.
- `verify.sh` pins `**One level per rule.**` in `quality-assurance.md` and the slicing labels in
  `spec-clarify`. It pins nothing about redundant tests.

Authors get less code to write and maintain, and reviewers get pull requests where each test
shows something new. Success is that new pull requests carry fewer repeated tests and no
unplanned refactor, while every rule and edge case is still covered.

## Proposed Solution

Each rule below starts with the bold label shown, on one line, because `verify.sh` pins it. The
wording under a label may be improved later without a spec.

### Testing rules

`rules/shared/quality-assurance.md`, "Writing tests". The first bullet is changed and the other
three are added after it:

- **One level per rule.** A rule's full set of cases lives at one level, the fastest that can
  prove it. Each level above holds, for each entry point (endpoint, screen, command or handler),
  one case that succeeds and one refused case for each route a refusal takes to the caller, not
  for each rule. Refusals share a route when the same code turns them into the same kind of
  response, such as one status code. The slowest level holds only what needs the real dependency.
  An entry point that cannot refuse has the first case only.
- **Test a shared rule once.** A rule that several callers use has its full set of cases in one
  place. Each caller has one case that shows it uses the rule.
- **One table, not many tests.** Cases that differ only in input and expected result are rows of
  one table-driven test. Tests that repeat the same arrangement and action to check parts of one
  result become one test.
- **No redundant tests.** A test is redundant when another test already fails for every fault it
  would catch. Merge it or leave it out, and keep a case for every rule, refusal and edge case.
  This applies to the tests a change adds or edits: tidying the rest of a test file is separate
  work. A test matched by `Frozen artefacts` is never redundant.

The acceptance criteria rules do not change: every negative scenario still has its case, at the
level that holds the rule. "Never weaken, delete or skip an assertion, test or check to make a
build pass" also stands.

### Rules apart from data access

`rules/shared/common-coding.md`, "Simplicity", gains one bullet:

- **Rules apart from data access.** Put a business rule in code that takes values and returns a
  result, so that its tests need no database and no stand-in for one. Do not open a member only
  so that a test can replace it. This applies to new code; moving existing code is a refactor.

### Skills that write and review tests

- `skills/spec-clarify/SKILL.md`, phase 7, "One test level per rule": "one case at the level
  above that proves the wiring" becomes, for each entry point that the slice adds or changes, one
  case that succeeds and one refused case for each route. A case that an earlier slice already has
  counts and is not written again. The Verified by text in the phase 8 format block says the same.
  The worked example in its README already follows this and does not change: slice 2 has the case
  that succeeds, and slice 3 adds one refused case because its three rules share one error
  response.
- `skills/pr-review/SKILL.md`:
  - The `testing` lens also checks for redundant tests among those the pull request adds or edits.
  - Step 7 says a redundant test is always non-blocking, although it breaks a repo standard. The
    finding names the test that already covers the same faults and suggests what to merge. A
    finding that cannot name that test is not raised.
- `skills/pr-preflight/SKILL.md`: step 6 has the same classification. "Fix what is safely
  fixable" lists redundant tests among the things that are never fixed automatically, and the
  anti-patterns say not to merge or remove one. It already uses the lens table in `pr-review`.
- The READMEs of `pr-review` and `pr-preflight` each gain one sentence on this.

### Refactors found during a build

`rules/shared/ai-assisted-development.md`, "Scope of AI changes", gains one bullet, so that it
applies to work built by hand as well as by ralph:

- **A slice does not refactor earlier code.** Moving, renaming or restructuring code or test
  helpers that were there before the slice, with no change in behaviour, is separate work.
  Calling that code, adding to it, or changing it for the slice's own behaviour is not a
  refactor. When a build or a review finds duplication with earlier code, leave the code as it is
  and list the refactor as separate work at the end of "What changed" in the pull request
  description; it needs no Jira story. A second copy is allowed by the rule of three. When the
  slice cannot meet a criterion or pass a check without the refactor, stop and report.

Under "Ralph loop", in the same file:

- The stop-and-report line adds that case.
- One new line says that the loop notes separate work in its `PROGRESS.md`, under the heading
  "Separate work", and never makes it a plan item. Git ignores that file, so it is a working
  note: the pull request description is the record.

`skills/slice-deliver/SKILL.md` and its README:

- Stage 3's list of cases reserved for the developer, and the "Needs your decision" row of the
  Stops table, add "a refactor of earlier code that the slice needs and the spec does not plan".
- "To continue" for that stop says: add the refactor to the spec as its own slice before this one
  and renumber the slices after it; abandon the slice in flight with `slice.sh reset`; rename or
  remove its branch; then deliver the refactor slice. The reset is needed because `slice.sh`
  finds a slice's state and branch by its number. The developer does these steps, not the skill.
- Stage 5 lists what is under "Separate work" in `PROGRESS.md` at the end of "What changed" in the
  pull request description, and the "Notes" line of the delivered report lists it too.

`skills/spec-clarify/SKILL.md`, phase 7, "A refactor is its own slice", gains: test helpers
count. When the new tests need helpers that now sit inside another test file, moving them is the
refactor slice. For such a move, existing tests change only in how they reach the helper, and no
assertion changes.

### Verification

`verify.sh` gains one check, `check_lean_change_rules`, with two arrays of file and text pairs: text
that must be there (`FAIL: <file> lacks '<text>'`) and replaced text that must not be there
(`FAIL: <file> holds the replaced text '<text>'`). These are the messages `check_slicing_rules`
uses, and that check does not change.

| File | Must hold | Must not hold | Slice |
|---|---|---|---|
| `rules/shared/quality-assurance.md` | `**Test a shared rule once.**`, `**One table, not many tests.**`, `**No redundant tests.**` | `the level above holds one case` | 1 |
| `rules/shared/common-coding.md` | `**Rules apart from data access.**` | | 1 |
| `skills/spec-clarify/SKILL.md` | | `one case at the level above` | 1 |
| `skills/pr-review/SKILL.md`, `skills/pr-preflight/SKILL.md` | `redundant test` | | 1 |
| `rules/shared/ai-assisted-development.md` | `**A slice does not refactor earlier code.**` | | 2 |
| `skills/slice-deliver/SKILL.md` | `a refactor of earlier code` | | 2 |

`tests/verify.bats` follows the new rules itself: one test loops over the text that must be there
and one over the replaced text. Slice 2 adds its two rows to the first.

### Work breakdown

Two pull requests, because the reviewer answers two separate questions: how much to test, and
where a refactor goes. Criterion 8 holds for both slices.

| Slice | Work | Criteria | Size | Verified by |
|---|---|---|---|---|
| 1 | "Testing rules", "Rules apart from data access" and "Skills that write and review tests": `quality-assurance.md`, `common-coding.md`, the test level text in `skills/spec-clarify/SKILL.md`, the `pr-review` and `pr-preflight` skills and READMEs, and `check_lean_change_rules` in `verify.sh` with its slice 1 rows. Stops before anything about refactors found during a build. | 1 to 5 | well within the guide | `tests/verify.bats` holds the full cases, criteria 1 to 5, in two looping tests. No level above it: the rules and skills are read by a person, see the manual checks in Notes. |
| 2 | "Refactors found during a build": `ai-assisted-development.md`, the `slice-deliver` skill and README, the refactor text in `skills/spec-clarify/SKILL.md`, and the slice 2 rows of `check_lean_change_rules`. | 6, 7 | well within the guide | `tests/verify.bats`: criteria 6 and 7, as two more rows of slice 1's test. The manual checks in Notes for what the loop and the skill do. |

## Acceptance Criteria

`./verify.sh`, on a copy of the repo in `tests/verify.bats`:

- [ ] 1. It fails, naming the file and the label, when `rules/shared/quality-assurance.md` lacks any one of `**Test a shared rule once.**`, `**One table, not many tests.**` and `**No redundant tests.**`.
- [ ] 2. It fails, naming the file and the label, when `rules/shared/common-coding.md` lacks `**Rules apart from data access.**`.
- [ ] 3. It fails, naming the file, when `skills/pr-review/SKILL.md` or `skills/pr-preflight/SKILL.md` lacks `redundant test`.
- [ ] 4. Negative: it fails when `rules/shared/quality-assurance.md` holds the replaced text `the level above holds one case`.
- [ ] 5. Negative: it fails when `skills/spec-clarify/SKILL.md` holds the replaced text `one case at the level above`.
- [ ] 6. It fails, naming the file and the label, when `rules/shared/ai-assisted-development.md` lacks `**A slice does not refactor earlier code.**`.
- [ ] 7. It fails, naming the file, when `skills/slice-deliver/SKILL.md` lacks `a refactor of earlier code`.

Each slice:

- [ ] 8. `./verify.sh` prints `PASS` and `bats tests/` passes, with every test that existed before this spec passing unedited.

## Out of Scope

- Tests that already exist in the consuming repos. Cleaning them up is separate work in each repo.
- Files matched by `Frozen artefacts` in any repo, such as the tests that pin a published contract.
- Which test projects SonarQube Cloud counts for coverage. Each repo's workflow and constraints
  file decide that.
- The size guide's figure, and any limit on the number of tests or on test lines per production
  line.
- Ralph's own prompts, which are not in the toolkit.
- `skills/slice-deliver/scripts/slice.sh`: no new stage, and no support for renumbering a slice
  in flight.
- Stack rules. What a table-driven test or a replaceable member looks like in one language can be
  added there later if the shared wording proves unclear.

## Decisions

| Topic | Decision |
|---|---|
| Where the change goes | The toolkit, not one consuming repo, because other repos have the same problem. Author, 15 December 2026. |
| Team feedback | The author shared the findings with the team on Slack and reported that the team agrees with the proposal. Author, 16 December 2026. |
| Cases at the level above | For each entry point, one that succeeds and one refused case for each route a refusal takes to the caller. One refused case in all was decided first and changed in review, see "Review of the spec". One case alone was declined because nothing at that level would show a refusal, and one case for every kind of refusal, whatever its route, because it saves little. Author, 16 December 2026. |
| Refactors of earlier code | Listed as separate work in the pull request description, with no Jira story. When the slice cannot be finished without one, the build stops and the author adds a refactor slice before it. Allowing small refactors was declined, as was never stopping for one. Author, 16 December 2026. |
| Level of a redundant test finding | Non-blocking in `pr-review` and `pr-preflight`. The author of the pull request decides, and no one has to remove a test to get an approval. Author, 16 December 2026. |
| Existing tests | The rules apply to new and changed tests only. Author, 16 December 2026. |
| Slices | Two: the testing rules, then refactors. Author, 16 December 2026. |
| Priority | P2. Author, 16 December 2026. |
| Details of the rules | Five points proposed by the skill and confirmed by the author, 16 December 2026: a test matched by `Frozen artefacts` is never redundant; a redundant test finding names the test that covers it; a second copy of earlier code is allowed, so that duplication alone does not stop a build; the refactor rule applies to work built by hand too; and new business rules are kept apart from data access. |
| Gate check | `verify.sh` pins the new labels and markers and the absence of the replaced wording, as spec 0006 did for slicing. Proposed by the skill and confirmed by the author, 16 December 2026. |
| Review of the spec | Four points from the review of pull request DEFRA/waste-manage-account-ai-toolkit#23, 16 December 2026. The cases at the level above are counted for each entry point, not only an endpoint or screen, so that the rule also fits commands, handlers and scripts. A case that an earlier slice already has counts, so a slice that only adds rules to an entry point adds only the refused cases it needs. Refused cases are counted by the route a refusal takes to the caller, so that one wired differently, such as a `401` from middleware beside a validation error, still has a test at that level. Separate work is listed in the pull request description, so that work built by hand has a place for it too; it needs no Jira story. Author, 16 December 2026. |
| Earlier specs | `specs/0006-slice-by-behaviour.md` decided "One level per rule" with one case at the level above for each rule. This spec replaces that count with one case that succeeds and one refused case for each route, at each entry point, in `quality-assurance.md` and in Verified by. The rest of that decision stands: one level holds a rule's full cases, and Verified by records it. Its decision that a refactor is its own slice also stands and now covers test helpers and refactors found during a build. Spec 0006 is not edited. |
| Type and risk | Improvement, medium. Proposed by the skill and confirmed by the author, 16 December 2026. |

## Open Questions

None.

## Dependencies

- Slice 4 of spec 0007 (pull request DEFRA/waste-manage-account-ai-toolkit#22) changed
  `skills/pr-preflight/SKILL.md` and its README, `verify.sh` and `tests/verify.bats`, which slice 1
  also changes. It has merged, so slice 1 starts from a `main` that holds it.
- Slice 2 adds rows to the check and the test that slice 1 creates.

## Risks

Medium, because the rules reach every consuming repo as soon as they merge.

- **A useful test is left out.** Fewer tests above the rule's own level could hide a wiring fault
  in one kind of refusal. Every refusal keeps its full cases at the rule's own level, one refused
  case for each route stays at each level above, and a redundant test finding has to name the test
  that covers it and never blocks.
- **Ralph's own prompts pull the other way.** Its review prompt, as installed on the author's
  machine, asks for a finding on duplication even when the other copy is older. The shared rule
  may not win every time. The manual check for slice 2 shows whether it does; if not, the prompt
  is changed outside the toolkit.
- **More stops.** A needed refactor that the spec missed stops a build, and the partial build is
  set aside. `spec-clarify` now looks for test helpers too, and a second copy is allowed, so this
  should be rare.
- **Copies stay longer.** Duplication is listed as separate work, and someone has to pick it up.
  The pull request description and the delivered report list it so that it is not lost.
- **Pinned text.** Rewording a label means changing `verify.sh` in the same pull request.

## Notes

- Manual checks for the pull requests, since no test reads the rules or the skills:
  - Slice 1: with `claude --plugin-dir .`, run `pr-review` on a pull request that has two tests
    with the same arrangement and action. The report lists them as non-blocking and names both.
    On a pull request without repeated tests, nothing is raised.
  - Slice 1: run `pr-preflight` on your own pull request with the same kind of repeat. It reports
    the test, changes nothing, and the verdict is still ready.
  - Slice 1: run `spec-clarify` on an invented endpoint with three validation rules that share one
    error response and one rule refused with another status code. Verified by names one level for
    the full cases, and one success and two refusals at the level above.
  - Slice 2: deliver a slice whose new tests resemble helpers in an existing test file. The
    helpers stay where they are, and the pull request description and the report's Notes line
    list the duplication.
  - Both: repeat one check in Codex after `bash install.sh --dir .`.
- After about ten pull requests built with these rules, compare their size and their test lines
  per production line with the figures in Problem/Opportunity. This is to learn from, not a target.
- The spec is reviewed as its own pull request before the build.
- Branch: `lean-tests-and-separate-refactors`, with `-slice-<n>` for each slice.
