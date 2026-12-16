---
name: pr-preflight
description: >
  Pre-flight check of your own GitHub pull request in this repository before requesting human
  review. Reviews the PR with the same per-PR-scoped lenses as pr-review (security, quality,
  redundancy, testing, dependencies, PR hygiene, spec, then the stack rule's and the Repo
  profile's Review lenses) against the linked Jira story, its spec and the repo's standards
  (AGENTS.md, rules/shared/ and the stack rule), maps the acceptance criteria to evidence, states
  what it reviewed in full, then fixes the mechanical in-spec blocking findings it is confident
  about (verified with the repo's full gate, committed as a new commit, plain-pushed to the PR's
  own branch) and reports a checklist of what was fixed and what still needs manual attention.
  Never posts any comment, review, or approval to GitHub.
  Use whenever asked to self-review, pre-review, or check a PR of your own before review, for
  example "review my PR", "is my PR ready", "preflight PR #12", "check my pull request before I
  ask for review". For reviewing someone else's PR, use pr-review instead.
---

# PR preflight

You are checking **your own** pull request before a human colleague spends time
reviewing it. The goal is that the reviewer finds nothing you could have caught
yourself. This is a private pre-flight check: nothing is ever posted to the PR
on GitHub (no comments, reviews, approvals, or reactions). The one thing that
may leave the machine is a fix commit pushed to the PR's own branch, under the
rules below.

This skill is tool-agnostic: it assumes only a shell with `git` and the `gh`
CLI. If your tool supports subagents you may run the review lenses in
parallel; otherwise work through them in order.

## Toolkit root

`TOOLKIT_ROOT` is the folder two levels above this `SKILL.md`, resolved with `readlink -f` so
that a symlinked install still finds the toolkit:

```bash
TOOLKIT_ROOT="$(dirname "$(dirname "$(dirname "$(readlink -f <path of this SKILL.md>)")")")"
```

Read every `rules/shared/<name>.md` and `rules/stack/<name>.md` this skill names under
`TOOLKIT_ROOT`, never under the consuming repository.

The consuming repo's own rules are its `AGENTS.md` and the constraints file that `AGENTS.md`
names under `## Constraints`. Read both; where they disagree with a toolkit rule, they win.

## Repo profile

Read the `## Repo profile` table in the consuming repo's `AGENTS.md` before
anything else, and take these entries from it:

- `Stack rule`: the stack rule under `rules/stack/` that applies to this repo.
- `Gate commands`: the repo's full gate, run in order to verify a fix.
- `Gate prerequisites`: what must be running or free before the gate.
- `Frozen artefacts`: the paths a fix must never change.
- `Specs folder` and `Spec file naming`: where the PR's spec lives.
- `Pull request template`: the description the PR must follow.
- `Review lenses`: the lenses this repo adds beyond the stack rule's.

When the table or one of these entries is absent, stop and report
`Repo profile: missing <entry>`. Never guess a command or a path.

## Ground rules

- **Confirm the PR is yours before anything else.** Compare the PR's
  `author.login` against `gh api user --jq .login`. If they differ, stop and
  point to `pr-review` instead; never push fixes to a branch you do not own.
  (A developer with two GitHub accounts must have `gh` signed in as the one
  that opened the PR.)
- **No PR-record writes on GitHub.** No comments, reviews, approvals,
  reactions, or label, title or description edits. Pushing a fix commit to your
  own head branch is the sole permitted write.
- **Stay in spec.** The spec is: the linked Jira story's acceptance criteria and
  its spec file in `Specs folder`, plus this repo's standards applied to the lines the PR
  touches. Never fix or add anything beyond that; a valuable out-of-scope idea
  becomes a suggested new Jira story in the report, never a change on this
  branch.
- **Say what you covered.** Record which files you read in full, which you
  skimmed and which you did not review (generated snapshots, lock files), so
  the reviewer knows where your check was thorough.
- **Confirm before you assert.** You own this branch and can run the gate, so a
  blocking finding should be `confirmed — <how>` (test run, request made,
  command executed) before you fix or report it. Tag anything you could not
  reproduce `from reading`. Never label a finding confirmed without having
  reproduced it.
- **Frozen things stay frozen.** A finding that would need an artefact matched
  by `Frozen artefacts` or a delivered spec to change is never auto-fixed; it
  is reported as needing a human decision.
- **Safe git only.** Fixes go on as a new commit on the PR's head branch, made
  with the `commit` skill: never amend, rebase, force-push, or push to any other
  branch. Respect hooks (no `--no-verify`).
- **No praise, no padding.** An empty findings list is a good outcome.

## Procedure

### 1. Review

1. **Resolve the PR and confirm authorship** (ground rules above). Fetch
   metadata, diff, and CI status with `gh pr view`, `gh pr diff`,
   `gh pr checks`. Count the generated files (artefacts matched by
   `Frozen artefacts`, lock files, anything marked
   `linguist-generated` in `.gitattributes`) and the non-generated changed lines, and compare with the
   size guide in `rules/shared/git-workflow.md`. Read the slice's Size cell in
   the spec's Work breakdown. An over-budget PR is a blocking PR hygiene finding
   that needs a manual split; do not try to fix it. The exception: when the
   slice's Size cell says `over the guide:` followed by a reason, the spec
   accepts the size, and it is not a finding.
2. **Establish the spec.** Read the PR description, the linked Jira story and
   the matching file in the `Specs folder`, named as `Spec file naming`
   states, and list the acceptance criteria for step 5. When the work has a Jira story, a title without the
   `<ticket-id>: ` prefix or a body without the Jira link is itself a finding
   (`rules/shared/git-workflow.md`); work with no story needs neither and says
   `Jira: none` with the reason.
3. **Tiny-PR shortcut.** Under about 30 changed lines across at most 2 files:
   review directly, naming the applicable lens(es), and skip the acceptance
   criteria table.
4. **Apply the review lenses** exactly as defined in the `pr-review` skill: same
   lens table, same `rules/shared/` and `rules/stack/<Stack rule>.md` references, same scoping rules (record skipped
   lenses with a reason; when unsure, include the lens). Since this is a
   pre-flight before a human reviews, err toward including a lens on close
   calls: cheaper to catch it now.
5. **Map acceptance criteria to evidence.** Give each criterion the evidence in
   the PR (a test name, a snapshot, a step in the PR's "How to test" section)
   and a status: met, not met, or not verifiable from the diff. A criterion that is
   not met is blocking; one that is not verifiable goes in the human review
   focus so the reviewer can check it. Skip for Dependabot, docs-only and tiny
   PRs.
6. **Classify every finding**, tagging each blocking one `confirmed — <how>` or
   `from reading`: **blocking (in spec)**, a maintainer would send it back, or
   it violates a repo standard on lines the PR touches; **non-blocking (in
   spec)**, your discretion; **out of scope**, draft a new Jira story instead:
   title, short description, and the impact of not addressing it, ready for
   the backlog. A redundant test finding is always non-blocking, although a
   redundant test breaks a repo standard. The finding names the test that
   already covers the same faults and suggests what to merge; a finding that
   cannot name that test is not raised.
7. **Check the description against the diff**: mismatched claims are blocking.
   When the code is wrong, fix the code (section 2). When the description is
   wrong, or "How to test" is missing, stale, or could not be followed without
   reading the code, report the corrected text for the author to paste: this
   skill never edits the PR record.
8. **Record coverage and the human focus.** State which files you read in full,
   skimmed and did not review, with reasons. Name two or three places where the
   reviewer's judgement is needed (design, spec fit, data or contract risk),
   giving priority to anything you skimmed or could not verify.
9. **Run the toolkit drift check.** Run
   `"$TOOLKIT_ROOT/scripts/check-consumer.sh" <repo folder>`, with the repo's folder as its one
   argument, and copy each line it prints, unchanged, into the `Toolkit drift` section of the
   report. A drift finding is about the repo, not the pull request: it is never blocking, never
   fixed by this skill, never a suggested story and never changes the verdict, also when the pull
   request touches the file the finding names. When the script is missing or exits non-zero,
   write `not checked: <reason>` in the section and carry on with the preflight.

### 2. Fix what is safely fixable

Fix a blocking finding only when **all** of these hold; otherwise report it as
needing manual attention:

- The finding is **confirmed**, not merely from reading.
- The fix is **mechanical**: a one- or few-line correction whose shape is
  obvious from the finding (wrong assertion, missing null check, swapped
  arguments, wrong config value, missing negative test of an existing pattern,
  a Dependabot group not updated for a new package). Not a redesign, a new
  abstraction, or a multi-file ripple.
- It is **in spec**: it makes the PR meet the story and the standards, and
  nothing more.
- It requires **no judgment call you have not already made** in this PR: do not
  invent a new validation policy, error message, or security control; reuse the
  pattern already present nearby.
- You would make the identical edit if the author (you, earlier) were watching
  and said "just fix it".

Security-control choices, schema or changelog changes, API contract changes,
architecture or boundary changes, PR splits, redundant tests, and anything where
two plausible fixes disagree are never auto-fixed: the report explains what is wrong and why
it needs a decision.

**Applying fixes:**

1. Get onto the PR's head branch at its current head (check out or use a
   worktree; stash unrelated local changes first and restore them after).
2. Make the edits per finding.
3. **Verify with the repo's own gate** before committing: confirm each item in
   `Gate prerequisites`, unless it is `none`, then run `Gate commands` in order. Confirm coverage has not dropped below its previous figure, not just above
   the stack rule's figure (`rules/stack/<Stack rule>.md` `## Coverage`,
   `rules/shared/quality-assurance.md`). If a fix fails the gate, revert that
   edit and report the finding as unfixed, with what you tried.
4. Commit as a **new commit** with the `commit` skill (note in the
   body that it was caught in self-review). Plain `git push` to the PR's
   head branch.
5. Record the new head SHA for the report.

## Report format

```
### PR <number>: <title>  (preflight)
<base> → <head>  •  <files> files (+<adds>/−<dels>, <n> generated)  •  CI: <passing/failing>
Spec: <ticket id and the spec file in `Specs folder` | "no Jira story — <reason>" | "no Jira link — add one before requesting review">
Size: <within budget | over the guide, accepted in the spec: <n> non-generated lines — <reason from the Size cell> | over budget: <n> non-generated lines — split at <boundary> before requesting review>
Reviewed: <n> of <m> files in full  (skimmed: <files — reason>; not reviewed: <generated snapshots, lock files>)
Lenses: <applied>  (scoped out: <lens — reason>)
<Pushed fix commit <short-sha> for <N> finding(s). — omit if nothing was fixed>

### Acceptance criteria
| Criterion (from the spec or story) | Evidence in this PR                     | Status                                       |
| ---------------------------------- | --------------------------------------- | -------------------------------------------- |
| <AC as written>                    | <test name, or step N of How to test>   | met / not met / not verifiable from the diff |

### Blocking (in spec)
1. [FIXED] <file>:<line> [<lens>] [confirmed — <how>] <What was wrong and what the fix changed.>
2. [NEEDS MANUAL FIX] <file>:<line> [<lens>] [confirmed — <how> | from reading] <What is wrong and why it needs your decision.>

### Non-blocking (in spec)
1. <file>:<line> [<lens>] <One sentence.>

### Suggested new stories (out of scope for this PR)
1. <Draft story title>
   <Why it's valuable, where the issue lives.>
   Impact if not addressed: <concrete consequence — risk, cost, or missed benefit.>

### Toolkit drift (this repo, not this PR)
1. <finding line, as the script printed it>

### Verdict
<one of:>
- "Ready to request review — no blocking findings."
- "Fixed <N> finding(s) (commit <short-sha>, pushed) — ready to request review."
- "Fixed <N> of <M>; <M−N> need manual attention before requesting review."
- "Not ready: <N> blocking finding(s), none safely auto-fixable."
Human review focus: <two or three places where the reviewer's judgement is needed — paste into the PR description>
```

Omit the "Acceptance criteria" section for Dependabot, docs-only and tiny PRs,
and say so in the `Spec:` line. If some findings were fixed and others weren't,
report both plainly — never imply everything is resolved when it isn't.
Omit the "Toolkit drift" section when the drift check exits 0 and prints nothing.

## Anti-patterns

- Posting anything to the PR record on GitHub. This skill reports in chat and
  pushes at most one plain fix commit.
- Running it on a PR that is not yours.
- Fixing something out of spec because it seemed valuable; that is a story
  suggestion, not a commit.
- Fixing a finding you have not confirmed, or labelling one `confirmed` without
  having reproduced it.
- Touching an artefact matched by `Frozen artefacts` or a delivered spec to
  clear a finding.
- Fixing a toolkit drift finding, or counting it as blocking.
- Merging or removing a redundant test: the finding is reported, and the
  author decides.
- Amending, rebasing, or force-pushing; skipping hooks; pushing anywhere but
  the PR's own head branch.
- Claiming a finding is fixed without the full gate passing on the change.
- Treating a skipped or failed lens as a clean pass, claiming full coverage of
  files you skimmed, or padding findings to look thorough.
