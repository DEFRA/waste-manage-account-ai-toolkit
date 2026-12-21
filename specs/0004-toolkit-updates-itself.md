# The toolkit updates itself in Claude Code and Codex

| | |
|---|---|
| Type | Improvement (tooling). A merged change to the toolkit reaches every developer with no step of theirs: Claude Code's plugin auto-update also runs in the Claude desktop app, and Codex gets the toolkit as a plugin that it updates itself. The skills and rules themselves, and Claude Code's install, do not change. |
| Priority | P2. Nothing is blocked, but developers in the Claude desktop app and in Codex keep running an old copy of the toolkit until they update it by hand, and nothing tells them to. |
| Parent | `specs/0001-centralise-ai-skills-and-rules.md`, whose Codex install this replaces. No Jira story. |
| Risk | Medium (see Risks) |
| Source | Refinement with the author, 1 December 2026. The Claude desktop app's process environment and Claude Code 2.1.322, checked 1 December 2026. Codex CLI 0.164.0 run against this repo in throwaway `CODEX_HOME` folders, 1 December 2026. Claude Code documentation (environment variables, settings, discover plugins) and OpenAI's Codex plugin documentation (plugins, build plugins, config reference, hooks), read 1 December 2026. Closed pull request DEFRA/waste-manage-account-ai-toolkit#10, whose change this spec carries. |

## Problem/Opportunity

The README's "Change control" says a merged change reaches every consuming repo with no pull
request there. It does not reach every developer: after a toolkit pull request merges, many keep
running the old skills and rules.

**Claude Code in the desktop app.** A consuming repo's `.claude/settings.json`, copied from
`templates/settings.json`, declares this marketplace with `autoUpdate: true`. On 1 December 2026
the Claude desktop app started Claude Code with `DISABLE_AUTOUPDATER=1` in its environment (seen
in the process tree of a desktop app session; a login shell does not set it). Claude Code's
environment variable documentation says that `DISABLE_AUTOUPDATER` also turns off plugin
auto-updates, that `FORCE_AUTOUPDATE_PLUGINS=1` will "force plugin auto-updates even when the main
auto-updater is disabled", and that `env` values in a settings file take effect "no matter how
`claude` was launched". So in the desktop app the toolkit stays on the version first installed.

**Codex.** Spec 0001 gave Codex its own install: `install.sh` clones this repo to
`${XDG_DATA_HOME:-$HOME/.local/share}/waste-manage-account-ai-toolkit`, links each
`skills/<name>` into `~/.agents/skills/<name>`, and links the clone at `~/.wma-ai-toolkit`, the
path a consuming repo's `AGENTS.md` gives Codex for `shared-instructions.md`. Codex has no
auto-update for it: the clone changes only when the developer runs `install.sh` again.

**What is in place and what was checked.** Checked on 1 December 2026:

1. Claude Code: with `DISABLE_AUTOUPDATER=1` set by the launcher, a project
   `.claude/settings.json` holding `"env": { "FORCE_AUTOUPDATE_PLUGINS": "1" }` gave Claude Code
   `FORCE_AUTOUPDATE_PLUGINS=1`; a folder without that file gave nothing.
2. Codex 0.164.0 has plugins and Git marketplaces. `codex plugin marketplace add
   DEFRA/waste-manage-account-ai-toolkit` accepts this repo as it is: Codex reads
   `.claude-plugin/marketplace.json`. `codex plugin add
   wma-ai-toolkit@waste-manage-account-ai-toolkit` installs the plugin with its five skills.
3. Codex lists them as `wma-ai-toolkit:commit`, `wma-ai-toolkit:pr-preflight`,
   `wma-ai-toolkit:pr-review`, `wma-ai-toolkit:slice-deliver` and `wma-ai-toolkit:spec-clarify`,
   the same names as in Claude Code.
4. A trusted repo whose `.codex/config.toml` declares the marketplace and enables the plugin gets
   it installed when a Codex session starts there, with nothing run by hand.
5. When a Codex session starts, Codex fetches the Git marketplace again and updates the installed
   plugin: a commit pushed to the marketplace's branch reached the installed skills at the next
   session start. `codex plugin marketplace upgrade` does the same on demand.
6. The installed plugin lives at
   `${CODEX_HOME:-~/.codex}/plugins/cache/waste-manage-account-ai-toolkit/wma-ai-toolkit/local/`.
   The last folder is `local` because `.claude-plugin/plugin.json` has no `version`.
7. Running `codex plugin marketplace add` again with the same source exits 0 and changes nothing,
   and `codex plugin add` can be run again. Adding the same marketplace name from another source
   fails with `already added from a different source; remove it before adding this source`.
8. Codex plugin hooks are switched off (`plugin_hooks` is `removed` in `codex features list`), so
   `hooks/session-start.sh` loads nothing in Codex. Codex keeps reading `shared-instructions.md`
   through `AGENTS.md`.

The Manage Account team benefits: every developer using the toolkit. Success is that a developer
in an onboarded repo, in the Claude desktop app, the Claude Code CLI or Codex, never runs anything
to stay current, and that an existing Codex user runs `install.sh` once to move from the clone to
the plugin.

## Proposed Solution

### Claude Code settings

`templates/settings.json` gains an `env` block after `attribution`:

```json
"env": {
  "FORCE_AUTOUPDATE_PLUGINS": "1"
}
```

This repo's `.claude/settings.json` stays identical to the template.

### Codex project config

A new `templates/codex-config.toml`, which a consuming repo copies to `.codex/config.toml`:

```toml
# The Manage Account AI toolkit, as a Codex plugin. Codex installs it and keeps it up to date
# at the start of each session once you trust this repo.
[marketplaces.waste-manage-account-ai-toolkit]
source_type = "git"
source = "https://github.com/DEFRA/waste-manage-account-ai-toolkit.git"

[plugins."wma-ai-toolkit@waste-manage-account-ai-toolkit"]
enabled = true
```

This repo gets the same file as its own `.codex/config.toml`.

### AGENTS.md template and skills

- `templates/AGENTS.md`, under "AI toolkit": Codex reads
  `${CODEX_HOME:-~/.codex}/plugins/cache/waste-manage-account-ai-toolkit/wma-ai-toolkit/local/shared-instructions.md`
  before any task, in place of `~/.wma-ai-toolkit/shared-instructions.md`. If that file is
  missing, the developer trusts the repo in Codex and starts a new session, or runs `install.sh`.
  The line about running `install.sh` again to update goes.
- Each `SKILL.md` that names its Codex form, such as `$spec-clarify` in Usage, names
  `$wma-ai-toolkit:<skill>`.

### install.sh

`install.sh` keeps its name, its download URL and its `--dir` flag, and changes what it does:

1. When `codex` is not on the PATH, exit 1 with `install.sh: codex not found on the PATH`, before
   changing anything.
2. Add the marketplace and install the plugin, for use outside an onboarded repo:
   `codex plugin marketplace add DEFRA/waste-manage-account-ai-toolkit`, then
   `codex plugin add wma-ai-toolkit@waste-manage-account-ai-toolkit`. When the marketplace is
   already added from another source (after `--dir`), run
   `codex plugin marketplace remove waste-manage-account-ai-toolkit` and add it again. A failing
   `codex` call stops the script with a non-zero exit and codex's message, and nothing is cleaned
   up, so the old install still works.
3. With `--dir <path>`, used to test a branch: when the folder is missing, exit 1 with
   `install.sh: <path> is not a folder` before any `codex` call; otherwise run
   `codex plugin marketplace remove waste-manage-account-ai-toolkit` (its failure ignored, since
   the marketplace may not be added yet), `codex plugin marketplace add <path>`, then
   `codex plugin add ...` as above.
4. Only after the plugin is installed, clean up the install of spec 0001:
   - remove each symlink in `~/.agents/skills` whose target is inside the old clone folder, or
     inside `skills/` of the folder `~/.wma-ai-toolkit` links to (a checkout, after the old
     `install.sh --dir`); symlinks to anywhere else and real folders stay;
   - remove `~/.wma-ai-toolkit` when it is a symlink; when it is a real folder, leave it, print
     `install.sh: ~/.wma-ai-toolkit is not a symlink; remove it by hand` and exit 1;
   - leave the old clone folder in place and print its path, saying it can be deleted: the script
     never deletes a folder a developer may have worked in.
5. Print `Installed wma-ai-toolkit as a Codex plugin; start a new Codex session to use it` and
   exit 0.

An unknown flag prints the usage and exits 2, as today.

### README update guide

- "Install for Claude Code": replace "Claude Code then takes updates from this repo" with how
  updates arrive: the consuming repo's settings turn on auto-update and set
  `FORCE_AUTOUPDATE_PLUGINS=1`, so it also runs in the Claude desktop app; a few minutes into a
  session Claude Code shows `Plugin updated: wma-ai-toolkit · Run /reload-plugins to apply`; the
  new version loads after `/reload-plugins` or in the next session.
- "Install for Codex": an onboarded repo's `.codex/config.toml` installs the plugin and Codex
  updates it at the start of each session once the repo is trusted; `install.sh` is for use
  outside an onboarded repo and for moving from the old install, once.
- A new "Updates" section, after the two install sections:
  - what each tool shows when an update lands, and that an open session keeps its copy until
    `/reload-plugins` (Claude Code) or a new session (Codex);
  - a manual fallback when an update does not arrive: in Claude Code, `/plugin`, Marketplaces,
    `waste-manage-account-ai-toolkit`, "Update marketplace", or in a terminal
    `claude plugin marketplace update waste-manage-account-ai-toolkit` then
    `claude plugin update wma-ai-toolkit@waste-manage-account-ai-toolkit --scope user` and
    `--scope project` from the repo's folder; in Codex, `codex plugin marketplace upgrade`;
  - how to check the installed version: `claude plugin list` shows `Version:`, the first 12
    characters of the commit; `git ls-remote https://github.com/DEFRA/waste-manage-account-ai-toolkit.git main`
    shows the latest.
- "Onboard a repo": step 3 says `templates/settings.json` also keeps the plugin up to date; a new
  step copies `templates/codex-config.toml` to `.codex/config.toml`; a repo onboarded earlier
  copies both changes.
- "Change control": a merged change reaches developers through these automatic updates.
- "Test a change to the toolkit": for Codex, `bash install.sh --dir .`, and `bash install.sh` to
  go back.

### Constraints and layout

- `doc/constraints.md`, under Code: `.claude-plugin/plugin.json` has no `version`, because Codex
  installs the plugin under a folder named after it and `AGENTS.md` names that folder `local`.
- This repo's `AGENTS.md`: the layout block gains `templates/codex-config.toml` and
  `.codex/config.toml`.

### Verification

`verify.sh` gains three checks, each failing with a message naming the file:

- `templates/settings.json` sets `env.FORCE_AUTOUPDATE_PLUGINS` to `"1"`, and this repo's
  `.claude/settings.json` is identical to it.
- `.claude-plugin/plugin.json` has no `version` key.
- `templates/codex-config.toml` names the marketplace from `.claude-plugin/marketplace.json`'s
  `name` and the plugin key `<plugin>@<marketplace>` from the two manifests, and this repo's
  `.codex/config.toml` is identical to it.

### Drift check

`scripts/check-consumer.sh` also reports an onboarded consuming repo that would not take updates,
so a repo that misses its follow-up pull request is flagged by the session-start hook and by
`pr-preflight`. Each finding names the file, and the check still only reads and exits 0:

- `.claude/settings.json` missing: `.claude/settings.json: not found; copy templates/settings.json from the toolkit`.
- `.claude/settings.json` without `"FORCE_AUTOUPDATE_PLUGINS": "1"`:
  `.claude/settings.json: does not set FORCE_AUTOUPDATE_PLUGINS to "1"; copy the env block of templates/settings.json`.
  The check reads the file as text, so it needs no `jq` in the consuming repo.
- `.codex/config.toml` missing: `.codex/config.toml: not found; copy templates/codex-config.toml from the toolkit`.
- `.codex/config.toml` lacking a line of `templates/codex-config.toml` that is neither blank nor a
  comment: `.codex/config.toml: lacks the line '<line>'`, one finding per line. A repo may add its
  own Codex settings around them.
- A file that exists but cannot be read: `check-consumer.sh: cannot read <file>` on stderr, as for
  the other files the check reads.

The README's "Drift check" section names the two new findings.

### Work breakdown

One pull request: about 750 changed lines with this spec, within the size guide, and one concern,
the toolkit reaching developers by itself; the README, `verify.sh` and drift check changes touch
both tools.

| Slice | Work | Verified by |
|---|---|---|
| 1 | Everything above: `templates/settings.json`, `.claude/settings.json`, `templates/codex-config.toml`, `.codex/config.toml`, `templates/AGENTS.md`, the `SKILL.md` Usage lines, `install.sh`, `README.md`, `doc/constraints.md`, `AGENTS.md`, the three `verify.sh` checks and the drift check findings in `scripts/check-consumer.sh`. | `tests/install.bats`, with a stub `codex` that records its arguments: criteria 1 to 9. `tests/verify.bats`: criteria 10 to 12. `tests/check-consumer.bats`: criteria 13 to 15. The manual checks in Notes. |

## Acceptance Criteria

- [ ] 1. With `codex` on the PATH, `install.sh` runs `codex plugin marketplace add DEFRA/waste-manage-account-ai-toolkit` and then `codex plugin add wma-ai-toolkit@waste-manage-account-ai-toolkit`, prints the installed message and exits 0, each time it is run.
- [ ] 2. Without `codex` on the PATH, `install.sh` exits 1 with `codex not found on the PATH` and changes no file.
- [ ] 3. When a `codex` call fails, `install.sh` exits non-zero and leaves the old skill links and `~/.wma-ai-toolkit` in place.
- [ ] 4. `install.sh` removes the symlinks in `~/.agents/skills` that point into the old clone folder, or into `skills/` of the checkout that `~/.wma-ai-toolkit` links to, and keeps a symlink pointing elsewhere and a real folder there.
- [ ] 5. `install.sh` removes `~/.wma-ai-toolkit` when it is a symlink; when it is a real folder, it leaves it, says so and exits 1.
- [ ] 6. `install.sh --dir <folder>` removes the marketplace and adds the folder as its source.
- [ ] 7. `install.sh --dir <missing>` exits 1 with `is not a folder` and makes no `codex` call.
- [ ] 8. After `--dir`, `install.sh` without it removes the marketplace and adds the Git source again.
- [ ] 9. `install.sh` with an unknown flag prints the usage and exits 2.
- [ ] 10. `verify.sh` fails when `templates/settings.json` does not set `FORCE_AUTOUPDATE_PLUGINS` to `"1"`, or when `.claude/settings.json` differs from it.
- [ ] 11. `verify.sh` fails when `.claude-plugin/plugin.json` has a `version` key.
- [ ] 12. `verify.sh` fails when `templates/codex-config.toml` names another marketplace or plugin than the manifests, or when `.codex/config.toml` differs from it.
- [ ] 13. `check-consumer.sh` reports an onboarded repo with no `.claude/settings.json`, or one that does not set `FORCE_AUTOUPDATE_PLUGINS` to `"1"`, and reports nothing for one copied from `templates/settings.json`.
- [ ] 14. `check-consumer.sh` reports an onboarded repo with no `.codex/config.toml`, and each line of `templates/codex-config.toml` (not blank, not a comment) that the repo's file lacks, and reports nothing for a copy of the template with the repo's own settings added.
- [ ] 15. `check-consumer.sh` still exits 0 with these findings, says on stderr when it cannot read one of the two files, and checks neither file in a folder that is not onboarded.

## Out of Scope

- Each consuming repo's copy of the new `.claude/settings.json` `env` block, `.codex/config.toml`
  and `AGENTS.md` line: one pull request per repo after this one merges.
- Claude Code's install, and its auto-update outside the desktop app, which already works.
- A Codex-native `plugin.json` or `.agents/plugins/marketplace.json`: Codex reads the existing
  `.claude-plugin/` manifests.
- Deleting the old Codex clone folder: `install.sh` only says where it is.
- Running the session-start hook in Codex: Codex plugin hooks are off.

## Decisions

| Topic | Decision |
|---|---|
| Claude Code in the desktop app | `templates/settings.json` sets `FORCE_AUTOUPDATE_PLUGINS=1` in `env`, so plugin auto-update runs although the desktop app starts Claude Code with `DISABLE_AUTOUPDATER=1`. A setting in each repo, not on each machine, so no developer acts. Author, 1 December 2026. |
| Codex install | Codex installs the toolkit as a plugin from this repo's Git marketplace, declared in a consuming repo's `.codex/config.toml`, and updates it at each session start. Supersedes spec 0001's Codex install (clone and skill symlinks by `install.sh`) and its "Codex skills folder" decision. Author, 1 December 2026. |
| install.sh | Kept: it installs the plugin for use outside an onboarded repo and removes spec 0001's links, so an existing Codex user runs it once. Author, 1 December 2026. |
| Shared instructions path in Codex | `AGENTS.md` names the installed plugin's `shared-instructions.md`, not `~/.wma-ai-toolkit`, so a new Codex user needs no step. This holds while `plugin.json` has no `version`, which `verify.sh` checks. Author, 1 December 2026. |
| README | Explains automatic updates in both tools, a manual fallback and how to check the installed version. Author, 1 December 2026. |
| One spec, one pull request | Claude Code and Codex together, replacing closed pull request DEFRA/waste-manage-account-ai-toolkit#10. Author, 1 December 2026. |
| Consuming repos | Out of this spec; one pull request per repo afterwards. Author, 1 December 2026. |
| Codex skill names | `$wma-ai-toolkit:<skill>`, the names Codex 0.164.0 lists for the plugin's skills. Checked 1 December 2026. |
| Skill READMEs | Each skill's `README.md` names its Codex form `$wma-ai-toolkit:<skill>` too, so it matches the `SKILL.md`. Assumed by the planner, 18 December 2026: the safer choice, as the old `$<skill>` names stop working. |
| install.sh source conflict | `install.sh` reads codex's output for `already added from a different source` to know the marketplace has another source, then removes and adds it again. Tests use a stub `codex` that keeps the source in a file. Assumed by the planner, 18 December 2026. |
| install.sh old clone message | When the old clone folder exists, `install.sh` prints `install.sh: the old install at <path> is no longer used; you can delete it`. Assumed by the planner, 18 December 2026. |
| Old `--dir` skill links | `install.sh` also removes skill links into `skills/` of the folder `~/.wma-ai-toolkit` links to, so links left by the old `install.sh --dir <checkout>` do not show as duplicate skills in Codex. Raised in review of DEFRA/waste-manage-account-ai-toolkit#26; author, 18 December 2026. |
| Drift check for updates | `scripts/check-consumer.sh` reports a consuming repo without the settings `env` block or `.codex/config.toml`, so a repo that misses its follow-up pull request does not stay on an old toolkit version unnoticed. Part of this spec, not a new one. Raised in review of DEFRA/waste-manage-account-ai-toolkit#26; author, 21 December 2026. |
| Type, priority, risk | Improvement, P2, medium. Author, 1 December 2026. |

## Open Questions

None blocking. Two behaviours were not seen end to end and are checked after merge (see Risks):
a plugin update landing in a Claude desktop app session, and the Codex desktop app updating at
session start.

## Dependencies

- Claude Code with plugin auto-update and `FORCE_AUTOUPDATE_PLUGINS`; 2.1.322 was checked.
- Codex CLI with plugin support; 0.164.0 was checked.
- Each developer trusts the consuming repo: Claude Code applies a project's `env` and marketplace
  settings, and Codex loads a project's `.codex/config.toml`, only for a trusted folder.

## Risks

Medium.

- **Tool behaviour can change.** The desktop app's `DISABLE_AUTOUPDATER=1`, Codex's Git
  marketplaces, its refresh at session start and its `local` folder were observed, not read in a
  versioned document. If a later version changes them, updates or the `AGENTS.md` path break. The
  manual checks in Notes are repeated when either tool changes how plugins update.
- **Not seen end to end.** A Claude desktop app session showing `Plugin updated` after a merge,
  and the Codex desktop app refreshing at session start, were not observed. The first toolkit
  merge after this one is the check; until then the README's manual fallback applies.
- **Forced updates for other marketplaces.** `FORCE_AUTOUPDATE_PLUGINS=1` applies to every
  marketplace with auto-update on in that repo's sessions, not only this one. Those are
  marketplaces the developer already chose to auto-update.
- **Duplicate skills until cleanup.** An existing Codex user who never runs `install.sh` sees both
  the old `commit` and the plugin's `wma-ai-toolkit:commit`. The README says to run it once.
- **New warnings in every consuming repo.** Once this merges, the session-start hook warns in each
  onboarded repo until its follow-up pull request copies the two files. That is the intent, and
  the warnings name the file to copy.

## Notes

- Manual checks, run on 1 December 2026 and repeated for the pull request:
  - Claude Code: in a folder whose `.claude/settings.json` holds only the new `env` block,
    `DISABLE_AUTOUPDATER=1 claude -p` reports `FORCE_AUTOUPDATE_PLUGINS=1`; in a folder without it,
    nothing.
  - Codex, in throwaway `CODEX_HOME` folders: a trusted repo with `.codex/config.toml` from the
    template gets `wma-ai-toolkit` installed when a session starts; `codex debug prompt-input`
    lists the five `wma-ai-toolkit:<skill>` skills; a commit pushed to the marketplace's branch
    reaches the installed skills at the next session start.
- Found while delivering slices with `slice-deliver`, separately from this work: `slice.sh` failed
  on a branch whose upstream had been deleted. Fixed and merged in
  DEFRA/waste-manage-account-ai-toolkit#9, outside this spec.
- Branch: `toolkit-updates-itself`.
