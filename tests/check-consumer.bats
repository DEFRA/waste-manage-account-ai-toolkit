#!/usr/bin/env bats

bats_require_minimum_version 1.5.0

CHECK="$BATS_TEST_DIRNAME/../scripts/check-consumer.sh"

setup() {
  REPO="$BATS_TEST_TMPDIR/repo"
  mkdir -p "$REPO/.claude" "$REPO/.codex"
  cp "$BATS_TEST_DIRNAME/../templates/settings.json" "$REPO/.claude/settings.json"
  cp "$BATS_TEST_DIRNAME/../templates/codex-config.toml" "$REPO/.codex/config.toml"
}

write_onboarded_agents_md() {
  printf '# Repo\n## Repo profile\n\n| Entry | Value |\n|---|---|\n| Pull request template | `.github/PULL_REQUEST_TEMPLATE.md` |\n' > "$REPO/AGENTS.md"
  printf '%s\n' "$@" >> "$REPO/AGENTS.md"
  mkdir -p "$REPO/.github"
  cp "$BATS_TEST_DIRNAME/../templates/PULL_REQUEST_TEMPLATE.md" "$REPO/.github/PULL_REQUEST_TEMPLATE.md"
}

replace_template_line_starting_with() {
  local template="$REPO/.github/PULL_REQUEST_TEMPLATE.md"
  PREFIX="$1" REPLACEMENT="$2" awk '
    index($0, ENVIRON["PREFIX"]) == 1 { if (ENVIRON["REPLACEMENT"] != "") print ENVIRON["REPLACEMENT"]; next }
    { print }
  ' "$template" > "$template.new"
  mv "$template.new" "$template"
}

write_onboarded_repo_with_constraints() {
  write_onboarded_agents_md '' '## Constraints' '' 'Read [doc/constraints.md](doc/constraints.md) first.'
  mkdir -p "$REPO/doc"
  printf '%s\n' "$@" > "$REPO/doc/constraints.md"
}

@test "check-consumer.sh prints nothing for a folder with no AGENTS.md" {
  printf 'Follow the size guide.\n' > "$REPO/README.md"

  run "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "check-consumer.sh prints nothing when AGENTS.md has no Repo profile" {
  printf '# Repo\n\nThe Repo profile is described elsewhere. Follow the size guide.\n' > "$REPO/AGENTS.md"

  run "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "check-consumer.sh refuses a path that is not a folder" {
  printf 'text\n' > "$REPO/file.md"

  run --separate-stderr "$CHECK" "$REPO/file.md"

  [ "$status" -eq 2 ]
  [ -z "$output" ]
  [ "$stderr" = "check-consumer.sh: $REPO/file.md is not a folder" ]
}

@test "check-consumer.sh prints the usage line for an unknown flag" {
  run --separate-stderr "$CHECK" --foo

  [ "$status" -eq 2 ]
  [ -z "$output" ]
  [ "$stderr" = "Usage: check-consumer.sh [<repo folder>]" ]
}

@test "check-consumer.sh prints the usage line for a second argument" {
  run --separate-stderr "$CHECK" "$REPO" "$REPO"

  [ "$status" -eq 2 ]
  [ -z "$output" ]
  [ "$stderr" = "Usage: check-consumer.sh [<repo folder>]" ]
}

@test "check-consumer.sh reports a restated rule in AGENTS.md with its line" {
  write_onboarded_agents_md 'Slices follow the Size Guide.'

  run --separate-stderr "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [ "$output" = "AGENTS.md:7: restates a toolkit rule (matches 'size guide')" ]
}

@test "check-consumer.sh reports 800 as a whole number" {
  write_onboarded_agents_md 'A pull request stays under about 800 lines.'

  run "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ "$output" = "AGENTS.md:7: restates a toolkit rule (matches '800')" ]
}

@test "check-consumer.sh reports nothing for 8000, 1800, 8001 or a pointer line" {
  write_onboarded_agents_md \
    'The port is 8000.' \
    'It started in 1800.' \
    'The fallback port is 8001.' \
    "How a spec's work is sliced is the toolkit's rule."

  run "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "check-consumer.sh reports each restated rule in the linked constraints file" {
  write_onboarded_repo_with_constraints \
    '# Constraints' \
    'Keep a pull request under 800 lines.' \
    'Follow the SIZE GUIDE.' \
    'Every spec has a Work Breakdown.' \
    'Work is Split By behaviour.' \
    'A small change Stays One Spec.'

  run --separate-stderr "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [ "${lines[0]}" = "doc/constraints.md:2: restates a toolkit rule (matches '800')" ]
  [ "${lines[1]}" = "doc/constraints.md:3: restates a toolkit rule (matches 'size guide')" ]
  [ "${lines[2]}" = "doc/constraints.md:4: restates a toolkit rule (matches 'work breakdown')" ]
  [ "${lines[3]}" = "doc/constraints.md:5: restates a toolkit rule (matches 'split by')" ]
  [ "${lines[4]}" = "doc/constraints.md:6: restates a toolkit rule (matches 'stays one spec')" ]
  [ "${#lines[@]}" -eq 5 ]
}

@test "check-consumer.sh prints nothing for constraints with no restated rule" {
  write_onboarded_repo_with_constraints '# Constraints' 'Run the gate before every commit.'

  run "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "check-consumer.sh follows a ./ link with an anchor, only under Constraints" {
  write_onboarded_agents_md \
    'See [the readme](README.md).' \
    '' \
    '## Constraints' \
    '' \
    'Read [the code rules](./doc/constraints.md#code).'
  printf 'Follow the size guide.\n' > "$REPO/README.md"
  mkdir -p "$REPO/doc"
  printf '# Constraints\nFollow the size guide.\n' > "$REPO/doc/constraints.md"

  run "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ "$output" = "doc/constraints.md:2: restates a toolkit rule (matches 'size guide')" ]
}

@test "check-consumer.sh checks only AGENTS.md when there is no Constraints section" {
  write_onboarded_agents_md 'Follow the size guide.'
  mkdir -p "$REPO/doc"
  printf 'Follow the size guide.\n' > "$REPO/doc/constraints.md"

  run --separate-stderr "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [ "$output" = "AGENTS.md:7: restates a toolkit rule (matches 'size guide')" ]
}

@test "check-consumer.sh checks only AGENTS.md when Constraints has no link" {
  write_onboarded_agents_md 'Follow the size guide.' '' '## Constraints' '' 'Read doc/constraints.md first.'
  mkdir -p "$REPO/doc"
  printf 'Follow the size guide.\n' > "$REPO/doc/constraints.md"

  run --separate-stderr "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [ "$output" = "AGENTS.md:7: restates a toolkit rule (matches 'size guide')" ]
}

@test "check-consumer.sh checks only AGENTS.md when the linked file is missing" {
  write_onboarded_agents_md 'Follow the size guide.' '' '## Constraints' '' 'Read [doc/constraints.md](doc/constraints.md) first.'

  run --separate-stderr "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [ "$output" = "AGENTS.md:7: restates a toolkit rule (matches 'size guide')" ]
}

@test "check-consumer.sh leaves every fixture file unchanged" {
  write_onboarded_repo_with_constraints '# Constraints' 'Follow the size guide.'
  printf 'Stays one spec.\n' >> "$REPO/AGENTS.md"
  before_agents=$(cksum < "$REPO/AGENTS.md")
  before_constraints=$(cksum < "$REPO/doc/constraints.md")

  run "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -n "$output" ]
  [ "$(cksum < "$REPO/AGENTS.md")" = "$before_agents" ]
  [ "$(cksum < "$REPO/doc/constraints.md")" = "$before_constraints" ]
}

@test "check-consumer.sh scans the constraints file of an AGENTS.md with CRLF line endings" {
  printf '# Repo\r\n\r\n## Repo profile\r\n\r\n| Entry | Value |\r\n|---|---|\r\n| Pull request template | `.github/PULL_REQUEST_TEMPLATE.md` |\r\n\r\n## Constraints\r\n\r\nRead [doc/constraints.md](doc/constraints.md) first.\r\n' > "$REPO/AGENTS.md"
  mkdir -p "$REPO/.github"
  cp "$BATS_TEST_DIRNAME/../templates/PULL_REQUEST_TEMPLATE.md" "$REPO/.github/PULL_REQUEST_TEMPLATE.md"
  mkdir -p "$REPO/doc"
  printf 'Follow the size guide.\n' > "$REPO/doc/constraints.md"

  run --separate-stderr "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [ "$output" = "doc/constraints.md:1: restates a toolkit rule (matches 'size guide')" ]
}

@test "check-consumer.sh follows only the first link under Constraints" {
  write_onboarded_agents_md \
    '## Constraints' \
    '' \
    'Read [doc/constraints.md](doc/constraints.md) first.' \
    'Then read [doc/other.md](doc/other.md).'
  mkdir -p "$REPO/doc"
  printf 'Follow the size guide.\n' > "$REPO/doc/constraints.md"
  printf 'Follow the size guide.\n' > "$REPO/doc/other.md"

  run --separate-stderr "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [ "$output" = "doc/constraints.md:1: restates a toolkit rule (matches 'size guide')" ]
}

@test "check-consumer.sh ignores a link after the Constraints section ends" {
  write_onboarded_agents_md \
    '## Constraints' \
    '' \
    'Read doc/constraints.md first.' \
    '' \
    '## Layout' \
    '' \
    'See [doc/constraints.md](doc/constraints.md).'
  mkdir -p "$REPO/doc"
  printf 'Follow the size guide.\n' > "$REPO/doc/constraints.md"

  run --separate-stderr "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [ -z "$output" ]
}

@test "check-consumer.sh prints the findings of a file in line order" {
  write_onboarded_repo_with_constraints \
    'Follow the size guide.' \
    'Keep a pull request under 800 lines.' \
    'Split by the size guide.'

  run --separate-stderr "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [ "${lines[0]}" = "doc/constraints.md:1: restates a toolkit rule (matches 'size guide')" ]
  [ "${lines[1]}" = "doc/constraints.md:2: restates a toolkit rule (matches '800')" ]
  [ "${lines[2]}" = "doc/constraints.md:3: restates a toolkit rule (matches 'size guide')" ]
  [ "${lines[3]}" = "doc/constraints.md:3: restates a toolkit rule (matches 'split by')" ]
  [ "${#lines[@]}" -eq 4 ]
}

@test "check-consumer.sh says once that it cannot read the constraints file" {
  [ "$(id -u)" -ne 0 ] || skip "root can read a file with no permissions"
  write_onboarded_repo_with_constraints 'Follow the size guide.'
  printf 'Stays one spec.\n' >> "$REPO/AGENTS.md"
  chmod 000 "$REPO/doc/constraints.md"

  run --separate-stderr "$CHECK" "$REPO"
  chmod 644 "$REPO/doc/constraints.md"

  [ "$status" -eq 0 ]
  [ "$stderr" = "check-consumer.sh: cannot read doc/constraints.md" ]
  [ "$output" = "AGENTS.md:11: restates a toolkit rule (matches 'stays one spec')" ]
}

@test "check-consumer.sh follows a constraints link that has a title" {
  write_onboarded_agents_md '## Constraints' '' 'Read [c](doc/constraints.md "The constraints") first.'
  mkdir -p "$REPO/doc"
  printf 'Follow the size guide.\n' > "$REPO/doc/constraints.md"

  run --separate-stderr "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [ "$output" = "doc/constraints.md:1: restates a toolkit rule (matches 'size guide')" ]
}

@test "check-consumer.sh follows a constraints link in angle brackets" {
  write_onboarded_agents_md '## Constraints' '' 'Read [c](<doc/my constraints.md>) first.'
  mkdir -p "$REPO/doc"
  printf 'Follow the size guide.\n' > "$REPO/doc/my constraints.md"

  run --separate-stderr "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [ "$output" = "doc/my constraints.md:1: restates a toolkit rule (matches 'size guide')" ]
}

@test "check-consumer.sh says the template was not checked when the Repo profile has no entry" {
  printf '# Repo\n## Repo profile\n\n| Entry | Value |\n|---|---|\n\nFollow the size guide.\n' > "$REPO/AGENTS.md"

  run --separate-stderr "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [ "${lines[0]}" = "AGENTS.md:7: restates a toolkit rule (matches 'size guide')" ]
  [ "${lines[1]}" = "AGENTS.md: Repo profile has no 'Pull request template' entry; the template was not checked" ]
  [ "${#lines[@]}" -eq 2 ]
}

@test "check-consumer.sh reads the template entry only inside the Repo profile" {
  printf '# Repo\n## Repo profile\n\n| Entry | Value |\n|---|---|\n\n## Layout\n\n| Pull request template | `.github/PULL_REQUEST_TEMPLATE.md` |\n' > "$REPO/AGENTS.md"
  mkdir -p "$REPO/.github"
  cp "$BATS_TEST_DIRNAME/../templates/PULL_REQUEST_TEMPLATE.md" "$REPO/.github/PULL_REQUEST_TEMPLATE.md"

  run --separate-stderr "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [ "$output" = "AGENTS.md: Repo profile has no 'Pull request template' entry; the template was not checked" ]
}

@test "check-consumer.sh says the template was not checked when the named file is missing" {
  write_onboarded_agents_md 'Follow the size guide.'
  rm "$REPO/.github/PULL_REQUEST_TEMPLATE.md"

  run --separate-stderr "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [ "${lines[0]}" = "AGENTS.md:7: restates a toolkit rule (matches 'size guide')" ]
  [ "${lines[1]}" = ".github/PULL_REQUEST_TEMPLATE.md: not found; the template was not checked" ]
  [ "${#lines[@]}" -eq 2 ]
}

@test "check-consumer.sh says it cannot read the template and still reports the rest" {
  [ "$(id -u)" -ne 0 ] || skip "root can read a file with no permissions"
  write_onboarded_agents_md 'Follow the size guide.'
  chmod 000 "$REPO/.github/PULL_REQUEST_TEMPLATE.md"

  run --separate-stderr "$CHECK" "$REPO"
  chmod 644 "$REPO/.github/PULL_REQUEST_TEMPLATE.md"

  [ "$status" -eq 0 ]
  [ "$stderr" = "check-consumer.sh: cannot read .github/PULL_REQUEST_TEMPLATE.md" ]
  [ "$output" = "AGENTS.md:7: restates a toolkit rule (matches 'size guide')" ]
}

@test "check-consumer.sh finds a template entry padded with spaces and without backticks" {
  printf '# Repo\r\n## Repo profile\r\n\r\n| Entry | Value |\r\n|---|---|\r\n|   Pull request template   |   docs/pr.md   |\r\n' > "$REPO/AGENTS.md"

  run --separate-stderr "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [ "$output" = "docs/pr.md: not found; the template was not checked" ]
}

@test "check-consumer.sh reports a toolkit heading the template lacks" {
  write_onboarded_agents_md
  replace_template_line_starting_with '### Not covered' ''

  run --separate-stderr "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [ "$output" = ".github/PULL_REQUEST_TEMPLATE.md: lacks the heading '### Not covered'" ]
}

@test "check-consumer.sh reports a heading that is only inside a one-line comment" {
  write_onboarded_agents_md
  replace_template_line_starting_with '### Not covered' '<!-- ### Not covered -->'

  run --separate-stderr "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [ "$output" = ".github/PULL_REQUEST_TEMPLATE.md: lacks the heading '### Not covered'" ]
}

@test "check-consumer.sh reports a heading that is only inside a multi-line comment" {
  write_onboarded_agents_md
  replace_template_line_starting_with '### Not covered' $'<!-- kept for later\n### Not covered\n-->'

  run --separate-stderr "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [ "$output" = ".github/PULL_REQUEST_TEMPLATE.md: lacks the heading '### Not covered'" ]
}

@test "check-consumer.sh finds a heading followed by a comment, spaces or CRLF" {
  write_onboarded_agents_md
  replace_template_line_starting_with '### Not covered' $'### Not covered <!-- the repo\'s note -->\r'
  replace_template_line_starting_with '## Checklist' $'## Checklist   '

  run --separate-stderr "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [ -z "$output" ]
}

@test "check-consumer.sh reports each owned field the template lacks" {
  write_onboarded_agents_md
  replace_template_line_starting_with 'Jira:' ''
  replace_template_line_starting_with 'Spec:' ''
  replace_template_line_starting_with 'Size:' '<!-- over the guide, accepted in the spec -->'
  replace_template_line_starting_with '**Environment:**' ''
  replace_template_line_starting_with '**Preconditions:**' ''

  run --separate-stderr "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [ "${lines[0]}" = ".github/PULL_REQUEST_TEMPLATE.md: lacks the field 'Jira:'" ]
  [ "${lines[1]}" = ".github/PULL_REQUEST_TEMPLATE.md: lacks the field 'Spec:'" ]
  [ "${lines[2]}" = ".github/PULL_REQUEST_TEMPLATE.md: lacks the field 'Size:'" ]
  [ "${lines[3]}" = ".github/PULL_REQUEST_TEMPLATE.md: lacks the field '**Environment:**'" ]
  [ "${lines[4]}" = ".github/PULL_REQUEST_TEMPLATE.md: lacks the field '**Preconditions:**'" ]
  [ "${#lines[@]}" -eq 5 ]
}

@test "check-consumer.sh finds a field with the repo's own text after the label" {
  write_onboarded_agents_md
  replace_template_line_starting_with 'Jira:' 'Jira: none, tooling work'

  run --separate-stderr "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [ -z "$output" ]
}

@test "check-consumer.sh reports a field that is not at the start of a line" {
  write_onboarded_agents_md
  replace_template_line_starting_with 'Spec:' 'The Spec: none'

  run --separate-stderr "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [ "$output" = ".github/PULL_REQUEST_TEMPLATE.md: lacks the field 'Spec:'" ]
}

@test "check-consumer.sh reports the Size checklist item the template lacks" {
  write_onboarded_agents_md
  replace_template_line_starting_with '- [ ] Size counted' '- [ ] Size checked'

  run --separate-stderr "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [ "$output" = ".github/PULL_REQUEST_TEMPLATE.md: lacks the checklist item '- [ ] Size counted and given on the \`Size:\` line above'" ]
}

@test "check-consumer.sh reports the gate checklist item the template lacks" {
  write_onboarded_agents_md
  replace_template_line_starting_with '- [ ] Full gate run locally:' ''

  run --separate-stderr "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [ "$output" = ".github/PULL_REQUEST_TEMPLATE.md: lacks the checklist item '- [ ] Full gate run locally:'" ]
}

@test "check-consumer.sh reports the owned phrase the template lacks" {
  write_onboarded_agents_md
  replace_template_line_starting_with 'Size:' 'Size: <!-- N changed lines -->'

  run --separate-stderr "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [ "$output" = ".github/PULL_REQUEST_TEMPLATE.md: lacks 'over the guide, accepted in the spec'" ]
}

@test "check-consumer.sh reports a field that is only inside a one-line comment" {
  write_onboarded_agents_md
  replace_template_line_starting_with '**Environment:**' '<!-- **Environment:** -->'

  run --separate-stderr "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [ "$output" = ".github/PULL_REQUEST_TEMPLATE.md: lacks the field '**Environment:**'" ]
}

@test "check-consumer.sh reports a checklist item that is only inside a multi-line comment" {
  write_onboarded_agents_md
  replace_template_line_starting_with '- [ ] Full gate run locally:' $'<!-- kept for later\n- [ ] Full gate run locally: ./gate.sh\n-->'

  run --separate-stderr "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [ "$output" = ".github/PULL_REQUEST_TEMPLATE.md: lacks the checklist item '- [ ] Full gate run locally:'" ]
}

@test "check-consumer.sh prints nothing for a template customised for the repo" {
  write_onboarded_agents_md
  cat > "$REPO/.github/PULL_REQUEST_TEMPLATE.md" <<'TEMPLATE'
<!-- Title: ABC-1: Short summary. Use the story key, or no prefix for tooling work. -->

## Why

<!-- Say what the service gains from this change. -->

Jira: <!-- the story key, or "none" for tooling work -->
Spec: <!-- the file in specs/, or "none" -->
Size: <!-- N changed lines without the lock file; or: over the guide, accepted in the spec: <reason> -->
**Credentials:** <!-- the vault entry the reviewer needs -->

## What changed

- <!-- One bullet per behaviour of the service -->

## How to test

<!-- What a tester needs to check this change on the service.
     A tooling PR says "No behaviour change" and why. -->

**Environment:** <!-- npm run dev with the local stack up -->
**Preconditions:** <!-- a seeded account in the local database -->

### Steps

1. <!-- Sign in. Expected: the dashboard -->
2. <!-- Negative case: an expired session. Expected: the sign-in page -->

### Automated tests

- <!-- The unit and journey tests for this change -->

### Not covered

- <!-- What only the test environment can show -->

### Rollback

- <!-- How to undo the release -->

## Checklist

- [ ] Size counted and given on the `Size:` line above
- [ ] Full gate run locally: npm test, then npm run lint
- [ ] Unit and journey tests cover the change
- [ ] No personal data or secrets in code, logs or fixtures
- [ ] README and spec match the new behaviour
- [ ] Every new package pinned, with the reason in the description
- [ ] Accessibility checked on every changed page
- [ ] Feature flag named in the description
TEMPLATE

  run --separate-stderr "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [ -z "$output" ]
}

@test "check-consumer.sh reports a missing .claude/settings.json" {
  write_onboarded_agents_md
  rm "$REPO/.claude/settings.json"

  run --separate-stderr "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [ "$output" = ".claude/settings.json: not found; copy templates/settings.json from the toolkit" ]
}

@test "check-consumer.sh reports settings that do not force plugin auto-update" {
  write_onboarded_agents_md
  printf '{\n  "env": {\n    "FORCE_AUTOUPDATE_PLUGINS": "0"\n  }\n}\n' > "$REPO/.claude/settings.json"

  run --separate-stderr "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [ "$output" = '.claude/settings.json: does not set FORCE_AUTOUPDATE_PLUGINS to "1"; copy the env block of templates/settings.json' ]
}

@test "check-consumer.sh finds the auto-update setting written on one line" {
  write_onboarded_agents_md
  printf '{"permissions": {}, "env": {"FORCE_AUTOUPDATE_PLUGINS":"1"}}\n' > "$REPO/.claude/settings.json"

  run --separate-stderr "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [ -z "$output" ]
}

@test "check-consumer.sh reports a missing .codex/config.toml" {
  write_onboarded_agents_md
  rm "$REPO/.codex/config.toml"

  run --separate-stderr "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [ "$output" = ".codex/config.toml: not found; copy templates/codex-config.toml from the toolkit" ]
}

@test "check-consumer.sh reports each template line the Codex config lacks" {
  write_onboarded_agents_md
  printf '[marketplaces.waste-manage-account-ai-toolkit]\nsource_type = "git"\n' > "$REPO/.codex/config.toml"

  run --separate-stderr "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [ "${lines[0]}" = ".codex/config.toml: lacks the line 'source = \"https://github.com/DEFRA/waste-manage-account-ai-toolkit.git\"'" ]
  [ "${lines[1]}" = ".codex/config.toml: lacks the line '[plugins.\"wma-ai-toolkit@waste-manage-account-ai-toolkit\"]'" ]
  [ "${lines[2]}" = ".codex/config.toml: lacks the line 'enabled = true'" ]
  [ "${#lines[@]}" -eq 3 ]
}

@test "check-consumer.sh accepts a Codex config with the repo's own settings and CRLF" {
  write_onboarded_agents_md
  { printf 'model = "repo-model"\n\n'; cat "$BATS_TEST_DIRNAME/../templates/codex-config.toml"; printf '\n[features]\nweb_search = true\n'; } \
    | sed 's/$/\r/' > "$REPO/.codex/config.toml"

  run --separate-stderr "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [ -z "$output" ]
}

@test "check-consumer.sh says it cannot read the settings or the Codex config" {
  [ "$(id -u)" -ne 0 ] || skip "root can read a file with no permissions"
  write_onboarded_agents_md
  chmod 000 "$REPO/.claude/settings.json" "$REPO/.codex/config.toml"

  run --separate-stderr "$CHECK" "$REPO"
  chmod 644 "$REPO/.claude/settings.json" "$REPO/.codex/config.toml"

  [ "$status" -eq 0 ]
  [ "$stderr" = "check-consumer.sh: cannot read .claude/settings.json
check-consumer.sh: cannot read .codex/config.toml" ]
  [ -z "$output" ]
}

@test "check-consumer.sh checks neither update file in a folder that is not onboarded" {
  rm "$REPO/.claude/settings.json" "$REPO/.codex/config.toml"
  printf '# Repo\n' > "$REPO/AGENTS.md"

  run --separate-stderr "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [ -z "$output" ]
}

@test "check-consumer.sh prints nothing for a copy of this repo" {
  COPY="$BATS_TEST_TMPDIR/toolkit"
  mkdir -p "$COPY"
  cp -R "$BATS_TEST_DIRNAME/../." "$COPY"

  run --separate-stderr "$CHECK" "$COPY"

  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [ -z "$output" ]
}
