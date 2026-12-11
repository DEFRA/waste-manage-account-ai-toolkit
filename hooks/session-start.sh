#!/usr/bin/env bash
# Puts shared-instructions.md into the session's context, so the shared rules
# apply without the tool having to follow a pointer, and appends what the
# toolkit's drift check reports for the repo. Does nothing outside a repo that
# uses the toolkit: the plugin is installed for the user, so this runs in
# every project.
set -euo pipefail

TOOLKIT_ROOT="${CLAUDE_PLUGIN_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}"
PROJECT_DIR="${CLAUDE_PROJECT_DIR:-$PWD}"
INSTRUCTIONS="$TOOLKIT_ROOT/shared-instructions.md"

[[ -f "$PROJECT_DIR/AGENTS.md" ]] || exit 0
grep -q '^## Repo profile[[:space:]]*$' "$PROJECT_DIR/AGENTS.md" || exit 0
[[ -f "$INSTRUCTIONS" ]] || exit 0

DRIFT_CHECK="$TOOLKIT_ROOT/scripts/check-consumer.sh"
findings=""
if [[ -x "$DRIFT_CHECK" ]]; then
  findings=$("$DRIFT_CHECK" "$PROJECT_DIR" 2>/dev/null) || findings=""
fi

MAX_FINDINGS=20
if [[ -n $findings ]]; then
  finding_count=$(grep -c '' <<< "$findings")
  if (( finding_count > MAX_FINDINGS )); then
    findings="$(head -n "$MAX_FINDINGS" <<< "$findings")
and $((finding_count - MAX_FINDINGS)) more: run scripts/check-consumer.sh in the toolkit folder to see them all"
  fi
fi

json_escape() {
  local text=$1
  text=${text//\\/\\\\}
  text=${text//\"/\\\"}
  text=${text//$'\n'/\\n}
  text=${text//$'\r'/}
  text=${text//$'\t'/\\t}
  printf '%s' "$text"
}

context="The Manage Account AI toolkit folder is $TOOLKIT_ROOT. This repo's AGENTS.md has a Repo profile, so the toolkit's shared instructions below apply to every task in this session.

$(cat "$INSTRUCTIONS")"

if [[ -n $findings ]]; then
  context+="

Toolkit drift check: the lines below are what the toolkit's check reports for this repo. Tell the developer once, in your first reply of this session, and change nothing yourself unless asked:
$findings"
fi

printf '{"hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":"%s"}}\n' "$(json_escape "$context")"
