# pre-refine

Reviews one or more Jira stories before a refinement session, so the session is spent deciding
rather than discovering problems. For each story it returns what must change, the open questions,
and the story rewritten in a common template as a proposal. It runs from any folder, inside or
outside a repo, and needs no Repo profile.

The agent-facing procedure is in [SKILL.md](SKILL.md); this file is for people.

## When to use it

- A story is going to refinement and you want to know whether a tester could mark each scenario
  pass or fail, and what the team would otherwise discover in the session.
- A story is written loosely and you want it rewritten in the template, with its gaps marked.
- You are a BA, PO, QA or developer and want the open questions for the PO, UCD or Dev before the
  session.

To turn a refined story into a spec for a repo, use [spec-clarify](../spec-clarify/README.md)
instead.

## How to start it

| Tool        | How                                                                                 |
| ----------- | ----------------------------------------------------------------------------------- |
| Claude Code | `/wma-ai-toolkit:pre-refine <key>` (one or more story keys or URLs)                 |
| Codex       | `$pre-refine` (or pick it from `/skills`), then give the story keys                 |
| Either      | Ask in plain words: "is `<key>` ready for refinement?" or "pre-refine `<key>`"      |

Add "with code", or name a repo, to have it also check whether a scenario is already true today
and whether the data is there. Without that it reads no repository.

## What access it needs

- **A Jira login in a browser.** In Claude Code it reads Jira through Claude in Chrome, already
  signed in, or through the built-in browser, where it asks you to sign in. It never asks for a
  token and never enters a password. Give a story URL, or the Jira site once for a bare key.
- **Or pasting.** With no browser tools, as in Codex, it asks you to paste the story, its comments
  and the neighbours it names.
- **Your team's sources.** It asks once where the team keeps its API contract pages, data model
  and decision records, or none.
- **`gh` signed in**, only when you ask it to read private repos.

It only reads Jira. It posts a comment or updates a story only when you ask, after showing you the
exact text and waiting for your yes.

## What you get

For each story, in chat:

- a verdict: Ready, or Not ready with one line why;
- at most five items, each with its evidence and the check it came from, split into "Needed
  before refinement" and "Worth considering";
- the open questions, each for the PO, UCD or Dev, with its source linked;
- the proposed story in the template, with each unanswered point left as a `[GAP: <question>]`.

Then what spans the stories, anything found on the way (such as a credential pasted in a comment,
to remove and rotate), and how it read Jira and which sources, service context and repos it used.

When an item is noise or something was missed, say so: it names the check and suggests a pull
request to this toolkit.

## The template

The proposed story takes the shape in [references/story-template.md](references/story-template.md):
who, what and why; context; numbered Given / When / Then scenarios with one behaviour each; out of
scope; links; open questions. A story written in it from the start is quicker to refine.

## Examples

Made-up stories with the output each should give. Run one with "pre-refine the example
`api-story.md`"; the verdict and items should match, the wording may differ.

| Story | Expected output | Shows |
| ----- | --------------- | ----- |
| [api-story.md](examples/api-story.md) | [api-story-expected.md](examples/api-story-expected.md) | An API story that is not ready |
| [ui-story.md](examples/ui-story.md) | [ui-story-expected.md](examples/ui-story-expected.md) | A screen story with a standards item |
| [ready-story.md](examples/ready-story.md) | [ready-story-expected.md](examples/ready-story-expected.md) | A story in the template that is ready |
