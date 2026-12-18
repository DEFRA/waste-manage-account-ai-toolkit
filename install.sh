#!/usr/bin/env bash
set -euo pipefail

MARKETPLACE="waste-manage-account-ai-toolkit"
PLUGIN_ID="wma-ai-toolkit@$MARKETPLACE"
GIT_SOURCE="DEFRA/waste-manage-account-ai-toolkit"

usage() {
  echo "Usage: install.sh [--dir <path>]" >&2
  exit 2
}

fail() {
  echo "install.sh: $*" >&2
  exit 1
}

source="$GIT_SOURCE"
use_local_dir=false
while [[ $# -gt 0 ]]; do
  case "$1" in
    --dir)
      [[ $# -ge 2 ]] || usage
      [[ -d "$2" ]] || fail "$2 is not a folder"
      source="$(cd "$2" && pwd)"
      use_local_dir=true
      shift 2
      ;;
    *)
      usage
      ;;
  esac
done

command -v codex >/dev/null || fail "codex not found on the PATH"

add_marketplace() {
  local output status=0
  output="$(codex plugin marketplace add "$source" 2>&1)" || status=$?
  if [[ "$status" -eq 0 ]]; then
    [[ -z "$output" ]] || echo "$output"
    return
  fi
  if [[ "$output" == *"already added from a different source"* ]]; then
    codex plugin marketplace remove "$MARKETPLACE"
    codex plugin marketplace add "$source"
    return
  fi
  echo "$output" >&2
  exit "$status"
}

if [[ "$use_local_dir" == true ]]; then
  # The marketplace may not be added yet, so a failed remove is expected.
  codex plugin marketplace remove "$MARKETPLACE" >/dev/null 2>&1 || true
fi

add_marketplace
codex plugin add "$PLUGIN_ID"

echo "Installed wma-ai-toolkit as a Codex plugin; start a new Codex session to use it"
