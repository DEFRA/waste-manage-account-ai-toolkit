#!/usr/bin/env bash
# Reports where an onboarded consuming repo has drifted from the toolkit. It
# only reads, and exits 0 with or without findings: the check warns, it never
# blocks.
set -euo pipefail

USAGE="Usage: check-consumer.sh [<repo folder>]"

RESTATED_RULE_PATTERNS=(
  '800'
  'size guide'
  'work breakdown'
  'split by'
  'stays one spec'
)

usage_error() {
  echo "$USAGE" >&2
  exit 2
}

report_restated_rules() {
  local repo=$1 path=$2 pattern hits line_number
  for pattern in "${RESTATED_RULE_PATTERNS[@]}"; do
    if [[ $pattern =~ ^[0-9]+$ ]]; then
      hits=$(grep -inE "(^|[^0-9])${pattern}([^0-9]|\$)" "$repo/$path" || true)
    else
      hits=$(grep -inF "$pattern" "$repo/$path" || true)
    fi
    while IFS= read -r line_number; do
      [[ -n $line_number ]] || continue
      echo "$path:$line_number: restates a toolkit rule (matches '$pattern')"
    done <<< "$(cut -d: -f1 <<< "$hits")"
  done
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
