# A generic pre-refinement skill for Jira stories

| | |
|---|---|
| Type | Feature (tooling). Adds a `pre-refine` skill that reviews a Jira story before a refinement session and returns what must change, the open questions, and the story rewritten in a common template as a proposal. Only `spec-clarify`'s description changes among the existing skills. |
| Priority | P2. It improves story quality before refinement; nothing is blocked without it. |
| Parent | None. Jira: none, the work has no story. |
| Risk | Medium (see Risks) |
| Source | The `pre-refine` skill in `DEFRA/epr-manage-liabilities-documentation` (`.claude/skills/pre-refine/`: `SKILL.md`, `references/standards.md`, `scripts/jira.sh`, `scripts/repo.sh`), read on 1 December 2026. Refinement with the author, 1 December 2026. Review of pull request DEFRA/waste-manage-account-ai-toolkit#12 by Ibrahim Uylas, 1 December 2026, and the author's answers the same day. |

## Problem/Opportunity

Stories reach Manage Account refinement sessions with problems that surface later, in
development or test: scenarios a tester cannot mark pass or fail, one scenario covering several
behaviours or missing a Given, dependencies nobody declared, criteria made stale by a later
decision on a sibling story, missing negative cases, and a story, its API contract page and the
data model that disagree with each other (all seen on MAV-18). The session is then spent
discovering problems instead of deciding, and the BA rewrites the story by hand afterwards.

The EPR Manage Liabilities team solved the review half of this with a `pre-refine` Claude skill.
It reads a story and its neighbours (epic siblings, links, clones, unlinked stories on the same
subject), checks it against common ticket-quality problems and against the Government Service
Standard, the GOV.UK Design System and style guide, WCAG 2.2 AA and Defra standards, and returns a
tasklist for the BA or PO. It cannot be reused as it is: it names the PayCal repos, the EPR Jira
site and its custom field IDs, an EPR test repo in Azure DevOps, and assumes an internal Defra
service on a non-GOV.UK domain. It also leaves the rewriting to the BA and has no checks for API
stories, which are most of Manage Account's stories so far, with UI stories to come.

What is in place in this repo on 1 December 2026: five skills under `skills/`, none of which reads
Jira (`spec-clarify` asks the author to paste the story). The plugin exposes every folder under
`skills/` in Claude Code and, after spec 0004, in Codex, so a new skill folder needs no manifest
change. `verify.sh` checks each skill's front matter and that `skills/` holds none of its
`FORBIDDEN_TOKENS`. `spec-clarify`'s description triggers on "refine or clarify a ... story" and
`/clarify`, which a pre-refinement request would also match.

Success is that a BA, PO, QA or developer runs `pre-refine` on one or more story keys, from any
folder, and gets for each story: a verdict, at most five evidenced items to deal with, the open
questions, and the story rewritten in the template ready to paste once the questions are answered,
without the skill naming any one team's repos or Jira site.

## Proposed Solution

### The skill

A new folder `skills/pre-refine/`:

- `SKILL.md`: the agent-facing procedure, front matter `name: pre-refine` and a description that
  triggers on "pre-refine ABC-123", "is this story ready for refinement", "review this story
  before refinement" and "rewrite this story in the template", and says that turning a refined
  story into a spec is `spec-clarify`'s.
- `README.md`: for people, in the shape of the other skills' READMEs: when to use it, how to start
  it in each tool, what access it needs (a Jira login in a browser), what you get, and the
  template.
- `references/standards.md`: the standards reference (see Standards).
- `references/story-template.md`: the story template (see The story template).
- `examples/`: made-up stories with their expected findings (see Examples).

The skill is generic: it names no consuming repo, Jira site, project key, custom field, test repo
or service. It runs from any folder, inside or outside a repo, in Claude Code and in Codex, and
does not depend on a Repo profile, `AGENTS.md` or the session-start hook. Its steps:

1. **Read the target story in full**: description, acceptance criteria or scenarios wherever they
   are written, comments, links, status history and attachment names, and when the criteria were
   written. A story given as a rough idea, or a one-liner, still goes through every step; its
   verdict is Not ready and the rewritten story shows what it needs.
2. **Ask once for the team's sources**: where the team keeps its API contract pages, data model
   and decision records (Confluence pages, a docs repo, or none), unless the user has given them
   in this conversation. Read the ones the story touches, as Jira is read.
3. **Read the neighbours**: the parent epic's children that are in progress, in test, recently
   done or about the same endpoint, screen or journey (about five to ten); linked stories and a
   clone's source; one or two text searches on the story's key nouns over the last 60 days. Look
   for overlap, later decisions, research still running, sibling test failures and in-flight
   stories changing the same contract or journey.
4. **Run the checks** (see The checks).
5. **Standards**, from `references/standards.md`, only for a story that changes a screen, its
   content or its branding.
6. **Repositories**, only when the user asks (see Repositories).
7. **Write the output** (see Output).

### The story template

`references/story-template.md`, the shape the rewritten story takes and the checks aim at:

```markdown
**As a** <who>, **I want** <what>, **so that** <why>.

### Context
<What exists today, what triggered the story, links to the contract page, data model, design frame
and decision records it depends on.>

### Scenarios
1. <Name>
   **Given** <state>
   **When** <one action>
   **Then** <one observable outcome: for an API, the status and what comes back; for a screen, the
   exact text, destination and state>

### Out of scope
- <What is not in this story, and the story that owns it.>

### Links
- <Epic, related stories, contract page, data model, design frames, decision records.>

### Open questions
- <Question>? (<who answers: PO, UCD, Dev>)
```

Each scenario holds one behaviour; a scenario that needs "and" in its When or covers several
outcomes is split.

### The checks

Each item cites the check it came from, for example *(untestable scenario)*.

**Every story**, the EPR skill's checks, rewritten without its detail:

1. **Untestable scenario:** could a tester who was not at refinement mark each scenario pass or
   fail? One behaviour, a complete Given, one action, one observable outcome.
2. **Undeclared dependency:** stories that must land first or alongside, and whether they are
   linked; a migration, configuration change or feature flag the story needs.
3. **Moving requirement or design:** the rule, design or research behind it is not signed off, or
   the design is a screenshot or a whole file rather than a link to a specific frame.
4. **Stale or contradictory:** a sibling recorded a decision after these criteria were written; a
   sibling already delivers one of them; the story disagrees with the contract page, the data
   model, a decision record or itself.
5. **Missing states:** empty, error, zero, partial, cancelled, resubmitted, retry.
6. **Unclear scope edge:** no Out of scope line, or an excluded part with no story that owns it.
7. **Hidden behaviour or contract change:** what must stay the same, and which consumers change.
8. **Test environment and data:** the environment, data, roles and flags each scenario needs.
   A credential in a story or comment is flagged to be removed and rotated, never repeated.

**API stories**, from the gaps the team filled by hand on its API stories:

9. **Outcome not stated:** a scenario without the status and what comes back.
10. **Fields not named:** required and optional fields, and their formats, are not named.
11. **Missing negative cases:** unknown id, invalid input, not authorised, duplicate.
12. **Vague words:** a term such as "latest", "valid" or "the correct state" that the story does not
    define.

**Stories that change a screen:**

13. **No accessibility, performance or security line:** one line on each, or "not applicable".
    Not applied to a story that changes no screen.

The skill decides the story type from its content and says which it used. Links to specific
design frames are the spec for layout, so it does not ask for colours or sizes in the scenarios;
text, link destinations and behaviour in each state still need writing out.

### Reading Jira

The skill asks for the Jira site once when the user gives a bare key and no story URL, and builds
every story link from it. It reads Jira, in this order, using the first that works:

1. **Claude in Chrome**, when its tools are available: the user's own Chrome, already signed in.
2. **The built-in browser**, when its tools are available: it opens the Jira site and, if a
   sign-in page shows, asks the user to sign in there and waits.
3. **Pasting**: it asks the user to paste the story, its comments and the neighbours it names.
   Codex has no browser tools, so there it starts here.

In a browser it reads the Jira REST API's JSON pages for the story (`/rest/api/3/issue/<key>`
with the changelog) and for searches (`/rest/api/3/search/jql`), which the signed-in session can
open, and falls back to the story's page text. Confluence pages for step 2 are read the same way.
It never asks for a token in chat and never enters a password. The output names the way Jira was
read.

It only reads, unless the user asks in this conversation for a comment to be posted or the story
to be updated. Then it shows the exact text, waits for a yes, and posts with a call to Jira's REST
API from the signed-in tab, not by typing into the Jira editor:

1. check which account is signed in (`/rest/api/3/myself`) and say so;
2. post the comment, or update the description, with the REST API;
3. read it back and confirm it matches what was shown.

### Repositories

Off by default: a story is written for the BA and PO, not about code. When the user asks, for
example "pre-refine ABC-1 with code", or names a repo, the skill reads the repos the story names
or the current folder when it is a git repository, and asks which to read when neither gives one.
It answers only two questions:

- **Is this already true today?** The text, route, field or endpoint a scenario describes already
  exists.
- **Is the data there?** An endpoint or field already provides what a scenario shows.

It reads repos read-only with `gh` and `git`, in a shallow clone under
`${XDG_CACHE_HOME:-$HOME/.cache}/wma-pre-refine/repos/<owner>/<repo>`, never writing in the
current folder and never pushing. A finding about code goes to the questions for Dev, never into
the rewritten story. A repo it cannot reach gets a line `Not checked: <repo> (<how to get
access>)`, so a missing check never reads as a clean result.

### Standards

`references/standards.md` keeps the EPR reference's standards (Government Service Standard, WCAG
2.2 AA and the public sector accessibility regulations, Defra branding, the GOV.UK Design System,
the GOV.UK and Defra style guides, the Defra software development standards, the Technology Code
of Practice), its checks by what a story touches and its rules for raising a standards item.
Where the EPR reference assumes a service on a non-GOV.UK domain, it gives the rule for each
service context:

- **On a GOV.UK domain**: the GOV.UK header, footer and font are allowed; the page title ends
  "GOV.UK".
- **Not on a GOV.UK domain** (Defra branding): the EPR reference's rules, unchanged.
- **Staff-facing or public**: WCAG 2.2 AA applies to both; staff-facing services test with the
  assistive technologies used within Defra.

The skill takes the service context from the story or the design, and asks the user when neither
settles it. It states the context it used. The reference carries the date its sources were read.

### Output

One block per story, with the story link built from the Jira site:

```markdown
## [<key>](<site>/browse/<key>): <summary> (<status>, <story type>)
**Verdict:** Ready | Not ready: <one line why>

**Can a tester mark each scenario pass or fail?**
- 1: Yes
- 2: No: <why, quoting it>

**Needed before refinement**
- [ ] <what's wrong, quoting the story> → <what to decide or change>. *(<check>; [<key or page>](url))*

**Worth considering**
- [ ] <item>. *(<check>)*

**Open questions**
- <Question>? (<PO | UCD | Dev>) [<source>](url)

**Proposed story** (a proposal: nothing here answers an open question)
<the story in the template, with each unanswered point left as a marked gap>
```

Then **Across stories** (only when items span the stories given), **Found on the way** (things
outside the stories, such as a credential pasted in a comment), and **How this was read**: the
Jira access used, the sources read, the service context, and any repos read or `Not checked:`.

Rules:

- **Two groups.** "Needed before refinement" holds what would stop the team deciding: an
  untestable scenario, a contradiction, an undeclared dependency, a missing negative case for an
  API story. Everything else is "Worth considering". The verdict is Ready when "Needed before
  refinement" is empty.
- **At most five items** per story across both groups, the most important first; when more were
  found, a line says how many more and which checks they came from.
- **Evidence only.** An item quotes the story, cites a sibling key, or links a page or file. If the
  story already meets a check, nothing is said.
- **Questions and proposals apart.** An open question is only a question, with its source linked
  inline. Proposed wording lives only in "Proposed story", marked as a proposal; a gap that waits
  on an open question stays a gap there, never a guessed answer.
- Every scenario is listed under the pass-or-fail line, numbered as the story numbers them, or in
  order when it does not. Nothing is called blocking or critical unless the evidence says so.
  Each item is one or two lines.

Afterwards it offers to post the list as a Jira comment or to replace the description with the
proposed story, and does either only as Reading Jira says. When the user says an item was noise or
something was missed, it names the check and suggests a change to this skill by pull request to
the toolkit.

### Examples

`skills/pre-refine/examples/`, made up and free of real names, keys and data, each a pair:

- `api-story.md` and `api-story-expected.md`: an API story with a scenario that covers two
  behaviours, one that lacks a Given, no negative cases and an undefined "latest". Expected:
  Not ready, the matching items in "Needed before refinement", and the proposed story with the
  scenario split.
- `ui-story.md` and `ui-story-expected.md`: a screen story with a screenshot instead of a frame
  link, a missing error state and no accessibility line. Expected: Not ready, and a standards item
  that names and links its standard.
- `ready-story.md` and `ready-story-expected.md`: a story in the template with one minor gap.
  Expected: Ready, with one item under "Worth considering".

Running the skill on an example with "pre-refine the example `<file>`" must give the expected
verdict and raise each expected item; wording may differ. They also show a BA what a good story
looks like.

### Toolkit changes

- `skills/spec-clarify/SKILL.md`: its description says it turns a refined story or an idea into a
  spec, and that reviewing a story before refinement is `pre-refine`'s; "refine or clarify a
  story" and "/clarify" stay its triggers only for writing a spec.
- `shared-instructions.md`: the skill list names `pre-refine`.
- `README.md`: the skills list names `pre-refine` with one line on what it does.
- `verify.sh`: `FORBIDDEN_TOKENS` gains `PayCal`, `eaflood` and `ECV-`, so the EPR detail the
  skill was generalised from cannot come back unnoticed. `tests/verify.bats` covers it.
- `AGENTS.md` and `doc/constraints.md` need no change: `skills/<name>/` is already in the layout.

### Work breakdown

One pull request: the skill, its references and examples, and the toolkit changes, about 650
changed lines, within the 800-line size guide, and one concern.

| Slice | Work | Verified by |
|---|---|---|
| 1 | `skills/pre-refine/` (`SKILL.md`, `README.md`, `references/standards.md`, `references/story-template.md`, `examples/`), implementing every section above; the Toolkit changes. | `tests/verify.bats` and `./verify.sh` for criteria 1 to 4; running the skill from this branch, as the README's "Test a change to the toolkit" says, on the examples and on one real story, in Claude Code and in Codex, for criteria 5 to 12. |

## Acceptance Criteria

- [ ] 1. `./verify.sh` prints `PASS` and `bats tests/` passes on the slice's branch.
- [ ] 2. `skills/pre-refine/SKILL.md` has `name: pre-refine` and a description, and the skill is
  listed in Claude Code and in Codex when the toolkit is run from the branch.
- [ ] 3. Negative: `./verify.sh` fails, naming the token, when a file under `skills/` contains
  `PayCal`, `eaflood` or `ECV-` (`tests/verify.bats`).
- [ ] 4. `skills/pre-refine/` names no Manage Account or EPR repo, Jira site, project key, custom
  field ID or real story (the `generic` lens).
- [ ] 5. On each example, the verdict matches the expected file and every expected item is raised.
- [ ] 6. On `ready-story.md` the verdict is Ready with its item under "Worth considering"; no story
  shows more than five items.
- [ ] 7. On `api-story.md` the proposed story splits the two-behaviour scenario and adds the
  missing Given, and the undefined "latest" appears as an open question, not as an answer in the
  proposed story.
- [ ] 8. Negative: on `api-story.md` no accessibility, performance or security item is raised; on
  `ui-story.md` one is, and the standards item names and links its standard.
- [ ] 9. Run in Claude Code from a folder with no `AGENTS.md` on a real story key, it reads the
  story and its neighbours through Claude in Chrome or the built-in browser, asks once for the
  team's sources, and prints the output with a How this was read section.
- [ ] 10. Negative: in Codex, with no browser tools, it asks the user to paste the story and never
  stops on a missing Repo profile.
- [ ] 11. Negative: without "with code" or a named repo it reads no repository; with one, a repo
  it cannot reach gets a `Not checked:` line and nothing is written in the current folder.
- [ ] 12. Negative: it makes no change in Jira unasked; asked to post the list, it shows the exact
  text, waits for a yes, names the signed-in account, posts through the REST API and reads the
  comment back.

## Out of Scope

- Writing to Jira without the user asking in the conversation.
- A read-only Jira script for Codex or the terminal (the EPR `jira.sh`): added later if Codex
  users ask for it. A port of the EPR `repo.sh`, and Azure DevOps repos.
- Reading repos by default, or finding sibling branches and automated tests that will change.
- A Repo profile entry for related repos, the team's sources or the service context; the skill
  asks instead.
- Writing the output to a file; it stays in chat.
- Changing what `spec-clarify` does; only its description changes.
- Automated tests of the skill's Markdown; the examples are run by hand.

## Decisions

| Topic | Decision |
|---|---|
| Name | `pre-refine`, as the EPR skill, so people who saw it recognise it. 1 December 2026. |
| Spec number | 0005: `main` took 0004 with `specs/0004-toolkit-updates-itself.md` while this spec was open. The spec was first opened as 0004 in pull request 12 and renamed there before merging. Ibrahim Uylas, review of pull request 12, 1 December 2026. |
| Output | The review, the open questions and the story rewritten in the template as a proposal, kept apart. Author, 1 December 2026, on Ibrahim Uylas's review. |
| Template | Who, what and why; context; numbered Given / When / Then scenarios with one behaviour each; out of scope; links; open questions. Ibrahim Uylas, review of pull request 12, 1 December 2026. |
| Checks | The EPR checks, plus four for API stories; the accessibility, performance and security line only for stories that change a screen. Ibrahim Uylas, review of pull request 12, 1 December 2026. |
| Verdict | Two groups, Ready when nothing is needed before refinement, at most five items per story. Author, 1 December 2026, on Ibrahim Uylas's review; replaces the EPR rule of Ready only with no items. |
| Team sources | Asked once per conversation: API contract pages, data model, decision records. Ibrahim Uylas, review of pull request 12, 1 December 2026. |
| Jira access | Claude in Chrome, then the built-in browser with the user signing in, then pasting. Author, 1 December 2026. |
| Jira writes | Only when asked, with the exact text shown first; posted through the REST API from the signed-in tab after checking the account, then read back. Ibrahim Uylas, review of pull request 12, 1 December 2026. |
| Where it runs | Anywhere, with no dependency on a Repo profile. Author, 1 December 2026. |
| Repositories | Off by default; on request, only "already true today?" and "is the data there?". Author, 1 December 2026, on Ibrahim Uylas's review; replaces the full code, test and branch reading first specified. |
| Service context | Taken from the story or the design, or asked; the standards reference covers both contexts. Author, 1 December 2026. |
| Examples | Three made-up stories with expected findings, the skill's repeatable check. Ibrahim Uylas, review of pull request 12, 1 December 2026. |
| Trigger overlap | `spec-clarify`'s description changes so the two skills do not compete. Ibrahim Uylas, review of pull request 12, 1 December 2026. |
| Fallback script | Dropped from this spec; one slice. Author, 1 December 2026, on Ibrahim Uylas's review. |
| Genericness guard | `verify.sh` forbids `PayCal`, `eaflood` and `ECV-` under `skills/`. 1 December 2026. |
| README skills list | The root `README.md` had no skills list on 1 December 2026, so the slice adds a `## Skills` section that lists all six skills, one line each. Assumed while planning slice 1, 1 December 2026. |
| What "Needed before refinement" holds | The kinds the Output rule names are examples, not the whole list: an item goes there when the team could not decide without it. So in `ui-story-expected.md` the screenshot and the missing error state are needed before refinement, and in `api-story-expected.md` the undefined "latest" is, as well as being an open question. Assumed while planning slice 1, 1 December 2026. |
| Marked gap | An unanswered point in "Proposed story" is written `[GAP: <question>]`. Assumed while planning slice 1, 1 December 2026. |
| Standards date | `references/standards.md` carries 3 November 2026, the date the EPR reference read its sources; the slice adapts that reference and does not read the sources again. Assumed while planning slice 1, 1 December 2026. |

## Open Questions

None open.

## Dependencies

- Reading Jira and Confluence in a browser needs a login for the site; the toolkit holds none.
- Reading private repos, when asked, needs `gh` signed in with access to them.
- Criterion 10 needs spec 0004's Codex plugin install, or the toolkit linked as its README says.

## Risks

Medium.

- **Browser reading is less predictable than an API.** Jira's pages and the browsers' tools
  change; the REST JSON pages are preferred for that reason, and pasting remains.
- **Noise.** A generic skill has no domain knowledge. Mitigated by the evidence-only rule, the two
  groups, the five-item cap, the check name on every item, and the feedback step.
- **A proposed story read as agreed.** Mitigated by keeping questions and proposals apart and
  leaving unanswered points as marked gaps.
- **Untested Markdown.** The examples give a repeatable check, but a person runs them. They are run
  before the pull request is marked ready, and again whenever the checks change.
- **Credentials in stories.** The skill flags them under Found on the way and never repeats them.

## Notes

- Branch: `pre-refine-skill`; the slice adds `-slice-1`.
- `verify.sh` does not scan `specs/`, so this spec may name the EPR repo, its detail and MAV-18.
