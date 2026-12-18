#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"
shopt -s nullglob

FORBIDDEN_TOKENS=(
  'Api.Tests'
  'Api.IntegrationTests'
  'Api.V1.Tests'
  'csharpier'
  'CSharpier'
  'doc/rules/'
  '.agents/skills/'
  'npm run'
  '5432'
  '8080'
  'Liquibase'
  'waste-organisations'
  'docker compose'
  'Postgres And Liquibase'
  'Local Build And Test Checks'
  'V1 API Tests'
  'PayCal'
  'eaflood'
  'ECV-'
)

STACK_TOKENS=(
  'dotnet'
  'NuGet'
  'npm'
  'Serilog'
  'Mocha'
  'Vitest'
  'Hapi'
)

SLICING_LABELS=(
  '**Seams first.**'
  '**A slice owns behaviours, not files.**'
  '**A refactor is its own slice.**'
  '**Size is a check, not a target.**'
  '**One test level per rule.**'
  '**Final check.**'
)

SIZE_MARKER_FILES=(
  'skills/spec-clarify/SKILL.md'
  'skills/slice-deliver/SKILL.md'
  'skills/pr-preflight/SKILL.md'
  'skills/pr-review/SKILL.md'
  'skills/slice-deliver/scripts/slice.sh'
  'rules/shared/git-workflow.md'
)

DRIFT_CHECK_CALLERS=(
  'hooks/session-start.sh'
  'skills/pr-preflight/SKILL.md'
)

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

require_tool() {
  command -v "$1" >/dev/null 2>&1 || fail "$1 is required but not installed"
}

check_shell_scripts() {
  local script
  for script in install.sh verify.sh hooks/*.sh scripts/*.sh skills/*/scripts/*.sh; do
    [[ -f "$script" ]] || continue
    shellcheck "$script" || fail "shellcheck reported problems in $script"
  done
}

check_manifests() {
  local manifest
  for manifest in .claude-plugin/*; do
    [[ -f "$manifest" ]] || continue
    jq -e .name "$manifest" >/dev/null || fail "$manifest is not valid JSON with a name"
  done
}

check_claude_settings() {
  local template='templates/settings.json'
  jq -e '.env.FORCE_AUTOUPDATE_PLUGINS == "1"' "$template" >/dev/null \
    || fail "$template does not set env.FORCE_AUTOUPDATE_PLUGINS to \"1\""
  cmp -s "$template" .claude/settings.json \
    || fail ".claude/settings.json differs from $template"
}

check_plugin_has_no_version() {
  local plugin='.claude-plugin/plugin.json'
  if jq -e 'has("version")' "$plugin" >/dev/null; then
    fail "$plugin has a version key"
  fi
}

check_codex_config() {
  local template='templates/codex-config.toml'
  local marketplace plugin
  marketplace="$(jq -r .name .claude-plugin/marketplace.json)"
  plugin="$(jq -r .name .claude-plugin/plugin.json)"
  grep -qxF -- "[marketplaces.$marketplace]" "$template" \
    || fail "$template lacks the line '[marketplaces.$marketplace]'"
  grep -qxF -- "[plugins.\"$plugin@$marketplace\"]" "$template" \
    || fail "$template lacks the line '[plugins.\"$plugin@$marketplace\"]'"
  cmp -s "$template" .codex/config.toml \
    || fail ".codex/config.toml differs from $template"
}

front_matter_value() {
  local key="$1" file="$2"
  awk -v key="$key" '
    NR == 1 && $0 != "---" { exit }
    NR > 1 && $0 == "---" { exit }
    NR > 1 && index($0, key ":") == 1 {
      value = substr($0, length(key) + 2)
      sub(/^[ \t]+/, "", value)
      sub(/[ \t]+$/, "", value)
      print value
      exit
    }
  ' "$file"
}

check_skill_front_matter() {
  local skill_file folder name description
  for skill_file in skills/*/SKILL.md; do
    folder="$(basename "$(dirname "$skill_file")")"
    name="$(front_matter_value name "$skill_file")"
    description="$(front_matter_value description "$skill_file")"
    [[ "$name" == "$folder" ]] || fail "$skill_file has name '$name', expected '$folder'"
    [[ -n "$description" ]] || fail "$skill_file has no description"
  done
}

check_skills_and_scripts_are_generic() {
  local folder token
  for folder in skills scripts; do
    [[ -d $folder ]] || continue
    for token in "${FORBIDDEN_TOKENS[@]}"; do
      if grep -rnF -- "$token" "$folder/"; then
        fail "$folder/ contains the repo-specific token '$token'"
      fi
    done
  done
}

check_shared_rules_are_stack_free() {
  [[ -d rules/shared ]] || return 0
  local token
  for token in "${STACK_TOKENS[@]}"; do
    if grep -rnF -- "$token" rules/shared/; then
      fail "rules/shared/ contains the stack token '$token'"
    fi
  done
}

check_slicing_rules() {
  local spec_skill='skills/spec-clarify/SKILL.md'
  local label replaced file
  for label in "${SLICING_LABELS[@]}" '| Slice | Work | Criteria | Size | Verified by |'; do
    grep -qF -- "$label" "$spec_skill" || fail "$spec_skill lacks '$label'"
  done
  for replaced in 'Do not over-slice' 'prefer fewer'; do
    if grep -qF -- "$replaced" "$spec_skill"; then
      fail "$spec_skill holds the replaced text '$replaced'"
    fi
  done
  for file in "${SIZE_MARKER_FILES[@]}"; do
    grep -qF -- 'over the guide:' "$file" || fail "$file lacks 'over the guide:'"
  done
  grep -qF -- '**One level per rule.**' rules/shared/quality-assurance.md \
    || fail "rules/shared/quality-assurance.md lacks '**One level per rule.**'"
}

check_drift_check_is_called() {
  local file
  for file in "${DRIFT_CHECK_CALLERS[@]}"; do
    grep -qF -- 'scripts/check-consumer.sh' "$file" || fail "$file lacks 'scripts/check-consumer.sh'"
  done
  # The path also appears in the hook's "and <n> more" line, so the hook is
  # checked for the assignment that it runs.
  grep -qE -- '^DRIFT_CHECK=.*/scripts/check-consumer\.sh"?$' hooks/session-start.sh \
    || fail "hooks/session-start.sh does not set DRIFT_CHECK to scripts/check-consumer.sh"
}

require_tool shellcheck
require_tool jq

check_shell_scripts
check_manifests
check_claude_settings
check_plugin_has_no_version
check_codex_config
check_skill_front_matter
check_skills_and_scripts_are_generic
check_shared_rules_are_stack_free
check_slicing_rules
check_drift_check_is_called

echo PASS
