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

The skills run as `/wma-ai-toolkit:<skill>`, for example `/wma-ai-toolkit:commit`. To take a
change merged here, see [Update the toolkit](#update-the-toolkit).

## Install for Codex

```bash
curl -fsSLO https://raw.githubusercontent.com/DEFRA/waste-manage-account-ai-toolkit/main/install.sh
bash install.sh
```

`install.sh` clones the toolkit to
`${XDG_DATA_HOME:-$HOME/.local/share}/waste-manage-account-ai-toolkit` and links each skill into
`~/.agents/skills`, and links the toolkit itself at `~/.wma-ai-toolkit`, the fixed path a repo's
`AGENTS.md` gives Codex for `shared-instructions.md`. The skills run as `$<skill>`, for example
`$commit`. To take a change merged here, see [Update the toolkit](#update-the-toolkit).

## Update the toolkit

Claude Code and Codex each keep their own copy of the toolkit on your machine. A change merged
here reaches you only when that copy is updated, and a session that is already open keeps the
copy it started with.

### Update now

Run this in a terminal. For Claude Code, run it from the folder of a repo
that uses the toolkit, so the repo's own install is updated too:

```bash
claude plugin marketplace update waste-manage-account-ai-toolkit && claude plugin update wma-ai-toolkit@waste-manage-account-ai-toolkit --scope user && claude plugin update wma-ai-toolkit@waste-manage-account-ai-toolkit --scope project
```

For Codex, from any folder:

```bash
bash ~/.wma-ai-toolkit/install.sh
```

Then start a new session. In an open Claude Code session, `/reload-plugins` loads the new copy
instead.

### Claude Code

The command above does three things:

1. `claude plugin marketplace update` fetches the latest `main` of this repo. It updates no
   plugin by itself.
2. `--scope user` updates the install from [Install for Claude Code](#install-for-claude-code).
3. `--scope project` updates the install that a consuming repo's `.claude/settings.json`
   enables. Claude Code records it per repo folder, so run the command again from another
   consuming repo if that one still has the old copy.

Each update prints one of:

- `Plugin "wma-ai-toolkit" updated from <old> to <new> ... Restart to apply changes.`
- `wma-ai-toolkit is already at the latest version (<version>).`

**Automatic updates.** A repo onboarded with [templates/settings.json](templates/settings.json)
turns on auto-update for this marketplace once you trust the repo's folder. After your first
message in a session, Claude Code waits up to ten minutes, updates the plugin and shows
`Plugin updated: wma-ai-toolkit · Run /reload-plugins to apply`. Run `/reload-plugins`, or let
the next session pick it up. Auto-update does not run when `DISABLE_AUTOUPDATER=1`,
`DISABLE_UPDATES=1` or `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1` is set, unless
`FORCE_AUTOUPDATE_PLUGINS=1` is set too.

**Inside a session.** Run `/plugin`, open the **Marketplaces** tab, select
`waste-manage-account-ai-toolkit` and choose **Update marketplace**. The same menu turns
auto-update on or off. To update the plugin alone, open the **Installed** tab, select
`wma-ai-toolkit` and choose **Update now**.

### Codex

`install.sh` pulls the latest `main` into its clone and links the skills again. `~/.wma-ai-toolkit`
points at that clone, so the command works wherever you first downloaded `install.sh`. It prints
`Already up to date.` or the pulled changes, then `Installed <n> skills to ~/.agents/skills`.
Codex has no automatic update: its copy changes only when you run the command.

### Ask your tool to do it

You can paste one of these prompts into a session instead. Start a new session afterwards, or in
Claude Code run `/reload-plugins`.

Claude Code, opened in a repo that uses the toolkit:

```text
Update the wma-ai-toolkit plugin. Run `claude plugin marketplace update waste-manage-account-ai-toolkit`, then `claude plugin update wma-ai-toolkit@waste-manage-account-ai-toolkit --scope user` and `claude plugin update wma-ai-toolkit@waste-manage-account-ai-toolkit --scope project`. Then run `claude plugin list` and tell me the wma-ai-toolkit version for each scope.
```

Codex:

```text
Run `bash ~/.wma-ai-toolkit/install.sh` to update the Manage Account AI toolkit, then run `git -C ~/.wma-ai-toolkit log -1 --oneline` and tell me the commit it shows.
```

Codex needs network access for the pull, so it may ask you to approve the command.

### Check which version you have

The latest commit on `main`:

```bash
git ls-remote https://github.com/DEFRA/waste-manage-account-ai-toolkit.git main
```

In Claude Code, `claude plugin list` shows `Version:` for each scope: the first 12 characters of
the commit the plugin came from. In Codex, `git -C ~/.wma-ai-toolkit log -1 --oneline` shows the
commit. Either should match the start of the commit `git ls-remote` prints.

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
request there, once each developer's copy is updated as
[Update the toolkit](#update-the-toolkit) says.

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
