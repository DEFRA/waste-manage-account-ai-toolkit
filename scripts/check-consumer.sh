#!/usr/bin/env bash
# Reports where an onboarded consuming repo has drifted from the toolkit. It
# only reads, and exits 0 with or without findings: the check warns, it never
# blocks.
set -euo pipefail

USAGE="Usage: check-consumer.sh [<repo folder>]"

usage_error() {
  echo "$USAGE" >&2
  exit 2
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
