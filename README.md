# waste-manage-account-ai-toolkit

The shared AI-assisted development skills and rules for the Manage Account repos. Claude Code
and Codex both install it as the `wma-ai-toolkit` plugin and keep it up to date. Each consuming
repo keeps a thin `AGENTS.md`, with its Repo profile, a `doc/constraints.md` with its repo-only
rules, a `.claude/settings.json` and a `.codex/config.toml`. Its `AGENTS.md` sends the tool to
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
`--marketplace` flag on `plugin install` exists only in recent versions. Start a new Claude Code
session afterwards. The `/plugin` commands inside a session do the same through a dialog.

An onboarded repo's `.claude/settings.json` turns on auto-update for this marketplace and sets
`FORCE_AUTOUPDATE_PLUGINS=1`, so updates also arrive in the Claude desktop app, which starts
Claude Code with its own auto-updater turned off. A few minutes into a session, Claude Code shows
`Plugin updated: wma-ai-toolkit · Run /reload-plugins to apply`; the new version loads after
`/reload-plugins` or in the next session. The skills run as `/wma-ai-toolkit:<skill>`, for example
`/wma-ai-toolkit:commit`.

## Install for Codex

An onboarded repo's `.codex/config.toml` declares this repo as a Git marketplace and enables the
plugin. Once you trust the repo in Codex, Codex installs the plugin when a session starts there,
and updates it at the start of each session. You run nothing.

Outside an onboarded repo, or to move from the old install that cloned the toolkit and linked its
skills into `~/.agents/skills`, run `install.sh` once, with `codex` on the PATH:

```bash
curl -fsSLO https://raw.githubusercontent.com/DEFRA/waste-manage-account-ai-toolkit/main/install.sh
bash install.sh
```

`install.sh` adds the marketplace and installs the plugin with `codex plugin`, then removes the old
install's skill links and `~/.wma-ai-toolkit`. It leaves the old clone folder in place and prints
its path, which you can delete. Start a new Codex session afterwards. The skills run as
`$wma-ai-toolkit:<skill>`, for example `$wma-ai-toolkit:commit`.

## Updates

- **What you see.** Claude Code shows
  `Plugin updated: wma-ai-toolkit · Run /reload-plugins to apply` when an update lands; Codex
  updates the plugin as a session starts. An open session keeps its copy until `/reload-plugins`
  in Claude Code, or until a new session in Codex.
- **When an update does not arrive.** In Claude Code, open `/plugin`, Marketplaces,
  `waste-manage-account-ai-toolkit`, and choose "Update marketplace". Or, in a terminal, run
  `claude plugin marketplace update waste-manage-account-ai-toolkit`, then
  `claude plugin update wma-ai-toolkit@waste-manage-account-ai-toolkit --scope user`, and the same
  command with `--scope project` from the repo's folder. In Codex, run
  `codex plugin marketplace upgrade`.
- **Which version you have.** `claude plugin list` shows `Version:`, the first 12 characters of
  the commit installed. The latest commit on `main` is the one this prints:

  ```bash
  git ls-remote https://github.com/DEFRA/waste-manage-account-ai-toolkit.git main
  ```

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
   which the plugin loads in Claude Code and Codex reads in its plugin cache, at
   `${CODEX_HOME:-~/.codex}/plugins/cache/waste-manage-account-ai-toolkit/wma-ai-toolkit/local/`.
2. Copy [templates/constraints.md](templates/constraints.md) to the repo's `doc/constraints.md`
   and fill in the rules that exist only in that repo.
3. Copy [templates/settings.json](templates/settings.json) to the repo's `.claude/settings.json`,
   so Claude Code prompts each developer to install the plugin, keeps it up to date, also in the
   Claude desktop app, and adds no co-author trailer to commits or footer to pull requests.
4. Copy [templates/codex-config.toml](templates/codex-config.toml) to the repo's
   `.codex/config.toml`, so Codex installs the plugin and keeps it up to date once the repo is
   trusted.
5. Copy [templates/CLAUDE.md](templates/CLAUDE.md) to the repo's `CLAUDE.md`, so Claude Code
   reads `AGENTS.md`.
6. Copy [templates/PULL_REQUEST_TEMPLATE.md](templates/PULL_REQUEST_TEMPLATE.md) to the repo's
   `.github/PULL_REQUEST_TEMPLATE.md` and replace each `<...>` with what is particular to the repo.
7. Add the lines of [templates/gitignore](templates/gitignore) to the repo's `.gitignore`.

A repo onboarded earlier copies the current `templates/settings.json` and
`templates/codex-config.toml` too.

## Change control

A change to a skill or rule is a reviewed pull request to this repo. Releases are tagged, so a bad
change can be reverted in one place. A merged change reaches every consuming repo with no pull
request there, and reaches every developer through the automatic updates in [Updates](#updates).

## Drift check

`scripts/check-consumer.sh` reports where a consuming repo's `AGENTS.md` or constraints file
restates a rule the toolkit owns, which parts of the toolkit's pull request template the
repo's template lacks, and whether the repo keeps the toolkit up to date: a `.claude/settings.json`
that sets `FORCE_AUTOUPDATE_PLUGINS` to `"1"`, and a `.codex/config.toml` with every line of
[templates/codex-config.toml](templates/codex-config.toml). It reports only; it edits nothing and
blocks nothing.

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
- **Codex:** switch the plugin's marketplace source to this checkout, and back to the Git source
  on `main` when you are done:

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
