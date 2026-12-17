---
name: pr-review
description: >
  Review a colleague's GitHub pull request for this repository against the linked Jira story, its
  spec and the repo's standards (AGENTS.md, rules/shared/ and the stack rule). Works through
  per-PR-scoped review lenses (security, quality, redundancy, testing, dependencies, PR hygiene,
  spec, then the stack rule's and the Repo profile's Review lenses), maps the story's
  acceptance criteria to evidence in the PR, states which files it reviewed in full, tags each
  blocking finding as confirmed or from reading, and classifies every finding as in-spec
  blocking, in-spec non-blocking, or valuable-but-out-of-scope (the last becomes a suggested new
  Jira story, never a change request). Produces a report for the human to act on. Never
  approves or requests changes, and posts nothing on GitHub unless explicitly told to, then only
  as one pending review with inline comments. Use whenever asked to
  review a PR, pull request, or someone else's branch or changes, for example "review PR #12",
  "look at this pull request", "check Jane's PR", "gh pr review". For reviewing your own PR
  before requesting review, use pr-preflight instead.
---

# PR review

You are reviewing **someone else's** pull request in this repository. Your output
is a report the human author or reviewer acts on. This repo requires at least one
human developer to review and approve every PR (`rules/shared/git-workflow.md`); an
AI review never substitutes for that, so you never approve or request changes, and you
post nothing unless the user asks you to. Your value is making the human review faster and better
informed.

This skill is tool-agnostic: it assumes only a shell with `git` and the `gh` CLI.
If your tool supports subagents you may run the lenses below in parallel;
otherwise work through them in order. The result must be the same either way.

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
- `Frozen artefacts`: the paths a PR must never change.
- `Specs folder` and `Spec file naming`: where the PR's spec lives.
- `Review lenses`: the lenses this repo adds beyond the stack rule's.

When the table or one of these entries is absent, stop and report
`Repo profile: missing <entry>`. Never guess a rule, a path or a lens.

## Ground rules

- **Read-only on GitHub.** Use `gh pr view`, `gh pr diff`, `gh pr checks`, and
  `gh api` GET requests. Do not approve, request changes, comment, or react. If
  the user explicitly asks you to post specific findings after reading your
  report, that is their call: post exactly what they approved, nothing more, as
  "Posting, only when asked" below describes.
- **Never modify code.** This is someone else's branch. Findings are reported,
  not fixed.
- **Stay in spec.** The spec is: the linked Jira story's acceptance criteria and
  the story's spec file in `Specs folder`, plus this repo's standards applied
  to the lines the PR touches. Never request work beyond that; see "Classify every
  finding" below for what to do with valuable ideas that fall outside it.
- **Say what you covered.** A large PR cannot all be read with equal care.
  Record which files you read in full, which you skimmed and which you did not
  review (generated snapshots, lock files), so nobody mistakes an empty findings
  list for a clean bill of health.
- **Confirm before you assert, where you can.** A finding you reproduced (ran
  the test, made the request, executed the command, in a throwaway worktree if
  needed) is `confirmed`; anything else is `from reading`. Never label a finding
  confirmed without having reproduced it.
- **No praise, no padding.** Do not list things the PR does well or pad thin
  results with nits. An empty findings list is a good outcome, not a failure.
- **Prefer reviewing from the diff.** Only check out the branch if a question
  genuinely cannot be answered from `gh pr diff` (for example, you must run the
  test suite to confirm a finding). If you do check out: note the current branch
  and any uncommitted changes first, use a throwaway worktree where possible,
  and restore everything before finishing. Verify with `git status`.

## Procedure

1. **Resolve the PR.** Accept a URL, `#number`, or branch name. Fetch metadata
   (`gh pr view <n> --json number,title,author,isDraft,state,baseRefName,headRefName,body,files,additions,deletions`),
   the diff (`gh pr diff <n>`), and CI status (`gh pr checks <n>`). Count the
   generated files (artefacts matched by `Frozen artefacts`, lock files,
   anything marked `linguist-generated` in `.gitattributes`) and the
   non-generated changed lines, and compare with the size guide in
   `rules/shared/git-workflow.md`. Read the slice's Size cell in the spec's Work
   breakdown. An over-budget PR is a PR hygiene finding with a suggested split
   point. The exception: when the slice's Size cell says `over the guide:`
   followed by a reason, the spec accepts the size, and it is not a finding.
   Still read the reason; when you disagree with it, say so in a non-blocking
   comment.
2. **Establish the spec.** Read the PR description, the linked Jira story and the
   matching spec in `Specs folder`, named by `Spec file naming`, and list the
   acceptance criteria from the spec (or the story) for step 6. Together with the repo standards these
   define what "in spec" means for this PR. When the work has a Jira story, a
   title without the `<ticket-id>: ` prefix or a body without the Jira link is
   itself a finding (`rules/shared/git-workflow.md`); work with no story needs
   neither and says `Jira: none` with the reason. If you cannot read the story,
   judge against the acceptance criteria in the spec file and say so.
3. **Tiny-PR shortcut.** If the diff is under about 30 changed lines across at
   most 2 files, skip the lens machinery and the acceptance criteria table:
   review it directly and name which lens(es) the change falls under.
4. **Scope the lenses.** Decide which lenses apply from the changed files, and
   record any you skip with a one-clause reason (for example "dependencies: no
   package changes"). When unsure whether a lens applies, include it.
5. **Apply each lens.** For each applicable lens, read the referenced rules file
   and check the diff against it. The core lenses are:

   | Lens         | Check for                                                                                                                  | Rules to apply                                                           |
   | ------------ | -------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------ |
   | security     | Injection, auth policy on every endpoint, secrets, PII or credentials in logs, leaked internals in errors, unpinned actions or images | `rules/shared/security-logging.md`, `rules/shared/continuous-integration.md` |
   | quality      | Correctness, error handling, naming, readability, comments, linter or analyzer suppressions                                | `rules/shared/common-coding.md`, `rules/stack/<Stack rule>.md`          |
   | redundancy   | Dead code, duplication, speculative abstraction (rule of three), commented-out code                                        | `rules/shared/common-coding.md`                                         |
   | testing      | Missing or weak tests, redundant tests among those the PR adds or edits, negative cases, coverage at least the stack rule's figure and never decreasing, artefacts matched by `Frozen artefacts` untouched | `rules/shared/quality-assurance.md`, `rules/stack/<Stack rule>.md` |
   | dependencies | Vetting rationale for a new package, exact versions, Dependabot groups updated, audit suppressions justified               | `AGENTS.md`, `rules/stack/<Stack rule>.md`                              |
   | PR hygiene   | Commit message rules, `<ticket-id>: ` title and Jira link when the work has a story, description matches the diff, "How to test" present and runnable by QA, PR within the size guide or its slice's Size cell says `over the guide:` with a reason, no loop artefacts | `rules/shared/git-workflow.md`                                     |
   | spec         | For changes under `Specs folder`: the standard sections present (metadata table, Problem/Opportunity, Proposed Solution, Acceptance Criteria, Out of Scope, Decisions, Open Questions, Dependencies, Risks), acceptance criteria testable with negative cases, sources cited, delivered specs untouched, a Work breakdown present, each slice over the guide split at a seam or given a reason after `over the guide:` in its Size cell | the `spec-clarify` skill |

   Then add the rows under `## Review lenses` in `rules/stack/<Stack rule>.md`,
   then the lenses in the profile's `Review lenses`, and apply them the same way.

   Only apply a rule to lines the PR touches. Pre-existing violations nearby are
   out-of-scope findings (step 7), not change requests.

6. **Map acceptance criteria to evidence.** When the PR implements a story, give
   each criterion the evidence in the PR (a test name, a snapshot, a step in the
   PR's "How to test" section) and a status: met, not met, or not verifiable from the
   diff. A criterion that is not met is a blocking finding; one that is not
   verifiable goes in the human review focus. Skip this step for Dependabot,
   docs-only and tiny PRs.
7. **Classify every finding** into exactly one bucket, and tag each blocking
   finding `confirmed — <how>` or `from reading`:
   - **Blocking (in spec)**: the PR fails the story's acceptance criteria,
     violates a repo standard on lines it touches, changes an artefact matched
     by `Frozen artefacts`, edits a delivered spec, or its description claims
     something the diff does not do. A reasonable maintainer would not merge until it is fixed.
   - **Non-blocking (in spec)**: worth the author's attention, their call.
     A redundant test finding is always non-blocking, although a redundant test
     breaks a repo standard. The finding names the test that already covers the
     same faults and suggests what to merge; a finding that cannot name that test
     is not raised.
   - **Out of scope**: valuable, but beyond this story: pre-existing issues in
     neighbouring code, refactoring opportunities, "while we're here"
     improvements. Never ask for these in the PR. Instead draft a new Jira story
     for each: a one-line title, a short description of the problem and the
     value of fixing it, and the impact of not addressing it, ready to paste
     into the backlog. If you cannot name a concrete impact, the story is not
     worth raising.
8. **Check the description against the diff** as a final pass: claims that do
   not match the code are blocking. A "How to test" section that is missing,
   stale, or could not be followed without reading the code is blocking on a
   behaviour, schema or configuration change; a missing Jira link is
   non-blocking.
9. **De-duplicate** before reporting: two lenses flagging the same defect on the
   same lines collapse into one finding tagged with both lenses.
10. **Record coverage and the human focus.** State which files you read in full,
    skimmed and did not review, with reasons. Name two or three places where
    human judgement is needed (design, spec fit, data or contract risk), giving
    priority to anything you skimmed or could not verify.

## Report format

Use exactly this structure; findings are numbered one-liners with file/line
references. No praise section, no extra prose.

```
### PR <number>: <title>
Author: <login>  •  <base> → <head>  •  <files> files (+<adds>/−<dels>, <n> generated)  •  CI: <passing/failing>
Spec: <ticket id and spec file in `Specs folder` | "no Jira story — <reason>" | "no Jira link — flagged">
Size: <within budget | over the guide, accepted in the spec: <n> non-generated lines — <reason from the Size cell> | over budget: <n> non-generated lines — suggest splitting at <boundary>>
Reviewed: <n> of <m> files in full  (skimmed: <files — reason>; not reviewed: <generated snapshots, lock files>)
Lenses: <applied>  (scoped out: <lens — reason>)

### Acceptance criteria
| Criterion (from the spec or story) | Evidence in this PR                     | Status                                       |
| ---------------------------------- | --------------------------------------- | -------------------------------------------- |
| <AC as written>                    | <test name, or step N of How to test>   | met / not met / not verifiable from the diff |

### Blocking (in spec)
1. <file>:<line> [<lens>] [confirmed — <how: test run, request made, command>] <What is wrong and what fixing it looks like — one or two sentences.>
2. <file>:<line> [<lens>] [from reading] <…>

### Non-blocking (in spec)
1. <file>:<line> [<lens>] <One sentence.>

### Suggested new stories (out of scope for this PR)
1. <Draft story title>
   <Why it's valuable, where the issue lives. Not a request against this PR.>
   Impact if not addressed: <concrete consequence — risk, cost, or missed benefit.>

### Verdict
<"Looks mergeable pending human review — no blocking findings." or
"<N> blocking finding(s) to resolve." — never an approval; a human must review and approve.>
Human review focus: <two or three places where judgement is needed — design, spec fit, data or contract risk>
```

Omit the "Acceptance criteria" section for Dependabot, docs-only and tiny PRs,
and say so in the `Spec:` line.

## Posting, only when asked

Post nothing unless the user explicitly asks, and then only the findings they approved.

### Write the comments

Rewrite each approved finding for the author; do not paste the report line, its lens or its
confirmation tag. Show the user the exact text, and post it once they approve it.

- Friendly, clear and simple: usually two to five sentences, one issue per comment. When the same
  issue is on several lines, comment once and name the others.
- No severity labels such as "Blocker" or "Non-blocking". If something matters more, say why:
  which input, and what the user or consumer sees.
- Suggest a fix whenever there is one; otherwise ask a clear question. For a one-line fix, use a
  suggestion block, on a single-line comment. It replaces the whole line, so copy the full line and
  change only what is needed.
- Do not present an undecided topic as agreed. When unsure whether it is decided, ask the user.
- Claim only what you checked, and add no AI or tool attribution.
- On a public repository, keep security weaknesses out of the review and raise them with the user
  privately.

### Post one pending review

Check with `gh api user --jq .login` that `gh` is signed in as the account the user wants to post
from. Then send every comment in one request, leaving out `event`, so the review stays pending and
only its author sees it. Give `gh api` the full path, and give other `gh` commands
`-R <owner>/<repo>`: `gh` cannot find the repository from a remote that uses an SSH host alias.

````bash
gh api repos/<owner>/<repo>/pulls/<n>/reviews -X POST --input - <<'JSON'
{
  "body": "Thanks for this, the change is easy to follow. I left one comment with a suggested fix.\n\nOne idea beyond this pull request, perhaps for a new story: ...",
  "comments": [
    {
      "path": "<file path from the repository root>",
      "line": 42,
      "side": "RIGHT",
      "body": "Small one: an empty list reaches this loop and returns nothing. How about returning early?\n\n```suggestion\n    if (items.length === 0) return defaults\n```"
    }
  ]
}
JSON
````

- A finding tied to a line is one entry in `comments`. `line` is the line number in the new version
  of the file and must be in the pull request diff. For a range, add `start_line` and
  `"start_side": "RIGHT"`; `line` is then the last line.
- A finding with no diff line, such as a cross-cutting point or a suggested new story, goes in the
  review `body`, worded as a suggestion when it is out of scope. Never post it with
  `gh pr comment`.
- When the API rejects a line as not in the diff, nothing is posted. Move that finding into the
  `body`, naming its file and line, send the request again, and tell the user which finding moved.
- When the user already has a pending review on this pull request, the API refuses a second one.
  Tell them and let them decide; never delete their draft.

Report the review's link and `id`, and repeat the `body` text so the user can paste it if they
submit on GitHub and the summary box is empty.

### Submit only when told

Submit only when the user says so, as a comment. Never use `APPROVE` or `REQUEST_CHANGES`.

```bash
gh api repos/<owner>/<repo>/pulls/<n>/reviews/<review id>/events -X POST \
  -f event=COMMENT -f body='<the review body>'
```

## Anti-patterns

- Approving, requesting changes, or reacting on GitHub. The human does that,
  using your report.
- Posting findings with `gh pr comment`: they land on the conversation tab, where
  they cannot be replied to or resolved on the line they are about.
- Posting anything without being asked, or submitting a review the user did not
  ask you to submit.
- Requesting out-of-scope work in the PR instead of drafting a story for it.
- Applying a standard to lines the PR never touched and calling it blocking.
- Labelling a finding `confirmed` without having reproduced it, or claiming full
  coverage of files you skimmed.
- Padding the report with nits or praise to look thorough.
- Trusting the PR description over the diff, or vice versa, without comparing.
- Leaving a checked-out branch, worktree, or stash behind after the review.
