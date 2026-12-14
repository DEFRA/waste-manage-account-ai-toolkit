# Drift check on consuming repos

| | |
|---|---|
| Type | Improvement (tooling). A new script reports where a consuming repo restates a rule the toolkit owns, and where its pull request template lacks a part of the toolkit's template. The session-start hook and `pr-preflight` run it and pass the result on as a warning. Nothing edits a consuming repo, nothing blocks, and no rule, template or other skill changes. |
| Priority | P3. Nothing is blocked. Drift grows slowly, one toolkit change at a time, and today it is found only when someone compares files by hand. |
| Parent | None. No Jira story. |
| Risk | Low (see Risks) |
| Source | The author's request and decisions, 8 December 2026. Local checkouts of the consuming repos, read on 8 December 2026. `hooks/session-start.sh`, `tests/hook.bats`, `skills/pr-preflight/SKILL.md`, `templates/PULL_REQUEST_TEMPLATE.md`, `.github/PULL_REQUEST_TEMPLATE.md`, `verify.sh`, `rules/stack/shell-markdown.md` and `specs/0004-toolkit-updates-itself.md`, read on 8 December 2026. Claude Code hooks documentation (SessionStart, JSON output), read on 8 December 2026. |

## Problem/Opportunity

The toolkit owns the shared rules and the common pull request template. A consuming repo keeps
only what is particular to it: its `AGENTS.md`, its constraints file and its own copy of the pull
request template, completed for the repo. Two kinds of drift follow, and nothing reports either:

1. **A restated rule.** A line in a repo's `AGENTS.md` or constraints file repeats a rule the
   toolkit owns, such as the size guide's figure or how a spec is sliced. When the toolkit
   changes the rule, the repo's line stays, and because the repo's files win over the toolkit's,
   the old rule wins. `specs/0006-slice-by-behaviour.md` changed the slicing rules on
   2 December 2026; any repo that restated the old ones still follows them.
2. **A stale pull request template.** `.github/PULL_REQUEST_TEMPLATE.md` is a copy, made when
   the repo was onboarded. A part the toolkit adds later never reaches it. Spec 0006 left this
   open on purpose: "Their `.github/PULL_REQUEST_TEMPLATE.md` may take the new `Size:` comment
   when they next touch it." Nothing tells them when that is.

**What is in place.** Checked on 8 December 2026:

- Only a repo whose `AGENTS.md` has a `## Repo profile` section is onboarded: the hook exits
  for any other. Two consuming repos are onboarded; two more still carry their own copies of
  the rules and restate the slicing rules and the size guide's figure.
- One onboarded repo's constraints file points at the toolkit for slicing ("How a spec's work
  is sliced ... is the skill's and the toolkit's rule"). That is a pointer, not a restatement,
  and must not be reported.
- Template drift seen in the checkouts: the `Size:` line without "or: over the guide, accepted
  in the spec: <reason>" in three repos; `**Environment:**` and `**Preconditions:**` replaced by
  other fields in one; extra fields a repo added; and the repo's own text inside the placeholder
  comments everywhere, which is what the template asks for.
- This repo's own `.github/PULL_REQUEST_TEMPLATE.md` has every heading, labelled field and
  owned phrase of `templates/PULL_REQUEST_TEMPLATE.md`, and rewords five of its seven checklist
  items for a repo of scripts and Markdown.
- `hooks/session-start.sh` prints one JSON object whose `additionalContext` is
  `shared-instructions.md`. It runs in Claude Code only: Codex plugin hooks are off (spec 0004,
  "What is in place" item 8). `pr-preflight` runs in both tools.
- There is no root `scripts/` folder. `check_shell_scripts` in `verify.sh` runs `shellcheck` on
  `install.sh`, `verify.sh`, `hooks/*.sh` and `skills/*/scripts/*.sh`.

The Manage Account team benefits: a developer in a consuming repo learns that a line there is
out of step with the toolkit, at the start of a session or before asking for review, and fixes
it in that repo's next pull request. Success is that a restated rule or a missing template part
in an onboarded repo is reported in both tools, with the file and the line, and that a repo
with neither hears nothing.

## Proposed Solution

### The script

A new `scripts/check-consumer.sh`, in a new root `scripts/` folder, because the hook and a skill
both run it. It only reads.

```text
Usage: check-consumer.sh [<repo folder>]
```

- `<repo folder>` defaults to the current folder. The toolkit folder is the parent of the
  script's own folder, so the script needs no environment variable and runs the same from the
  Claude Code plugin cache and from a Codex install.
- A path that is not a folder: `check-consumer.sh: <path> is not a folder` on standard error,
  exit 2. An unknown flag or a second argument: the usage line on standard error, exit 2.
- A folder with no `AGENTS.md`, or whose `AGENTS.md` has no `## Repo profile` heading: nothing
  printed, exit 0. The test is the hook's own (`^## Repo profile[[:space:]]*$`).
- Otherwise: one line per finding on standard output, and exit 0 whether or not there are
  findings. The script warns; a caller never branches on its status.
- Paths in a finding are relative to the repo folder.
- It needs only Bash, `grep` and `awk`, in forms macOS and Ubuntu both run.
- The script, its output and the `pr-preflight` text that runs it name no AI coding tool: the
  check is the same whichever tool the developer uses. Only the session-start hook belongs to
  one tool.

### Restated rules

The script reads two files: `AGENTS.md`, and the constraints file, which is the target of the
first Markdown link under the `## Constraints` heading of `AGENTS.md`. When that section or its
link is absent, or the linked file does not exist, only `AGENTS.md` is read; that is not a
finding.

Every line of each file is matched, ignoring case, against the patterns in the array
`RESTATED_RULE_PATTERNS` at the top of the script:

| Pattern | Matches |
|---|---|
| `800` as a whole number | `800`, `about 800 lines`; not `8000`, `1800` or `8001` |
| `size guide` | the phrase |
| `work breakdown` | the phrase |
| `split by` | the phrase |
| `stays one spec` | the phrase |

A line that matches gives one finding per pattern it matches:

```text
doc/constraints.md:160: restates a toolkit rule (matches 'size guide')
```

There is no marker that silences a line. A false hit is fixed in the toolkit, by narrowing or
removing the pattern, in a pull request that adds the line as a negative test case.

### Pull request template

The script reads the path in the `Pull request template` entry of the Repo profile and compares
that file with `templates/PULL_REQUEST_TEMPLATE.md` in the toolkit folder. The comparison is by
structure, not by line. It reports only a part of the toolkit's template that the repo's
template lacks; anything the repo adds (a field, a heading, a checklist item) is never reported.

| Part | Taken from | The repo's template has it when |
|---|---|---|
| Heading | every heading line of the toolkit's template, read when the script runs | a line outside a comment equals it, ignoring trailing spaces |
| Labelled field | the array `OWNED_FIELDS` in the script: `Jira:`, `Spec:`, `Size:`, `**Environment:**` and `**Preconditions:**` | a line outside a comment starts with the label |
| Owned checklist item | the array `OWNED_CHECKLIST_ITEMS` in the script: ``- [ ] Size counted and given on the `Size:` line above`` and `- [ ] Full gate run locally:` | a line outside a comment starts with the item's text |
| Owned phrase | the array `OWNED_PHRASES` in the script: `over the guide, accepted in the spec` | the phrase is anywhere in the file, inside a comment or not |

A comment is an HTML comment, `<!-- ... -->`, on one line or several. Text inside a comment is
the repo's to write and is ignored, except that an owned phrase is looked for there too, because
the toolkit's template holds its phrases inside comments. The other five checklist items of the
toolkit's template are the repo's to word and are not compared.

One finding per missing part:

```text
.github/PULL_REQUEST_TEMPLATE.md: lacks the heading '### Not covered'
.github/PULL_REQUEST_TEMPLATE.md: lacks the field '**Environment:**'
.github/PULL_REQUEST_TEMPLATE.md: lacks the checklist item '- [ ] Full gate run locally:'
.github/PULL_REQUEST_TEMPLATE.md: lacks 'over the guide, accepted in the spec'
```

When the Repo profile has no `Pull request template` entry, or the file it names does not exist,
the script prints one line, `AGENTS.md: Repo profile has no 'Pull request template' entry; the
template was not checked` or `<path>: not found; the template was not checked`, and carries on.

### Session-start hook

`hooks/session-start.sh`, after it has read `shared-instructions.md`, runs
`scripts/check-consumer.sh` on the project folder. When the script prints findings, the hook adds
this paragraph to the end of `additionalContext`:

```text
Toolkit drift check: the lines below are what the toolkit's check reports for this repo. Tell
the developer once, in your first reply of this session, and change nothing yourself unless
asked:
<the lines the script printed, one per line>
```

- The paragraph says only that the check reports the lines; each line says what it found. So it
  is as true for a "was not checked" line as for a restated rule or a missing template part, and
  the hook passes every line on unchanged.

- At most 20 findings are added; when there are more, a last line says `and <n> more: run
  scripts/check-consumer.sh in the toolkit folder to see them all`.
- With no findings, the hook's output is what it is today.
- When the script is missing, fails or exits non-zero, the hook still prints the shared
  instructions without the paragraph and exits 0. A drift check never costs a session its rules.
- The warning goes to the tool's context only. The hook prints no `systemMessage`, so nothing
  new appears on screen at every session start.

### pr-preflight

`skills/pr-preflight/SKILL.md` gains a step 9 in "1. Review": run
`"$TOOLKIT_ROOT/scripts/check-consumer.sh"` on the repo's folder and copy what it prints into
the report. This is how Codex gets the warning.

- The report format gains a section after "Suggested new stories", left out when the script
  prints nothing:

  ```
  ### Toolkit drift (this repo, not this PR)
  1. <finding line, as the script printed it>
  ```

- A drift finding is about the repo, not the pull request: it is never blocking, never fixed by
  the skill, never a suggested story and never changes the verdict, also when the pull request
  touches the file it names.
- When the script is missing or exits non-zero, the section says `not checked: <reason>` and the
  preflight carries on.
- "Anti-patterns" gains: fixing a drift finding, or counting it as blocking.
- `skills/pr-preflight/README.md`: "What happens" and "What you get" name the drift section.

### Repo files and verification

- `verify.sh`:
  - `check_shell_scripts` also covers `scripts/*.sh`.
  - a new check, `check_drift_check_is_called`, fails with a message naming the file when
    `hooks/session-start.sh` or `skills/pr-preflight/SKILL.md` does not hold
    `scripts/check-consumer.sh`, so neither tool loses its path to the check unnoticed.
- `tests/check-consumer.bats` is new; `tests/hook.bats` and `tests/verify.bats` gain cases.
- `AGENTS.md`: `Test projects` gains `tests/check-consumer.bats`: `scripts/check-consumer.sh`;
  the layout block gains `scripts/`.
- `doc/constraints.md`, under Code: a script that the hook and a skill both run lives in the
  root `scripts/` folder; a script only one skill runs stays in that skill's `scripts/` folder.
- `README.md`: a short "Drift check" section after "Change control": what is reported, where a
  developer sees it in each tool, how to run the script by hand, and that a false hit is fixed
  in the toolkit's pattern list.

### Work breakdown

Four pull requests, one per seam: the script with its first check, the second check, and one for
each caller, because each is reviewed with its own question (are the patterns narrow enough; is
the structure comparison right; can the hook still never fail; does preflight stay non-blocking).
Criterion 23 holds for every slice.

| Slice | Work | Criteria | Size | Verified by |
|---|---|---|---|---|
| 1 | "The script" and "Restated rules": `scripts/check-consumer.sh` with its arguments, the onboarded test and `RESTATED_RULE_PATTERNS`; `tests/check-consumer.bats`; `scripts/*.sh` in `check_shell_scripts`; the `AGENTS.md` and `doc/constraints.md` lines. Stops before the pull request template. Interim: nothing runs the script yet, and it reports restated rules only; slice 2 adds the template, slices 3 and 4 the callers. | 1 to 9 | well within the guide | Script behaviour: `tests/check-consumer.bats` holds the full cases, criteria 1 to 8. The `shellcheck` glob: `tests/verify.bats`, criterion 9. No level above: bats on the script is the only level this repo has. |
| 2 | "Pull request template": the structure comparison, `OWNED_FIELDS`, `OWNED_CHECKLIST_ITEMS` and `OWNED_PHRASES` in `scripts/check-consumer.sh`. Interim: still nothing runs the script. | 10 to 16 | well within the guide | `tests/check-consumer.bats` holds the full cases, criteria 10 to 16, on fixture templates built from a copy of `templates/PULL_REQUEST_TEMPLATE.md`. |
| 3 | "Session-start hook": the call and the paragraph in `hooks/session-start.sh`; the README's "Drift check" section. Interim: Claude Code warns, Codex does not until slice 4. | 17 to 21 | well within the guide | `tests/hook.bats` holds the full cases, criteria 17 to 21, run against the real script: that is the wiring case. The three tests it has today pass unedited. The manual check in Notes for what Claude Code does with the paragraph. |
| 4 | "pr-preflight": step 9, the report section and the anti-pattern in `skills/pr-preflight/SKILL.md`; its README; `check_drift_check_is_called` in `verify.sh`. | 22 | well within the guide | `tests/verify.bats`: criterion 22. The skill's text is read by a person: the manual checks in Notes, in Claude Code and in Codex. |

## Acceptance Criteria

`scripts/check-consumer.sh <fixture repo>`, in `tests/check-consumer.bats`. An onboarded fixture
is a folder whose `AGENTS.md` has a `## Repo profile` section and a `## Constraints` section that
links to `doc/constraints.md`:

- [ ] 1. For a constraints file with one line for each of the five patterns, in any letter case, it prints one line per hit, `doc/constraints.md:<line>: restates a toolkit rule (matches '<pattern>')`, and exits 0.
- [ ] 2. A matching line in `AGENTS.md` is reported the same way, with `AGENTS.md:<line>`.
- [ ] 3. Negative: an onboarded fixture with no matching line prints nothing and exits 0.
- [ ] 4. Negative: lines holding `8000`, `1800` or `8001`, and the pointer line "How a spec's work is sliced is the toolkit's rule", give no finding.
- [ ] 5. Negative: a folder with no `AGENTS.md`, or with an `AGENTS.md` that has no `## Repo profile` heading, prints nothing and exits 0, also when its files hold a pattern.
- [ ] 6. Negative: a path that is not a folder exits 2 with `is not a folder` on standard error; an unknown flag or a second argument exits 2 with the usage line.
- [ ] 7. Negative: when `## Constraints` is absent, has no link, or links to a file that does not exist, `AGENTS.md` is still checked, nothing is printed about the constraints file and the exit status is 0.
- [ ] 8. After a run with findings, every file of the fixture is byte for byte what it was.

`verify.sh`, on a copy of the repo in `tests/verify.bats`:

- [ ] 9. It fails, naming the script, when a file in `scripts/` has a `shellcheck` problem.

The pull request template, in `tests/check-consumer.bats`, on an onboarded fixture whose Repo
profile names `.github/PULL_REQUEST_TEMPLATE.md`:

- [ ] 10. A template that is the toolkit's with the repo's own text in every comment, an added `**Credentials:**` field, an added heading and added checklist items, and the five unowned checklist items reworded, gives no finding.
- [ ] 11. A template without one of the toolkit's headings prints `<path>: lacks the heading '<heading>'`.
- [ ] 12. A template without one of the five labelled fields in `OWNED_FIELDS` prints `<path>: lacks the field '<label>'`.
- [ ] 13. A template without an owned checklist item prints `<path>: lacks the checklist item '<item>'`, and one without the owned phrase prints `<path>: lacks 'over the guide, accepted in the spec'`.
- [ ] 14. Negative: a heading, a labelled field or an owned checklist item that appears only inside an HTML comment, on one line or across several, is reported as lacking.
- [ ] 15. Negative: with no `Pull request template` entry in the Repo profile, or an entry naming a file that does not exist, it prints the one "was not checked" line, still prints the restated-rule findings, and exits 0.
- [ ] 16. Run on a copy of this repo, it prints nothing: the toolkit's own `AGENTS.md`, `doc/constraints.md` and `.github/PULL_REQUEST_TEMPLATE.md` have no finding.

`hooks/session-start.sh`, in `tests/hook.bats`:

- [ ] 17. In an onboarded project with findings, the output is one valid JSON object whose `additionalContext` holds the shared instructions, then the "Toolkit drift check" paragraph, then each finding line.
- [ ] 18. Negative: in an onboarded project with no finding, `additionalContext` does not hold "Toolkit drift check".
- [ ] 19. Negative: when `scripts/check-consumer.sh` is missing from the toolkit folder, or exits non-zero, the hook exits 0 and prints the shared instructions without the paragraph.
- [ ] 20. With more than 20 findings, `additionalContext` holds the first 20 and a line `and <n> more`, with the right `<n>`.
- [ ] 21. When the only line the script prints is a "was not checked" line, `additionalContext` holds the paragraph and that line, and nothing in it says that the repo restates a rule or that its template lacks a part.

`verify.sh`, on a copy of the repo in `tests/verify.bats`:

- [ ] 22. It fails, naming the file, when `hooks/session-start.sh` or `skills/pr-preflight/SKILL.md` does not hold `scripts/check-consumer.sh`.

Every slice:

- [ ] 23. `./verify.sh` prints `PASS` and `bats tests/` passes, with every test that existed before the slice passing unedited.

## Out of Scope

- Any change to a consuming repo. The check reports; the repo's developers fix the line or the
  template in a pull request of their own.
- A GitHub Action that opens pull requests in consuming repos to bring them in line (see Open
  Questions).
- A marker in a consuming repo that silences a finding.
- A line diff of the template, a report of what a repo added to it, and the five checklist items
  the toolkit does not own.
- Repos that are not onboarded: with no Repo profile the script and the hook say nothing.
- Drift in the other copied files: the Repo profile's entries, `.claude/settings.json`,
  `CLAUDE.md`, the structure of the constraints file and the `.gitignore` entries.
- `pr-review` and `slice-deliver`. `slice-deliver` runs `pr-preflight`, so its report carries the
  drift section without a change to it.
- A message on screen at session start, and running the hook in Codex.
- Bringing this repo's own pull request template closer to `templates/`: it has no finding.

## Decisions

| Topic | Decision |
|---|---|
| Warn only | The check never edits a consuming repo and never blocks: the script exits 0 with findings, the hook only adds context, and a preflight finding is not blocking. Author, 8 December 2026. |
| Template comparison | By structure: headings, labelled fields, checklist items and phrases the toolkit owns. Not a line diff; the repo's text inside a placeholder comment is ignored. Author, 8 December 2026. |
| What counts as template drift | Only a part of the toolkit's template that the repo's lacks. What a repo adds is never reported. Author, 8 December 2026. |
| Checklist | Only the two items the toolkit's rules own are compared: the Size item and "Full gate run locally:". The others are the repo's to word, as this repo's own template words them. Author, 8 December 2026. |
| Restated rules | Narrow patterns held in the toolkit, starting with `800`, `size guide`, `Work breakdown`, `split by` and `stays one spec`. No marker silences a line; a false hit is fixed in the pattern list. Author, 8 December 2026. |
| Hook warning | In the tool's context only, with an instruction to tell the developer once in the first reply. No message on screen at every session start. Author, 8 December 2026. |
| Sync pull requests | A GitHub Action that opens them is out of scope, with an open question on the organisation's GitHub App or token. Author, 8 December 2026. |
| Slices | Four: the script with restated rules, the template check, the hook, `pr-preflight`. Author, 8 December 2026. |
| Tool-neutral | The script, its findings and the `pr-preflight` step name no AI coding tool and hold nothing particular to one: the toolkit is reusable and supports two tools for now. Author, 8 December 2026. |
| Where the script lives | The root `scripts/` folder, because the hook and a skill both run it. `rules/stack/shell-markdown.md` puts a script a skill runs in that skill's folder; `doc/constraints.md` records the case of two callers. Proposed by the skill and confirmed by the author, 8 December 2026. |
| Which files are read | `AGENTS.md`, the constraints file its `## Constraints` section links to, and the file the Repo profile's `Pull request template` names. No path is guessed: a missing link is skipped and a missing template entry is said. Proposed by the skill and confirmed by the author, 8 December 2026. |
| Exit status | 0 with or without findings; 2 for a wrong argument. Proposed by the skill and confirmed by the author, 8 December 2026. |
| Hook limits | At most 20 findings in the context; a failing script never stops the shared instructions loading. Proposed by the skill and confirmed by the author, 8 December 2026. |
| Review of the spec | Two points from the review of pull request DEFRA/waste-manage-account-ai-toolkit#18, 8 December 2026. The labelled fields are a fixed array, `OWNED_FIELDS`, like the checklist items and the phrases, so no one has to decide what counts as a label. The hook's paragraph says only that the check reports the lines below, so a "was not checked" line is passed on without a claim it does not support; criterion 21 pins that, and the later criteria are renumbered 22 and 23. Author, 8 December 2026. |
| Slice 1 fixtures in slice 2 | Criterion 15 makes an onboarded fixture with no `Pull request template` entry print a "was not checked" line, which slice 1's tests do not expect. Slice 2 therefore changes the fixtures, not the assertions: `write_onboarded_agents_md` in `tests/check-consumer.bats` writes the entry within its six header lines, so every line number stays, and copies the toolkit's template into the fixture; the one slice 1 test that writes its own `AGENTS.md`, the CRLF case, gains the entry and the template the same way. No assertion of a slice 1 test changes; criterion 23's "unedited" is read as that. The template's own path is resolved from the script's folder, like the toolkit folder. Proposed by the planning agent, as the option that changes no expected output, and confirmed by the author, 11 December 2026. |
| README in slice 3 | The README's "Drift check" section is written in slice 3, before `pr-preflight` runs the script. It says what slice 3 makes true: Claude Code gives the warning at session start, and in Codex a developer runs the script by hand. Slice 4 adds one sentence that names `pr-preflight` as where both tools give it. The hook runs the script with its standard error discarded, and treats a script that is not executable as missing. Proposed by the planning agent, as the option that never documents a step that does not yet exist, 11 December 2026. |
| Earlier specs | `specs/0006-slice-by-behaviour.md` left a consuming repo's template to take the new `Size:` comment "when they next touch it"; that stands, and this check is what tells them. `specs/0001-centralise-ai-skills-and-rules.md` decided that the hook loads the shared instructions; it still does, first and regardless of this check. Neither spec is edited. |
| Type, priority, risk | Improvement, P3, low. Proposed by the skill and confirmed by the author, 8 December 2026. |

## Open Questions

None blocking.

- For the sync pull requests left out of scope: which organisation-level GitHub App or token
  could open a pull request in each consuming repo, and who in DEFRA grants it? The repo's
  owner can ask the platform team. It decides whether a later spec is possible; it does not
  hold up this one.

## Dependencies

- `specs/0004-toolkit-updates-itself.md` is merged as a spec and not yet built (checked on
  `origin/main`, 8 December 2026: `templates/AGENTS.md` still names `~/.wma-ai-toolkit`). It
  changes how Codex gets the toolkit folder, not what is in it: the script finds the toolkit
  from its own path, so it works before and after. Whichever pull request merges later rebases.
- `pr-preflight` resolves `TOOLKIT_ROOT` as it does today.

## Risks

Low.

- **False hits.** `800` or `split by` can appear in a line that restates nothing, and there is
  no way to silence it in the repo. What keeps it tolerable: the patterns are few, they
  give no hit on this repo's `AGENTS.md` and `doc/constraints.md` or on the pointer line seen in
  an onboarded repo (8 December 2026), the warning never blocks, and a false hit is one small pull request here. If hits keep coming, the pattern
  goes.
- **Missed restatements.** A rule restated in other words is not found. The check is a net for
  the known phrases, not a proof of no drift; review still reads the constraints file.
- **A warning every session.** A repo that does not fix its drift is told at each session start
  and each preflight. It is in the tool's context only and asked for once per session; fixing
  the line ends it.
- **The hook must not break.** It now runs a second script at every session start in every
  onboarded repo. A missing or failing script is ignored (criterion 19), and the three existing
  hook tests pass unedited.
- **Context size.** Claude Code's documentation appears to cap a hook's `additionalContext` at
  about 10,000 characters; this could not be confirmed in the text. The shared instructions are
  about 2,500 and 20 findings add about 2,000. The manual check in Notes confirms the paragraph
  arrives.
- **Two tools.** Codex has no hook, so it warns only at preflight. The script uses `grep` and
  `awk` forms that macOS and Ubuntu both run.

## Notes

- Manual checks for the pull requests, since no test reads the skill's prose or the tool:
  - Slice 3: with `claude --plugin-dir .`, start a session in a scratch folder that has an
    onboarded `AGENTS.md` and a constraints line holding `size guide`: the first reply names
    the finding. In a folder without the line, nothing is said.
  - Slice 4: with `claude --plugin-dir .`, run `pr-preflight` on a pull request in a checkout
    with such a line: the report has the "Toolkit drift" section and the verdict does not count
    it. Repeat in Codex after `bash install.sh --dir .`.
- The spec is reviewed as its own pull request before the build.
- Branch: `consumer-drift-check`, with `-slice-<n>` for each slice.
