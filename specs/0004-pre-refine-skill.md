# A generic pre-refinement skill for Jira stories

| | |
|---|---|
| Type | Feature (tooling). Adds a `pre-refine` skill that reviews Jira stories before a refinement session and returns a tasklist of fixes and questions per story. No existing skill, rule or template changes what it does. |
| Priority | P2. It improves story quality before refinement; nothing is blocked without it. |
| Parent | None. Jira: none, the work has no story. |
| Risk | Medium (see Risks) |
| Source | The `pre-refine` skill in `DEFRA/epr-manage-liabilities-documentation` (`.claude/skills/pre-refine/`: `SKILL.md`, `references/standards.md`, `scripts/jira.sh`, `scripts/repo.sh`), read on 1 December 2026. Refinement with the author, 1 December 2026. |

## Problem/Opportunity

Stories reach Manage Account refinement sessions with problems that surface later, in
development or test: acceptance criteria a tester cannot mark pass or fail, dependencies on other
stories or repos that nobody declared, designs still moving, criteria made stale by a later
decision on a sibling story, missing states, and no line on accessibility, performance or
security. The session is then spent discovering problems instead of deciding.

The EPR Manage Liabilities team solved this with a `pre-refine` Claude skill, presented to the
author before 1 December 2026. It reads a story and its neighbours (epic siblings, links, clones,
unlinked stories on the same subject), checks it against common ticket-quality problems and
against the Government Service Standard, the GOV.UK Design System and style guide, WCAG 2.2 AA
and Defra standards, checks the code, tests and business rules, and returns a tasklist for the BA
or PO. It cannot be reused as it is: it names the PayCal repos, the EPR Jira site and its custom
field IDs, an EPR test repo in Azure DevOps, and assumes an internal Defra service on a
non-GOV.UK domain.

What is in place in this repo on 1 December 2026: five skills under `skills/`, none of which reads
Jira (`spec-clarify` asks the author to paste the story). `install.sh` links every folder under
`skills/` for Codex, and the plugin exposes every skill to Claude Code, so a new skill folder needs
no manifest change. `verify.sh` checks each skill's front matter and that `skills/` holds none of
its `FORBIDDEN_TOKENS`.

Success is that a BA, PO, QA or developer runs `pre-refine` on one or more story keys, from any
folder, and gets a short evidence-backed tasklist per story that they can act on before the
session, without the skill naming any one team's repos or Jira site.

## Proposed Solution

### The skill

A new folder `skills/pre-refine/`:

- `SKILL.md`: the agent-facing procedure, front matter `name: pre-refine` and a description that
  triggers on "pre-refine ABC-123", "is this story ready for refinement", "review the ACs before
  refinement".
- `README.md`: for people, in the shape of the other skills' READMEs: when to use it, how to start
  it in each tool, what access it needs (a Jira login in a browser, `gh` signed in for private
  repos), what you get.
- `references/standards.md`: the standards reference, generic (see Standards below).
- `scripts/jira.sh`: slice 2 (see Jira fallback script below).

The skill is generic: it names no consuming repo, Jira site, project key, custom field, test repo
or service. It follows the EPR skill's steps and output, rewritten without the EPR detail:

1. **Read the target story in full**: description, acceptance criteria (wherever they are written),
   comments, links, status history and attachment names, and when the criteria were written. A
   one-liner or a story without criteria is "Not ready", with what it needs, and step 2 still runs.
2. **Read the neighbours**: the parent epic's children that are in progress, in test, recently done
   or about the same screen or journey (about five to ten); linked stories and a clone's source;
   one or two text searches on the story's key nouns over the last 60 days. Look for overlap,
   later decisions, research still running, sibling test failures and in-flight stories changing
   linked journeys.
3. **The nine ticket-quality checks**, each cited by name on an item: untestable AC, undeclared
   dependency, moving requirement or design, stale or contradictory AC, missing states, unclear
   scope edge, hidden behaviour or contract change, test environment and data, no accessibility,
   performance or security line. The "design" wording names a link to a specific frame in the
   team's design tool, not one product.
4. **Standards**, from `references/standards.md`, for what the story touches.
5. **Code, tests and business rules** (see Repositories below).
6. **Output** (see Output below).

It does not depend on a Repo profile, `AGENTS.md` or the session-start hook. It runs from any
folder, inside or outside a repo, in Claude Code and in Codex.

### Reading Jira

The skill asks for the Jira site once when the user gives a bare key and no story URL, and builds
every story link from it. It reads Jira, in this order, using the first that works:

1. **Claude in Chrome**, when its tools are available: the user's own Chrome, already signed in.
2. **The built-in browser**, when its tools are available: it opens the Jira site and, if a
   sign-in page shows, asks the user to sign in there and waits.
3. **`scripts/jira.sh`** (slice 2), when `JIRA_BASE_URL`, `ATLASSIAN_USER` and `ATLASSIAN_TOKEN`
   are set in the shell.
4. **Pasting**: it asks the user to paste the story, its comments and the neighbours it names.

In a browser it reads the Jira REST API's JSON pages for the story (`/rest/api/3/issue/<key>`
with the changelog) and for searches (`/rest/api/3/search/jql`), which the signed-in session can
open, and falls back to the story's page text. It only reads: it never edits, comments, transitions
or links a story unless the user asks in this conversation, and then shows the exact text first
and waits for a yes. It never asks for a token in chat and never enters a password. Codex has no
browser tools, so there it starts at option 3. The output names the way Jira was read.

### Repositories

No Repo profile: the skill finds the repos a story touches from, in order, the story and its
neighbours (repo names, pull request and branch links, the development panel), and the current
folder when it is a git repository. When no repo is obvious, it asks the user which to check,
offering candidates from `gh search repos` in the owner of any repo already found. It reads them
read-only with `gh` and `git`:

- clones each shallowly (the last 90 days, or 50 commits) into
  `${XDG_CACHE_HOME:-$HOME/.cache}/wma-pre-refine/repos/<owner>/<repo>`, refreshing an existing
  clone, and never writes in the current folder or pushes;
- searches the clone for the headings, link text, routes, fields and endpoints the criteria name,
  to tell what is already true from what is a change;
- lists remote branches matching a sibling's key with `git ls-remote --heads`, and checks
  `git log --grep <key>` for a merge;
- finds the automated tests that assert on what changes;
- finds the business rule each criterion depends on where the team writes them down (a docs
  folder in a repo, or a Confluence page read like Jira), and asks the user where they live when it
  cannot tell. A rule that is not written down is a question for the PO.

A repo it cannot reach gets an output line `Not checked: <what> (<repo>: <how to get access>)`, so
a missing check never reads as a clean result.

### Standards

`references/standards.md` keeps the EPR reference's standards (Government Service Standard, WCAG
2.2 AA and the public sector accessibility regulations, Defra branding, the GOV.UK Design System,
the GOV.UK and Defra style guides, the Defra software development standards, the Technology Code
of Practice), its checks by what a story touches (branding, any UI change, backend, API and data,
the Service Standard points that most often apply) and its rules for raising a standards item.
Where the EPR reference assumes a service on a non-GOV.UK domain, it gives the rule for each
service context:

- **On a GOV.UK domain**: the GOV.UK header, footer and font are allowed; the page title ends
  "GOV.UK".
- **Not on a GOV.UK domain** (Defra branding): the EPR reference's rules, unchanged.
- **Staff-facing or public**: WCAG 2.2 AA applies to both; staff-facing services test with the
  assistive technologies used within Defra.

The skill works out the context from the frontend code (the header and its links, the page title)
or the story, and asks the user when neither settles it. It states the context it used in the
output. The reference carries the date its sources were read.

### Output

One block per story, as the EPR skill's, with the story link built from the Jira site:

```markdown
## [<key>](<site>/browse/<key>): <summary> (<status>)
**Verdict:** Ready | Not ready: <one line why>

**Can a tester mark each AC pass or fail?**
- AC1: Yes
- AC2: No: <why, quoting the AC>

- [ ] <what's wrong, quoting the AC> → <what to decide or change>. *(<check>; [<sibling key>](url))*
- [ ] <standards gap, quoting the AC, frame or code> → <what the standard requires>. *([<standard>](url))*

**Questions for** UCD: … · Dev: … · PO: …
```

Then **Across stories** (only when items span the stories given), **Found on the way** (things
outside the stories, such as a credential pasted in a comment, flagged to be removed and rotated),
and **How this was read**: the Jira access used, the service context, the repos checked and each
`Not checked:` line.

The EPR output rules carry over: the verdict is only Ready or Not ready, and Ready only with no
items; every AC is listed, numbered as the story numbers them; an item is raised only with
evidence (a quoted AC, a sibling key, a file); nothing is called blocking or critical unless the
evidence says so; each item is one or two lines. Afterwards it offers to draft replacement AC
wording or to post the list as a Jira comment, and does either only when asked (see Reading Jira).
When the user says an item was noise or something was missed, it names the check and suggests a
change to this skill by pull request to the toolkit.

### Toolkit changes

- `shared-instructions.md`: the skill list names `pre-refine`.
- `README.md`: the skills list names `pre-refine` with one line on what it does.
- `verify.sh`: `FORBIDDEN_TOKENS` gains `PayCal`, `eaflood` and `ECV-`, so the EPR detail the
  skill was generalised from cannot come back unnoticed. `tests/verify.bats` covers it.
- `AGENTS.md` and `doc/constraints.md` need no change: `skills/<name>/` is already in the layout.

### Jira fallback script

Slice 2. `skills/pre-refine/scripts/jira.sh`, a read-only Jira helper in the shape of the EPR
`jira.sh`, following `rules/stack/shell-markdown.md`:

- `jira.sh ticket <key>`: compact JSON with key, URL, type, status, summary, labels, parent,
  created and updated dates, fix versions, description, links (relation, key, summary, status),
  subtasks, status history and comments (author, date, body). Standard fields only; when
  `JIRA_AC_FIELD` names a custom field, its value is included as `acField`.
- `jira.sh search "<JQL>"`: one tab-separated line per issue (key, status, type, updated,
  summary), following `nextPageToken` until the last page.
- `jira.sh children <key>`: `search "parent = <key> ORDER BY updated DESC"`.
- Needs `JIRA_BASE_URL` (no default), `ATLASSIAN_USER`, `ATLASSIAN_TOKEN`, `curl` and `jq`. Sends
  only GET requests. A Jira `errorMessages` response is printed to standard error with a non-zero
  exit. With no or unknown arguments it prints its usage and exits 1.

The EPR `repo.sh` is not carried over: `gh` and `git` already do what the skill needs, and the
Manage Account repos are on GitHub. Slice 2 adds `tests/jira.bats` to the Repo profile's
`Test projects` in `AGENTS.md`.

### Work breakdown

Two pull requests: the skill as Markdown with the `verify.sh` guard (about 500 changed lines),
then the fallback script and its tests (about 300), each within the 800-line size guide and each
a concern of its own.

| Slice | Work | Verified by |
|---|---|---|
| 1 | `skills/pre-refine/SKILL.md`, `README.md` and `references/standards.md`, implementing The skill, Reading Jira (options 1, 2 and 4), Repositories, Standards and Output; the Toolkit changes. `SKILL.md` names option 3 only in slice 2. | `tests/verify.bats` and `./verify.sh`; criteria 1 to 9, 5 to 9 by running the skill with `claude --plugin-dir .` and with `bash install.sh --dir .` in Codex. |
| 2 | `skills/pre-refine/scripts/jira.sh` (Jira fallback script); option 3 in `SKILL.md` and the README's access section; `tests/jira.bats` in `AGENTS.md`'s `Test projects`. | `tests/jira.bats` with `curl` stubbed on the `PATH`; criteria 10 to 16. |

## Acceptance Criteria

Slice 1:

- [ ] 1. `./verify.sh` prints `PASS` and `bats tests/` passes on the slice's branch.
- [ ] 2. `skills/pre-refine/SKILL.md` has `name: pre-refine` and a description, and
  `bash install.sh --dir .` reports one more skill than before.
- [ ] 3. Negative: `./verify.sh` fails, naming the token, when a file under `skills/` contains
  `PayCal`, `eaflood` or `ECV-` (`tests/verify.bats`).
- [ ] 4. `skills/pre-refine/` names no Manage Account or EPR repo, Jira site, project key or
  custom field ID (the `generic` lens).
- [ ] 5. Run in Claude Code from a folder with no `AGENTS.md` on a story key, it reads the story
  and its neighbours through Claude in Chrome or the built-in browser, and prints one block per
  story with a verdict, a line per AC, items citing their check, and a How this was read section.
- [ ] 6. Negative: with no browser tools, as in Codex, and no fallback script, it asks the user to
  paste the story; it never stops on a missing Repo profile.
- [ ] 7. Negative: when no repo is obvious from the story or the current folder it asks which to
  check; a repo it cannot reach gets a `Not checked:` line, and nothing is written in the current
  folder.
- [ ] 8. Negative: it makes no change in Jira; asked to post the list, it shows the exact comment
  and waits for a yes.
- [ ] 9. When the code and the story do not settle the service context it asks for it, and each
  standards item names and links its standard.

Slice 2, `jira.sh` with `curl` stubbed:

- [ ] 10. `jira.sh ticket ABC-1` prints JSON with `key`, `url` (`$JIRA_BASE_URL/browse/ABC-1`),
  `status`, `summary`, `description`, `links`, `statusHistory` and `comments`, and with
  `JIRA_AC_FIELD` set it includes `acField`.
- [ ] 11. `jira.sh search "<JQL>"` prints one tab-separated line per issue across two pages linked
  by `nextPageToken`.
- [ ] 12. `jira.sh children ABC-1` searches with `parent = ABC-1 ORDER BY updated DESC`.
- [ ] 13. Negative: with `JIRA_BASE_URL`, `ATLASSIAN_USER` or `ATLASSIAN_TOKEN` unset it exits
  non-zero naming the variable, and `curl` is not called.
- [ ] 14. Negative: a response carrying `errorMessages` prints them to standard error and exits
  non-zero.
- [ ] 15. Negative: with no or unknown arguments it prints its usage and exits 1.
- [ ] 16. Every `curl` call is a GET: none passes `-X`, `-d`, `--data` or `--request`.

## Out of Scope

- Writing to Jira without the user asking in the conversation: editing, transitioning or linking
  stories, or posting comments.
- A Repo profile entry for related repos or the service context; the skill asks instead.
- Azure DevOps repos, and a port of the EPR `repo.sh`.
- Reading Confluence through an API or script; it is read in a browser or pasted.
- Writing the output to a file; it stays in chat.
- Changing `spec-clarify` or the other skills. `pre-refine` runs before refinement;
  `spec-clarify` turns the refined story into a spec afterwards.
- Automated tests of the skill's Markdown; it is checked by review and by running it.

## Decisions

| Topic | Decision |
|---|---|
| Name | `pre-refine`, as the EPR skill, so people who saw it recognise it. 1 December 2026. |
| Jira access | Claude in Chrome, then the built-in browser with the user signing in, then the read-only script, then pasting. Author, 1 December 2026. |
| Where it runs | Anywhere, with no dependency on a Repo profile; it reads the repos it needs from GitHub and asks when none is obvious. Author, 1 December 2026. |
| Service context | Worked out from the code or the story, or asked; the standards reference covers both contexts. Author, 1 December 2026. |
| Output | The tasklist in chat; a Jira comment or replacement AC wording only when asked, with the exact text shown first. Author, 1 December 2026. |
| Repo access | `gh` and `git`, with clones cached outside the current folder; no `repo.sh`. 1 December 2026. |
| Genericness guard | `verify.sh` forbids `PayCal`, `eaflood` and `ECV-` under `skills/`. 1 December 2026. |
| Slices | Two: the skill, then the fallback script. Author, 1 December 2026. |

## Open Questions

None open.

## Dependencies

- Reading Jira in a browser needs a Jira login for the site; the fallback script needs an Atlassian
  API token. Neither is held by the toolkit.
- Private repos need `gh` signed in with access to them.

## Risks

Medium.

- **Browser reading is less predictable than an API.** Jira's pages and the browsers' tools
  change; the REST JSON pages are preferred for that reason, and the script and pasting remain.
- **Noise.** A generic skill has no domain knowledge, so it may raise items a team member would
  dismiss. Mitigated by the evidence-only rule, the check name on every item, and the feedback
  step that turns noise into a pull request here.
- **Untested Markdown.** Most of the skill is prose that no test checks. Mitigated by running it on
  real stories before slice 1's pull request is marked ready, and by the `generic` lens.
- **Credentials in stories.** A story or comment may carry a secret. The skill flags it under Found
  on the way and never repeats its value.

## Notes

- Branch: `pre-refine-skill`. Each slice adds `-slice-<n>`.
- `verify.sh` does not scan `specs/`, so this spec may name the EPR repo and its detail.
