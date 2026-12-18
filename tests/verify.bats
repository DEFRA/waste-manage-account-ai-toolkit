#!/usr/bin/env bats

setup() {
  COPY="$BATS_TEST_TMPDIR/toolkit"
  mkdir -p "$COPY"
  cp -R "$BATS_TEST_DIRNAME/../." "$COPY"
  cd "$COPY" || return 1
}

@test "verify.sh prints PASS on an unchanged copy" {
  run ./verify.sh

  [ "$status" -eq 0 ]
  [ "$output" = "PASS" ]
}

@test "verify.sh fails when a skill contains a repo-specific token" {
  echo "Run the Api.Tests project." >> skills/commit/SKILL.md

  run ./verify.sh

  [ "$status" -eq 1 ]
  [[ $output == *"FAIL: skills/ contains the repo-specific token 'Api.Tests'"* ]]
}

@test "verify.sh fails when a skill contains the token 'PayCal'" {
  echo "Read the PayCal liabilities first." >> skills/commit/SKILL.md

  run ./verify.sh

  [ "$status" -eq 1 ]
  [[ $output == *"FAIL: skills/ contains the repo-specific token 'PayCal'"* ]]
}

@test "verify.sh fails when a skill contains the token 'eaflood'" {
  echo "Open the eaflood dashboard." >> skills/commit/SKILL.md

  run ./verify.sh

  [ "$status" -eq 1 ]
  [[ $output == *"FAIL: skills/ contains the repo-specific token 'eaflood'"* ]]
}

@test "verify.sh fails when a skill contains the token 'ECV-'" {
  echo "Link the story ECV-12." >> skills/commit/SKILL.md

  run ./verify.sh

  [ "$status" -eq 1 ]
  [[ $output == *"FAIL: skills/ contains the repo-specific token 'ECV-'"* ]]
}

@test "verify.sh fails when a script in scripts/ contains a repo-specific token" {
  echo "# Run the Api.Tests project." >> scripts/check-consumer.sh

  run ./verify.sh

  [ "$status" -eq 1 ]
  [[ $output == *"FAIL: scripts/ contains the repo-specific token 'Api.Tests'"* ]]
}

@test "verify.sh fails when a script in scripts/ has a shellcheck problem" {
  mkdir -p scripts
  printf '#!/usr/bin/env bash\necho $1\n' > scripts/bad.sh

  run ./verify.sh

  [ "$status" -eq 1 ]
  [[ $output == *"FAIL: shellcheck reported problems in scripts/bad.sh"* ]]
}

@test "verify.sh fails when plugin.json is not valid JSON" {
  echo '{ "name": ' > .claude-plugin/plugin.json

  run ./verify.sh

  [ "$status" -eq 1 ]
  [[ $output == *"FAIL: .claude-plugin/plugin.json is not valid JSON with a name"* ]]
}

@test "verify.sh fails when a SKILL.md name differs from its folder" {
  sed -i.bak 's/^name: commit$/name: committer/' skills/commit/SKILL.md
  rm skills/commit/SKILL.md.bak

  run ./verify.sh

  [ "$status" -eq 1 ]
  [[ $output == *"FAIL: skills/commit/SKILL.md has name 'committer', expected 'commit'"* ]]
}

@test "verify.sh fails when a shared rule holds a stack token inside a longer word" {
  echo "Set NuGetAuditSuppress in the project file." > rules/shared/x.md

  run ./verify.sh

  [ "$status" -eq 1 ]
  [[ $output == *"FAIL: rules/shared/ contains the stack token 'NuGet'"* ]]
}

remove_text() {
  local file=$1 text=$2 content
  content=$(<"$file")
  printf '%s\n' "${content//"$text"/}" > "$file"
}

@test "verify.sh fails naming each slicing label missing from spec-clarify SKILL.md" {
  local skill=skills/spec-clarify/SKILL.md label
  cp "$skill" "$BATS_TEST_TMPDIR/SKILL.md"
  for label in '**Seams first.**' '**A slice owns behaviours, not files.**' \
    '**A refactor is its own slice.**' '**Size is a check, not a target.**' \
    '**One test level per rule.**' '**Final check.**'; do
    remove_text "$skill" "$label"

    run ./verify.sh

    [ "$status" -eq 1 ]
    [[ $output == *"FAIL: $skill lacks '$label'"* ]] || false
    cp "$BATS_TEST_TMPDIR/SKILL.md" "$skill"
  done
}

@test "verify.sh fails when spec-clarify SKILL.md holds 'Do not over-slice'" {
  echo "Do not over-slice." >> skills/spec-clarify/SKILL.md

  run ./verify.sh

  [ "$status" -eq 1 ]
  [[ $output == *"FAIL: skills/spec-clarify/SKILL.md holds the replaced text 'Do not over-slice'"* ]]
}

@test "verify.sh fails when spec-clarify SKILL.md holds 'prefer fewer'" {
  echo "When unsure, prefer fewer slices." >> skills/spec-clarify/SKILL.md

  run ./verify.sh

  [ "$status" -eq 1 ]
  [[ $output == *"FAIL: skills/spec-clarify/SKILL.md holds the replaced text 'prefer fewer'"* ]]
}

@test "verify.sh fails when spec-clarify SKILL.md lacks the five-column header row" {
  remove_text skills/spec-clarify/SKILL.md '| Slice | Work | Criteria | Size | Verified by |'

  run ./verify.sh

  [ "$status" -eq 1 ]
  [[ $output == *"FAIL: skills/spec-clarify/SKILL.md lacks '| Slice | Work | Criteria | Size | Verified by |'"* ]]
}

@test "verify.sh fails when a slicing label is only in spec-clarify README.md" {
  remove_text skills/spec-clarify/SKILL.md '**Seams first.**'
  echo '- **Seams first.** Look for a seam.' >> skills/spec-clarify/README.md

  run ./verify.sh

  [ "$status" -eq 1 ]
  [[ $output == *"FAIL: skills/spec-clarify/SKILL.md lacks '**Seams first.**'"* ]]
}

@test "verify.sh fails naming each file missing the marker 'over the guide:'" {
  local file
  for file in skills/spec-clarify/SKILL.md skills/slice-deliver/SKILL.md \
    skills/pr-preflight/SKILL.md skills/pr-review/SKILL.md \
    skills/slice-deliver/scripts/slice.sh rules/shared/git-workflow.md; do
    cp "$file" "$BATS_TEST_TMPDIR/saved"
    remove_text "$file" 'over the guide:'

    run ./verify.sh

    [ "$status" -eq 1 ]
    [[ $output == *"FAIL: $file lacks 'over the guide:'"* ]] || false
    cp "$BATS_TEST_TMPDIR/saved" "$file"
  done
}

@test "verify.sh fails naming each file that does not call the drift check" {
  local file
  for file in hooks/session-start.sh skills/pr-preflight/SKILL.md; do
    cp "$file" "$BATS_TEST_TMPDIR/saved"
    remove_text "$file" 'scripts/check-consumer.sh'

    run ./verify.sh

    [ "$status" -eq 1 ]
    [[ $output == *"FAIL: $file lacks 'scripts/check-consumer.sh'"* ]] || false
    cp "$BATS_TEST_TMPDIR/saved" "$file"
  done
}

@test "verify.sh fails when the hook does not run the drift check" {
  sed -i.bak 's|^DRIFT_CHECK=.*|DRIFT_CHECK="$TOOLKIT_ROOT/scripts/other.sh"|' hooks/session-start.sh

  run ./verify.sh

  [ "$status" -eq 1 ]
  [[ $output == *"FAIL: hooks/session-start.sh does not set DRIFT_CHECK to scripts/check-consumer.sh"* ]]
}

@test "verify.sh fails when quality-assurance.md lacks the one level per rule bullet" {
  remove_text rules/shared/quality-assurance.md '**One level per rule.**'

  run ./verify.sh

  [ "$status" -eq 1 ]
  [[ $output == *"FAIL: rules/shared/quality-assurance.md lacks '**One level per rule.**'"* ]]
}

@test "verify.sh fails when spec-clarify README.md holds the token 'PayCal'" {
  echo "| 5 | Reserve a PayCal book |" >> skills/spec-clarify/README.md

  run ./verify.sh

  [ "$status" -eq 1 ]
  [[ $output == *"FAIL: skills/ contains the repo-specific token 'PayCal'"* ]]
}

@test "verify.sh fails when the settings template does not force plugin auto-update" {
  jq 'del(.env)' templates/settings.json > settings.tmp
  mv settings.tmp templates/settings.json
  cp templates/settings.json .claude/settings.json

  run ./verify.sh

  [ "$status" -eq 1 ]
  [[ $output == *'FAIL: templates/settings.json does not set env.FORCE_AUTOUPDATE_PLUGINS to "1"'* ]]
}

@test "verify.sh fails when .claude/settings.json differs from the template" {
  jq '.env.FORCE_AUTOUPDATE_PLUGINS = "0"' .claude/settings.json > settings.tmp
  mv settings.tmp .claude/settings.json

  run ./verify.sh

  [ "$status" -eq 1 ]
  [[ $output == *"FAIL: .claude/settings.json differs from templates/settings.json"* ]]
}

@test "verify.sh fails when plugin.json sets a version" {
  jq '.version = "1.0.0"' .claude-plugin/plugin.json > plugin.tmp
  mv plugin.tmp .claude-plugin/plugin.json

  run ./verify.sh

  [ "$status" -eq 1 ]
  [[ $output == *"FAIL: .claude-plugin/plugin.json has a version key"* ]]
}

@test "verify.sh fails when the Codex config names another marketplace" {
  jq '.name = "other-marketplace"' .claude-plugin/marketplace.json > marketplace.tmp
  mv marketplace.tmp .claude-plugin/marketplace.json

  run ./verify.sh

  [ "$status" -eq 1 ]
  [[ $output == *"FAIL: templates/codex-config.toml lacks the line '[marketplaces.other-marketplace]'"* ]]
}

@test "verify.sh fails when the Codex config names another plugin" {
  jq '.name = "other-plugin"' .claude-plugin/plugin.json > plugin.tmp
  mv plugin.tmp .claude-plugin/plugin.json

  run ./verify.sh

  [ "$status" -eq 1 ]
  [[ $output == *"FAIL: templates/codex-config.toml lacks the line '[plugins.\"other-plugin@waste-manage-account-ai-toolkit\"]'"* ]]
}

@test "verify.sh fails when .codex/config.toml differs from the template" {
  echo "enabled = false" >> .codex/config.toml

  run ./verify.sh

  [ "$status" -eq 1 ]
  [[ $output == *"FAIL: .codex/config.toml differs from templates/codex-config.toml"* ]]
}
