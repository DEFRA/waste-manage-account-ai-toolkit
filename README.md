# waste-manage-account-ai-toolkit

The shared AI-assisted development skills and rules for the Manage Account repos. Claude Code
installs it as the `wma-ai-toolkit` plugin; Codex installs it with `install.sh`. Each consuming
repo keeps a thin `AGENTS.md`, with its Repo profile, a `doc/constraints.md` with its repo-only
rules, and a `.claude/settings.json`. Its `AGENTS.md` sends the tool to
[shared-instructions.md](shared-instructions.md) here for the skills and the shared rules. The
design is in [specs/0001-centralise-ai-skills-and-rules.md](specs/0001-centralise-ai-skills-and-rules.md).

## Install for Claude Code

A repo onboarded with `templates/settings.json` prompts you to install the plugin when you open
it. To install it by hand, run this in a terminal, not inside a Claude Code session:

```bash
claude plugin marketplace add DEFRA/waste-manage-account-ai-toolkit
```

```bash
claude plugin install wma-ai-toolkit@waste-manage-account-ai-toolkit
```

The first command adds this repo as a marketplace, and the second installs the plugin for your
user, with no dialog. Both work in every Claude Code version with plugins; the one-step
`--marketplace` flag on `plugin install` exists only in recent versions. Start a new Claude Code session afterwards. The `/plugin` commands inside
a session do the same through a dialog.

Claude Code then takes updates from this repo. The skills run as `/wma-ai-toolkit:<skill>`, for
example `/wma-ai-toolkit:commit`.

## Install for Codex

```bash
curl -fsSLO https://raw.githubusercontent.com/DEFRA/waste-manage-account-ai-toolkit/main/install.sh
bash install.sh
```

`install.sh` clones the toolkit to
`${XDG_DATA_HOME:-$HOME/.local/share}/waste-manage-account-ai-toolkit` and links each skill into
`~/.agents/skills`, and links the toolkit itself at `~/.wma-ai-toolkit`, the fixed path a repo's
`AGENTS.md` gives Codex for `shared-instructions.md`. Run `bash install.sh` again to update. The skills run as `$<skill>`, for
example `$commit`.

## Skills

- [`pre-refine`](skills/pre-refine/README.md): reviews Jira stories before refinement and
  proposes each story rewritten in a common template.
- [`spec-clarify`](skills/spec-clarify/README.md): turns a refined story, bug or idea into a spec
  by asking questions one topic at a time.
- [`slice-deliver`](skills/slice-deliver/README.md): builds one slice of a spec with the ralph
  loop and takes its pull request to ready for review.
- [`commit`](skills/commit/SKILL.md): commits changes as atomic Conventional Commits.
- [`pr-review`](skills/pr-review/README.md): reviews a colleague's pull request against its story,
  its spec and the repo's standards, and reports to you.
- [`pr-preflight`](skills/pr-preflight/README.md): checks your own pull request before review and
  fixes the mechanical findings.

## Onboard a repo

1. Copy [templates/AGENTS.md](templates/AGENTS.md) to the repo's `AGENTS.md` and fill in its
   description, its Repo profile and its few most important constraints. It stays thin: the
   skills and the rules come from [shared-instructions.md](shared-instructions.md) in the toolkit,
   which the plugin loads in Claude Code and Codex reads at `~/.wma-ai-toolkit`.
2. Copy [templates/constraints.md](templates/constraints.md) to the repo's `doc/constraints.md`
   and fill in the rules that exist only in that repo.
3. Copy [templates/settings.json](templates/settings.json) to the repo's `.claude/settings.json`,
   so Claude Code prompts each developer to install the plugin and adds no co-author trailer to
   commits or footer to pull requests.
4. Copy [templates/CLAUDE.md](templates/CLAUDE.md) to the repo's `CLAUDE.md`, so Claude Code
   reads `AGENTS.md`.
5. Copy [templates/PULL_REQUEST_TEMPLATE.md](templates/PULL_REQUEST_TEMPLATE.md) to the repo's
   `.github/PULL_REQUEST_TEMPLATE.md` and replace each `<...>` with what is particular to the repo.
6. Add the lines of [templates/gitignore](templates/gitignore) to the repo's `.gitignore`.

## Change control

A change to a skill or rule is a reviewed pull request to this repo. Releases are tagged, so a bad
change can be reverted in one place. A merged change reaches every consuming repo with no pull
request there.

## Drift check

`scripts/check-consumer.sh` reports where a consuming repo's `AGENTS.md` or constraints file
restates a rule the toolkit owns, and which parts of the toolkit's pull request template the
repo's template lacks. It reports only; it edits nothing and blocks nothing.

- **Claude Code:** the session-start hook runs the check and adds its findings to the session
  context as a warning, in an onboarded repo only: one whose `AGENTS.md` has a Repo profile.
- **Both tools:** the `pr-preflight` skill runs the check and lists its findings in its report.
- **By hand, also in Codex:** from the toolkit folder, run:

  ```bash
  scripts/check-consumer.sh <repo folder>
  ```

There is no marker that silences a line. A false hit is fixed in the toolkit, by narrowing or
removing the pattern in `RESTATED_RULE_PATTERNS`, in a pull request that adds the line as a
negative test case.

## Test a change to the toolkit

This repo's `.claude/settings.json` installs the plugin like any consuming repo, and the
installed plugin runs from Claude Code's plugin cache, which follows `main`. A session started
the usual way therefore runs `main`'s skills and hook, not your branch's. To run your branch's:

- **Claude Code:** start it from your branch's checkout with the branch loaded as the plugin:

  ```bash
  claude --plugin-dir .
  ```

  Run the changed skill in this repo, or start Claude Code in a consuming repo with
  `--plugin-dir` set to this checkout's path.
- **Codex:** link the skills to this checkout, and back to the installed copy when you are done:

  ```bash
  bash install.sh --dir .
  ```

  ```bash
  bash install.sh
  ```

## Before a pull request

Run the gate, `./verify.sh` then `bats tests/`, as `AGENTS.md` says. `./verify.sh` checks the
toolkit's own files and prints `PASS` when every check passes. The gate needs `shellcheck`, `jq`
and `bats`. Fill in [.github/PULL_REQUEST_TEMPLATE.md](.github/PULL_REQUEST_TEMPLATE.md), which
GitHub offers when you open the pull request, and read [doc/constraints.md](doc/constraints.md)
for this repo's own rules.
