#!/usr/bin/env bash
# Reports where an onboarded consuming repo has drifted from the toolkit,
# including the settings that keep the toolkit up to date. It only reads, and
# exits 0 with or without findings: the check warns, it never blocks.
set -euo pipefail

USAGE="Usage: check-consumer.sh [<repo folder>]"
TOOLKIT_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)

RESTATED_RULE_PATTERNS=(
  '800'
  'size guide'
  'work breakdown'
  'split by'
  'stays one spec'
)

OWNED_FIELDS=(
  'Jira:'
  'Spec:'
  'Size:'
  '**Environment:**'
  '**Preconditions:**'
)

# shellcheck disable=SC2016 # the backticks are Markdown, not a command substitution
OWNED_CHECKLIST_ITEMS=(
  '- [ ] Size counted and given on the `Size:` line above'
  '- [ ] Full gate run locally:'
)

OWNED_PHRASES=(
  'over the guide, accepted in the spec'
)

usage_error() {
  echo "$USAGE" >&2
  exit 2
}

# grep exits 1 when nothing matches, which is a normal answer here; any
# other failure stops the script.
grep_lines() {
  local status=0
  grep "$@" || status=$?
  (( status <= 1 )) || return "$status"
}

restated_rule_findings() {
  local file=$1 path=$2 pattern hits line_number
  for pattern in "${RESTATED_RULE_PATTERNS[@]}"; do
    if [[ $pattern =~ ^[0-9]+$ ]]; then
      hits=$(grep_lines -inE "(^|[^0-9])${pattern}([^0-9]|\$)" "$file") || return
    else
      hits=$(grep_lines -inF "$pattern" "$file") || return
    fi
    while IFS=: read -r line_number _; do
      [[ -n $line_number ]] || continue
      echo "$path:$line_number: restates a toolkit rule (matches '$pattern')"
    done <<< "$hits"
  done
}

report_restated_rules() {
  local repo=$1 path=$2 findings
  if [[ ! -r "$repo/$path" ]]; then
    echo "check-consumer.sh: cannot read $path" >&2
    return
  fi
  findings=$(restated_rule_findings "$repo/$path" "$path")
  [[ -z $findings ]] || sort -s -t: -k2,2n <<< "$findings"
}

constraints_path() {
  local repo=$1 target
  target=$(awk '
    /^## / { in_constraints = ($0 ~ /^## Constraints[ \t\r]*$/); next }
    in_constraints && match($0, /\]\([^)]+\)/) { print substr($0, RSTART + 2, RLENGTH - 3); exit }
  ' "$repo/AGENTS.md")
  if [[ $target == '<'* ]]; then
    target=${target#<}
    target=${target%%>*}
  else
    target=${target%%[[:space:]]*}
  fi
  target=${target#./}
  echo "${target%%#*}"
}

template_path() {
  local repo=$1 value
  value=$(awk '
    /^## / { in_profile = ($0 ~ /^## Repo profile[ \t\r]*$/); next }
    in_profile && /^\|[ \t]*Pull request template[ \t]*\|/ { split($0, cells, "|"); print cells[3]; exit }
  ' "$repo/AGENTS.md")
  value=${value//$'\r'/}
  value=${value//\`/}
  value=${value#"${value%%[![:space:]]*}"}
  echo "${value%"${value##*[![:space:]]}"}"
}

strip_html_comments() {
  awk '
    {
      sub(/\r$/, "")
      kept = ""
      rest = $0
      while (rest != "") {
        if (in_comment) {
          end = index(rest, "-->")
          if (end == 0) break
          rest = substr(rest, end + 3)
          in_comment = 0
        } else {
          start = index(rest, "<!--")
          if (start == 0) { kept = kept rest; break }
          kept = kept substr(rest, 1, start - 1)
          rest = substr(rest, start + 4)
          in_comment = 1
        }
      }
      sub(/[ \t]+$/, "", kept)
      print kept
    }
  ' "$1"
}

report_missing_headings() {
  local stripped=$1 path=$2 headings heading
  headings=$(strip_html_comments "$TOOLKIT_ROOT/templates/PULL_REQUEST_TEMPLATE.md" | grep_lines -E '^#+ ')
  while IFS= read -r heading; do
    [[ -n $heading ]] || continue
    grep -Fxq -- "$heading" <<< "$stripped" || echo "$path: lacks the heading '$heading'"
  done <<< "$headings"
}

has_line_starting_with() {
  local prefix=$1 text=$2 line
  while IFS= read -r line; do
    [[ $line == "$prefix"* ]] && return 0
  done <<< "$text"
  return 1
}

report_missing_owned_parts() {
  local file=$1 stripped=$2 path=$3 field item phrase
  for field in "${OWNED_FIELDS[@]}"; do
    has_line_starting_with "$field" "$stripped" || echo "$path: lacks the field '$field'"
  done
  for item in "${OWNED_CHECKLIST_ITEMS[@]}"; do
    has_line_starting_with "$item" "$stripped" || echo "$path: lacks the checklist item '$item'"
  done
  for phrase in "${OWNED_PHRASES[@]}"; do
    grep -Fq -- "$phrase" "$file" || echo "$path: lacks '$phrase'"
  done
}

report_template() {
  local repo=$1 template stripped
  template=$(template_path "$repo")
  if [[ -z $template ]]; then
    echo "AGENTS.md: Repo profile has no 'Pull request template' entry; the template was not checked"
  elif [[ ! -f "$repo/$template" ]]; then
    echo "$template: not found; the template was not checked"
  elif [[ ! -r "$repo/$template" ]]; then
    echo "check-consumer.sh: cannot read $template" >&2
  else
    stripped=$(strip_html_comments "$repo/$template")
    report_missing_headings "$stripped" "$template"
    report_missing_owned_parts "$repo/$template" "$stripped" "$template"
  fi
}

report_settings() {
  local repo=$1 path='.claude/settings.json'
  if [[ ! -f "$repo/$path" ]]; then
    echo "$path: not found; copy templates/settings.json from the toolkit"
  elif [[ ! -r "$repo/$path" ]]; then
    echo "check-consumer.sh: cannot read $path" >&2
  elif ! grep -Eq '"FORCE_AUTOUPDATE_PLUGINS"[[:space:]]*:[[:space:]]*"1"' "$repo/$path"; then
    echo "$path: does not set FORCE_AUTOUPDATE_PLUGINS to \"1\"; copy the env block of templates/settings.json"
  fi
}

report_codex_config() {
  local repo=$1 path='.codex/config.toml' line lines
  if [[ ! -f "$repo/$path" ]]; then
    echo "$path: not found; copy templates/codex-config.toml from the toolkit"
    return
  elif [[ ! -r "$repo/$path" ]]; then
    echo "check-consumer.sh: cannot read $path" >&2
    return
  fi
  lines=$(tr -d '\r' < "$repo/$path")
  while IFS= read -r line; do
    [[ -n $line && $line != '#'* ]] || continue
    grep -Fxq -- "$line" <<< "$lines" || echo "$path: lacks the line '$line'"
  done < "$TOOLKIT_ROOT/templates/codex-config.toml"
}

is_onboarded() {
  local repo=$1
  [[ -f "$repo/AGENTS.md" ]] && grep -q '^## Repo profile[[:space:]]*$' "$repo/AGENTS.md"
}

(( $# <= 1 )) || usage_error
[[ ${1:-} != -* ]] || usage_error

repo="${1:-.}"
if [[ ! -d "$repo" ]]; then
  echo "check-consumer.sh: $repo is not a folder" >&2
  exit 2
fi

is_onboarded "$repo" || exit 0

report_restated_rules "$repo" AGENTS.md

constraints=$(constraints_path "$repo")
if [[ -n $constraints && -f "$repo/$constraints" ]]; then
  report_restated_rules "$repo" "$constraints"
fi

report_template "$repo"
report_settings "$repo"
report_codex_config "$repo"
