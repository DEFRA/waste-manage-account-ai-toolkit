#!/usr/bin/env bats

TOOLKIT="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
HOOK="$TOOLKIT/hooks/session-start.sh"

setup() {
  PROJECT="$BATS_TEST_TMPDIR/project"
  mkdir -p "$PROJECT"
  export CLAUDE_PROJECT_DIR="$PROJECT"
  export CLAUDE_PLUGIN_ROOT="$TOOLKIT"
}

@test "session-start.sh loads the shared instructions in a repo with a Repo profile" {
  printf '# Repo\n\n## Repo profile\n\n| Entry | Value |\n' > "$PROJECT/AGENTS.md"

  run "$HOOK"

  [ "$status" -eq 0 ]
  context="$(jq -r '.hookSpecificOutput.additionalContext' <<< "$output")"
  [ "$(jq -r '.hookSpecificOutput.hookEventName' <<< "$output")" = "SessionStart" ]
  [[ $context == *"toolkit folder is $TOOLKIT."* ]]
  [[ $context == *"# Manage Account AI toolkit: shared instructions"* ]]
  [[ $context == *"rules/shared/git-workflow.md"* ]]
}

@test "session-start.sh prints nothing in a repo with no AGENTS.md" {
  run "$HOOK"

  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "session-start.sh prints nothing when AGENTS.md has no Repo profile" {
  printf '# Repo\n\nThe Repo profile is described elsewhere.\n' > "$PROJECT/AGENTS.md"

  run "$HOOK"

  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "session-start.sh appends the drift check findings after the shared instructions" {
  printf '# Repo\n\n## Repo profile\n\n| Entry | Value |\n|---|---|\n| Pull request template | `.github/PULL_REQUEST_TEMPLATE.md` |\n\nFollow the size guide.\n' > "$PROJECT/AGENTS.md"
  mkdir -p "$PROJECT/.github"
  cp "$TOOLKIT/templates/PULL_REQUEST_TEMPLATE.md" "$PROJECT/.github/PULL_REQUEST_TEMPLATE.md"

  run "$HOOK"

  [ "$status" -eq 0 ]
  jq -e . <<< "$output" > /dev/null
  context="$(jq -r '.hookSpecificOutput.additionalContext' <<< "$output")"
  [[ $context == *"# Manage Account AI toolkit: shared instructions"*"Toolkit drift check: "*"AGENTS.md:9: restates a toolkit rule (matches 'size guide')" ]]
}

@test "session-start.sh adds no Toolkit drift check paragraph when the check finds nothing" {
  printf '# Repo\n\n## Repo profile\n\n| Entry | Value |\n|---|---|\n| Pull request template | `.github/PULL_REQUEST_TEMPLATE.md` |\n' > "$PROJECT/AGENTS.md"
  mkdir -p "$PROJECT/.github"
  cp "$TOOLKIT/templates/PULL_REQUEST_TEMPLATE.md" "$PROJECT/.github/PULL_REQUEST_TEMPLATE.md"

  run "$HOOK"

  [ "$status" -eq 0 ]
  context="$(jq -r '.hookSpecificOutput.additionalContext' <<< "$output")"
  [[ $context == *"# Manage Account AI toolkit: shared instructions"* ]]
  [[ $context != *"Toolkit drift check"* ]]
}

@test "session-start.sh passes a was-not-checked line on under the Toolkit drift check paragraph" {
  printf '# Repo\n\n## Repo profile\n\n| Entry | Value |\n' > "$PROJECT/AGENTS.md"

  run "$HOOK"

  [ "$status" -eq 0 ]
  context="$(jq -r '.hookSpecificOutput.additionalContext' <<< "$output")"
  [[ $context == *"Toolkit drift check: "*"AGENTS.md: Repo profile has no 'Pull request template' entry; the template was not checked" ]]
  [[ $context != *"restates a toolkit rule"* ]]
  [[ $context != *": lacks "* ]]
}

@test "session-start.sh omits the Toolkit drift check paragraph when the drift script is missing" {
  STUB_TOOLKIT="$BATS_TEST_TMPDIR/toolkit"
  mkdir -p "$STUB_TOOLKIT"
  cp "$TOOLKIT/shared-instructions.md" "$STUB_TOOLKIT/shared-instructions.md"
  export CLAUDE_PLUGIN_ROOT="$STUB_TOOLKIT"
  printf '# Repo\n\n## Repo profile\n\n| Entry | Value |\n\nFollow the size guide.\n' > "$PROJECT/AGENTS.md"

  run "$HOOK"

  [ "$status" -eq 0 ]
  jq -e . <<< "$output" > /dev/null
  context="$(jq -r '.hookSpecificOutput.additionalContext' <<< "$output")"
  [[ $context == *"# Manage Account AI toolkit: shared instructions"* ]]
  [[ $context != *"Toolkit drift check"* ]]
}

@test "session-start.sh omits the Toolkit drift check paragraph when the drift script exits non-zero" {
  STUB_TOOLKIT="$BATS_TEST_TMPDIR/toolkit"
  mkdir -p "$STUB_TOOLKIT/scripts"
  cp "$TOOLKIT/shared-instructions.md" "$STUB_TOOLKIT/shared-instructions.md"
  printf '#!/usr/bin/env bash\necho "AGENTS.md:7: restates a toolkit rule (matches '"'"'size guide'"'"')"\nexit 1\n' > "$STUB_TOOLKIT/scripts/check-consumer.sh"
  chmod +x "$STUB_TOOLKIT/scripts/check-consumer.sh"
  export CLAUDE_PLUGIN_ROOT="$STUB_TOOLKIT"
  printf '# Repo\n\n## Repo profile\n\n| Entry | Value |\n' > "$PROJECT/AGENTS.md"

  run "$HOOK"

  [ "$status" -eq 0 ]
  jq -e . <<< "$output" > /dev/null
  context="$(jq -r '.hookSpecificOutput.additionalContext' <<< "$output")"
  [[ $context == *"# Manage Account AI toolkit: shared instructions"* ]]
  [[ $context != *"Toolkit drift check"* ]]
  [[ $context != *"restates a toolkit rule"* ]]
}

@test "session-start.sh keeps the first 20 drift check findings and counts the rest" {
  {
    printf '# Repo\n\n## Repo profile\n\n| Entry | Value |\n|---|---|\n| Pull request template | `.github/PULL_REQUEST_TEMPLATE.md` |\n\n'
    for i in $(seq 1 25); do printf 'Size guide line %s.\n' "$i"; done
  } > "$PROJECT/AGENTS.md"
  mkdir -p "$PROJECT/.github"
  cp "$TOOLKIT/templates/PULL_REQUEST_TEMPLATE.md" "$PROJECT/.github/PULL_REQUEST_TEMPLATE.md"

  run "$HOOK"

  [ "$status" -eq 0 ]
  jq -e . <<< "$output" > /dev/null
  context="$(jq -r '.hookSpecificOutput.additionalContext' <<< "$output")"
  [[ $context == *"Toolkit drift check: "*"AGENTS.md:9: restates a toolkit rule (matches 'size guide')"* ]]
  [[ $context == *"AGENTS.md:28: restates a toolkit rule (matches 'size guide')"* ]]
  [[ $context != *"AGENTS.md:29: "* ]]
  [[ $context == *"AGENTS.md:28: restates a toolkit rule (matches 'size guide')
and 5 more: run scripts/check-consumer.sh in the toolkit folder to see them all" ]]
}

@test "session-start.sh adds no more line with exactly 20 drift check findings" {
  {
    printf '# Repo\n\n## Repo profile\n\n| Entry | Value |\n|---|---|\n| Pull request template | `.github/PULL_REQUEST_TEMPLATE.md` |\n\n'
    for i in $(seq 1 20); do printf 'Size guide line %s.\n' "$i"; done
  } > "$PROJECT/AGENTS.md"
  mkdir -p "$PROJECT/.github"
  cp "$TOOLKIT/templates/PULL_REQUEST_TEMPLATE.md" "$PROJECT/.github/PULL_REQUEST_TEMPLATE.md"

  run "$HOOK"

  [ "$status" -eq 0 ]
  jq -e . <<< "$output" > /dev/null
  context="$(jq -r '.hookSpecificOutput.additionalContext' <<< "$output")"
  [[ $context == *"AGENTS.md:28: restates a toolkit rule (matches 'size guide')" ]]
  [[ $context != *"more: run scripts/check-consumer.sh"* ]]
}
