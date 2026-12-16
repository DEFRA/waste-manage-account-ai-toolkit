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

LEAN_CHANGE_REQUIRED=(
  'rules/shared/quality-assurance.md|**Test a shared rule once.**'
  'rules/shared/quality-assurance.md|**One table, not many tests.**'
  'rules/shared/quality-assurance.md|**No redundant tests.**'
  'rules/shared/common-coding.md|**Rules apart from data access.**'
  'skills/pr-review/SKILL.md|redundant test'
  'skills/pr-preflight/SKILL.md|redundant test'
)

LEAN_CHANGE_REPLACED=(
  'rules/shared/quality-assurance.md|the level above holds one case'
  'skills/spec-clarify/SKILL.md|one case at the level above'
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

check_lean_change_rules() {
  local entry file text
  for entry in "${LEAN_CHANGE_REQUIRED[@]}"; do
    file="${entry%%|*}"
    text="${entry#*|}"
    grep -qF -- "$text" "$file" || fail "$file lacks '$text'"
  done
  for entry in "${LEAN_CHANGE_REPLACED[@]}"; do
    file="${entry%%|*}"
    text="${entry#*|}"
    if grep -qF -- "$text" "$file"; then
      fail "$file holds the replaced text '$text'"
    fi
  done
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
check_skill_front_matter
check_skills_and_scripts_are_generic
check_shared_rules_are_stack_free
check_slicing_rules
check_lean_change_rules
check_drift_check_is_called

echo PASS
