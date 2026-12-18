#!/usr/bin/env bash
set -euo pipefail

MARKETPLACE="waste-manage-account-ai-toolkit"
PLUGIN_ID="wma-ai-toolkit@$MARKETPLACE"
GIT_SOURCE="DEFRA/waste-manage-account-ai-toolkit"
OLD_CLONE_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/waste-manage-account-ai-toolkit"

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

# The old install linked skills into the clone, or into a checkout with --dir; the
# ~/.wma-ai-toolkit link names that checkout.
is_old_skill_link() {
  local target old_checkout=""
  target="$(readlink "$1")"
  if [[ -L "$HOME/.wma-ai-toolkit" ]]; then
    old_checkout="$(readlink "$HOME/.wma-ai-toolkit")"
  fi
  [[ "$target" == "$OLD_CLONE_DIR/"* ]] \
    || [[ -n "$old_checkout" && "$target" == "$old_checkout/skills/"* ]]
}

remove_old_skill_links() {
  local skill_link
  shopt -s nullglob
  for skill_link in "$HOME"/.agents/skills/*; do
    if [[ -L "$skill_link" ]] && is_old_skill_link "$skill_link"; then
      rm "$skill_link"
    fi
  done
  shopt -u nullglob
}

remove_toolkit_link() {
  local toolkit_link="$HOME/.wma-ai-toolkit"
  if [[ -L "$toolkit_link" ]]; then
    rm "$toolkit_link"
  elif [[ -e "$toolkit_link" ]]; then
    # shellcheck disable=SC2088 # the message names the path as the developer knows it
    fail "~/.wma-ai-toolkit is not a symlink; remove it by hand"
  fi
}

if [[ "$use_local_dir" == true ]]; then
  # The marketplace may not be added yet, so a failed remove is expected.
  codex plugin marketplace remove "$MARKETPLACE" >/dev/null 2>&1 || true
fi

add_marketplace
codex plugin add "$PLUGIN_ID"

remove_old_skill_links
remove_toolkit_link
if [[ -d "$OLD_CLONE_DIR" ]]; then
  echo "install.sh: the old install at $OLD_CLONE_DIR is no longer used; you can delete it"
fi

echo "Installed wma-ai-toolkit as a Codex plugin; start a new Codex session to use it"
