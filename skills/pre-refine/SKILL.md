---
name: pre-refine
description: >
  Review one or more Jira stories before a refinement session. Reads each story and its
  neighbours (epic siblings, links, clones, unlinked stories on the same subject), checks it for
  untestable scenarios, undeclared dependencies, moving designs, stale or contradictory criteria,
  missing states, unclear scope, test data, API outcomes, fields and negative cases, and against
  the Government Service Standard, the GOV.UK Design System, WCAG 2.2 AA and Defra standards when
  it changes a screen. Returns per story a verdict, at most five evidenced items, the open
  questions, and the story rewritten in a common template as a proposal. Use whenever a BA, PO, QA
  or developer wants a story checked before refinement, for example "pre-refine ABC-123", "is this
  story ready for refinement", "review this story before refinement", "rewrite this story in the
  template". Turning a refined story into a spec is the spec-clarify skill's, not this one's.
---

# Pre-refine

The aim is to find, before refinement, what would otherwise surface in development or test, so
the refinement session is spent deciding rather than discovering problems. The output is for the
BA or PO: what must change, the open questions, and the story rewritten in the template as a
proposal.

This skill needs no Repo profile, `AGENTS.md` or session-start hook. It runs from any folder,
inside or outside a repository, in Claude Code and in Codex. Never stop because a Repo profile is
missing.

## Steps

1. **Read the target story in full**: the description, the acceptance criteria or scenarios
   wherever they are written, comments, links, status history and attachment names, and when the
   criteria were written. You need that date in step 3 to tell whether a sibling's decision came
   after them. A story given as a rough idea or a one-liner still goes through every step; its
   verdict is Not ready and the proposed story shows what it needs.
2. **Ask once for the team's sources**: where the team keeps its API contract pages, data model
   and decision records (Confluence pages, a docs repo, or none), unless the user has given them
   in this conversation. Ask once per conversation, not once per story. Read the ones the story
   touches, the same way Jira is read.
3. **Read the neighbours**:
   - the parent epic's children that are in progress, in test, recently done, or about the same
     endpoint, screen or journey; about five to ten is enough;
   - linked stories, and the source story when this one is a clone;
   - one or two text searches on the story's key nouns over the last 60 days, because related
     stories are often unlinked and outside the epic.

   Look for overlap, later decisions, research still running, sibling test failures, and
   in-flight stories changing the same contract or journey.
4. **Run the checks** in [The checks](#the-checks).
5. **Standards**, only for a story that changes a screen, its content or its branding. Read
   [references/standards.md](references/standards.md) and apply the sections for what the story
   touches. Take the service context (on a GOV.UK domain or not, staff-facing or public) from the
   story or its design. When neither settles it, ask the user. State the service context you used.
6. **Repositories**, only when the user asks for them.
7. **Check the draft** before writing it out:
   - For each `[GAP]` and open question, find the scenario or Context line it affects, and make
     sure the proposal states no value there.
   - For each item, point to the quoted words that show the problem, or, for something missing,
     name what is missing and where it would be. If the quote only names the topic, drop the item.
   - Make sure each open question traces back to an item. Drop any question that does not.
   - Check each item's group against the Two groups rule.
   - Check that every scenario marked No has an item, and that every check for the story type was
     run.
   - Make sure the proposal adds no header, status, format or value that the story or an open
     question does not give. A scenario may add behaviour that a standard applied in step 5
     requires, such as an error summary; the accessibility, performance and security lines stay
     `[GAP]` unless the story gives them.
8. **Write the output**, one block per story.

When the user asks to pre-refine an example, for example "pre-refine the example
`api-story.md`", read that file in this skill's `examples/` folder as the story, not Jira. Its
key and site are made up. Compare your output with the matching `-expected.md` file only when the
user asks.

## The checks

Raise an item only with evidence: quote the story, cite a sibling key, or link a page or file. If
the story already meets a check, say nothing. Each item cites the check it came from, for example
*(untestable scenario)*.

### Every story

1. **Untestable scenario:** could a tester who was not at refinement mark each scenario pass or
   fail? One behaviour, a complete Given, one action, one observable outcome. A scenario with no
   Given, no When or no Then is No.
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

### API stories

9. **Outcome not stated:** a scenario without the status and what comes back.
10. **Fields not named:** required and optional fields, and their formats, are not named.
11. **Missing negative cases:** unknown id, invalid input, not authorised, duplicate. Say which of
    the four does not apply, and why; for example, a duplicate does not apply to a read. The
    check is met once each kind that applies has a scenario; do not ask for one per field.
12. **Vague words:** a term such as "latest", "valid" or "the correct state" that the story does
    not define.

### Stories that change a screen

13. **No accessibility, performance or security line:** one line on each, or "not applicable".
    Never apply this check to a story that changes no screen.

Decide the story type (API, screen, or both) from the story's content, and say which you used.
Links to specific design frames are the spec for layout, so do not ask for colours or sizes in the
scenarios; text, link destinations and behaviour in each state still need writing out, because a
frame does not show them. The proposed story follows
[references/story-template.md](references/story-template.md), and the checks aim at that shape.

## Reading Jira

When the user gives a bare key and no story URL, ask once for the Jira site, for example
`https://<site>.atlassian.net`, and build every story link from it. Read Jira in this order, and
use the first that works:

1. **Claude in Chrome**, when its tools are available: the user's own Chrome, already signed in.
2. **The built-in browser**, when its tools are available: open the Jira site. If a sign-in page
   shows, ask the user to sign in there, and wait.
3. **Pasting**: ask the user to paste the story, its comments and the neighbours it names.

A tool without browser tools, such as Codex, starts at pasting.

In a browser, read the Jira REST API's JSON pages, which the signed-in session can open:
`/rest/api/3/issue/<key>?expand=changelog` for a story with its status history, and
`/rest/api/3/search/jql` for the neighbour searches. When a JSON page does not open, read the
story's page text instead. Read the team's Confluence pages from step 2 the same way.

Never ask for a token in chat. Never enter a password: the user signs in.

Only read Jira, unless the user asks in this conversation for a comment to be posted or the story
to be updated. Then show the exact text and wait for a yes. Post with a call to Jira's REST API
from the signed-in tab, not by typing into the Jira editor:

1. Check which account is signed in with `/rest/api/3/myself`, and say so.
2. Post the comment, or update the description, with the REST API.
3. Read it back, and confirm it matches the text you showed.

## Repositories

Off by default: a story is written for the BA and PO, not about code. Read repositories only when
the user asks, for example "pre-refine ABC-123 with code", or names a repository. Then read the
repositories the story names, or the current folder when it is a git repository. When neither
gives one, ask which to read.

Answer only two questions:

- **Is this already true today?** The text, route, field or endpoint a scenario describes already
  exists.
- **Is the data there?** An endpoint or field already provides what a scenario shows.

Read repositories read-only with `gh` and `git`, in a shallow clone under
`${XDG_CACHE_HOME:-$HOME/.cache}/wma-pre-refine/repos/<owner>/<repo>`. Never write in the current
folder and never push. A finding about code goes to the questions for Dev, never into the proposed
story. For a repository you cannot reach, write the line
`Not checked: <repo> (<how to get access>)`, so a missing check never reads as a clean result.

## Output

Write one block per story, in chat, with the story link built from the Jira site:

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

After the story blocks, write:

- **Across stories**, only when items span the stories given.
- **Found on the way**, always, with "Nothing." when there is nothing: things outside the
  stories, such as a credential pasted in a comment.
- **How this was read**: the Jira access used, the sources read, the service context, and any
  repositories read or `Not checked:` lines.

Rules:

- **Two groups.** "Needed before refinement" holds what the team could not decide without, for
  example: an untestable scenario, a contradiction, an undeclared dependency, a missing negative
  case for an API story, a vague word that decides a scenario's outcome, a missing empty, error or
  failed state of a required field or action, or a design that is not signed off. Something a
  standard requires that the story leaves out is "Worth considering": the team adds it, it does
  not need deciding. Everything else is "Worth considering".
- **At most five items** per story across both groups, the most important first. When more were
  found, a line says how many more and which checks they came from.
- **Evidence only.** An item quotes the story, cites a sibling key, or links a page or file. If the
  story already meets a check, say nothing. Evidence shows the problem, not just the topic:
  quoting a field shows the field exists, not that it has a missing dependency. With no words that
  show the problem, there is no item. For something missing, name what is missing and where it
  would be; that counts as evidence.
- **One check per item.** Each item comes from one check. A second check's finding is its own
  item, and counts toward the five. Each scenario that fails a check is its own item: two
  untestable scenarios are two items. Cases missing under one check are one item that lists them:
  an unknown id, an invalid id and a missing role are one *missing negative cases* item.
- **Questions and proposals apart.** An open question is only a question, with its source linked
  inline. Proposed wording lives only in "Proposed story", marked as a proposal.
- **Every scenario listed** under the pass-or-fail line, numbered as the story numbers them, or in
  order when it does not. Call nothing blocking or critical unless the evidence says so. Each item
  is one or two lines.

The verdict is Ready when "Needed before refinement" is empty, and Not ready otherwise.

In "Proposed story", write each point that waits on an open question or that the story does not
answer as `[GAP: <question>]`, never as a guessed answer. When an item questions a value the
story states, the proposal replaces that value with `[GAP]`, even though the story gives it. When
any value of the right kind will do, such as an id that does not exist or a string that is not a
UUID, the proposal may give one; a value someone has to decide stays `[GAP]`.

"Proposed story" holds every field, format and item of test data the story gives, so it can
replace the description and lose nothing. Never point it at the current description for any of
them.

A credential found in a story or comment goes under "Found on the way", flagged to be removed and
rotated. Never repeat the credential itself, in the output or anywhere else.

Afterwards, offer to post the list as a Jira comment or to replace the description with the
proposed story. Do either only as [Reading Jira](#reading-jira) says.

## Feedback

When the user says an item was noise or something was missed, name the check the item came from,
or the check that should have caught it. Then suggest a change to this skill by a pull request to
the toolkit.
