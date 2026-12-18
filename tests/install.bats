#!/usr/bin/env bats

TOOLKIT="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
INSTALL="$TOOLKIT/install.sh"
MARKETPLACE="waste-manage-account-ai-toolkit"
GIT_SOURCE="DEFRA/waste-manage-account-ai-toolkit"
OLD_CLONE_MESSAGE_END="is no longer used; you can delete it"
INSTALLED="Installed wma-ai-toolkit as a Codex plugin; start a new Codex session to use it"

setup() {
  HOME="$BATS_TEST_TMPDIR/home"
  XDG_DATA_HOME="$BATS_TEST_TMPDIR/data"
  mkdir -p "$HOME" "$XDG_DATA_HOME"
  export HOME XDG_DATA_HOME

  CODEX_STUB_DIR="$BATS_TEST_TMPDIR"
  CODEX_LOG="$CODEX_STUB_DIR/codex.log"
  export CODEX_STUB_DIR
  mkdir -p "$CODEX_STUB_DIR/bin"
  write_codex_stub "$CODEX_STUB_DIR/bin/codex"
  PATH="$CODEX_STUB_DIR/bin:$PATH"
}

make_old_install() {
  OLD_CLONE_DIR="$XDG_DATA_HOME/waste-manage-account-ai-toolkit"
  mkdir -p "$OLD_CLONE_DIR/skills/commit" "$OLD_CLONE_DIR/skills/pr-review" "$HOME/.agents/skills"
  ln -s "$OLD_CLONE_DIR/skills/commit" "$HOME/.agents/skills/commit"
  ln -s "$OLD_CLONE_DIR/skills/pr-review" "$HOME/.agents/skills/pr-review"
  ln -s "$OLD_CLONE_DIR" "$HOME/.wma-ai-toolkit"
}

# The stub mirrors codex 0.164.0: the same marketplace name from another source is refused.
write_codex_stub() {
  cat >"$1" <<'STUB'
#!/usr/bin/env bash
echo "$*" >>"$CODEX_STUB_DIR/codex.log"
if [[ -n "${CODEX_FAIL:-}" && "$*" == "$CODEX_FAIL" ]]; then
  echo "codex stub: $* failed" >&2
  exit 3
fi
source_file="$CODEX_STUB_DIR/marketplace-source"
case "$1 $2 $3" in
  "plugin marketplace add")
    if [[ -f "$source_file" && "$(cat "$source_file")" != "$4" ]]; then
      echo "Error: marketplace is already added from a different source; remove it before adding this source" >&2
      exit 1
    fi
    echo "$4" >"$source_file"
    ;;
  "plugin marketplace remove")
    [[ -f "$source_file" ]] || { echo "Error: marketplace $4 is not added" >&2; exit 1; }
    rm "$source_file"
    ;;
esac
STUB
  chmod +x "$1"
}

@test "install.sh adds the Git marketplace and the plugin each time it runs" {
  for _ in 1 2; do
    rm -f "$CODEX_LOG"

    run "$INSTALL"

    [ "$status" -eq 0 ]
    [ "${lines[-1]}" = "$INSTALLED" ]
    [ "$(cat "$CODEX_LOG")" = "plugin marketplace add $GIT_SOURCE
plugin add wma-ai-toolkit@$MARKETPLACE" ]
  done
}

@test "install.sh exits 1 and changes nothing when codex is not on the PATH" {
  mkdir "$BATS_TEST_TMPDIR/bash-only"
  ln -s "$(command -v bash)" "$BATS_TEST_TMPDIR/bash-only/bash"

  run env PATH="$BATS_TEST_TMPDIR/bash-only" "$INSTALL"

  [ "$status" -eq 1 ]
  [ "$output" = "install.sh: codex not found on the PATH" ]
  [ -z "$(ls -A "$HOME")" ]
  [ ! -e "$CODEX_LOG" ]
}

@test "install.sh stops with codex's status and message when a codex call fails" {
  export CODEX_FAIL="plugin marketplace add $GIT_SOURCE"

  run "$INSTALL"

  [ "$status" -eq 3 ]
  [[ $output == *"codex stub: $CODEX_FAIL failed"* ]]
  [ "$(cat "$CODEX_LOG")" = "$CODEX_FAIL" ]
}

@test "install.sh --dir removes the marketplace and adds the folder as its source" {
  mkdir "$BATS_TEST_TMPDIR/checkout"

  run "$INSTALL" --dir "$BATS_TEST_TMPDIR/checkout"

  [ "$status" -eq 0 ]
  [ "${lines[-1]}" = "$INSTALLED" ]
  [ "$(cat "$CODEX_LOG")" = "plugin marketplace remove $MARKETPLACE
plugin marketplace add $BATS_TEST_TMPDIR/checkout
plugin add wma-ai-toolkit@$MARKETPLACE" ]
}

@test "install.sh --dir exits 1 for a missing folder and calls no codex" {
  run "$INSTALL" --dir "$BATS_TEST_TMPDIR/missing"

  [ "$status" -eq 1 ]
  [ "$output" = "install.sh: $BATS_TEST_TMPDIR/missing is not a folder" ]
  [ ! -e "$CODEX_LOG" ]
}

@test "install.sh without --dir after --dir adds the Git source again" {
  mkdir "$BATS_TEST_TMPDIR/checkout"
  "$INSTALL" --dir "$BATS_TEST_TMPDIR/checkout"
  rm "$CODEX_LOG"

  run "$INSTALL"

  [ "$status" -eq 0 ]
  [ "${lines[-1]}" = "$INSTALLED" ]
  [ "$(cat "$CODEX_LOG")" = "plugin marketplace add $GIT_SOURCE
plugin marketplace remove $MARKETPLACE
plugin marketplace add $GIT_SOURCE
plugin add wma-ai-toolkit@$MARKETPLACE" ]
  [ "$(cat "$CODEX_STUB_DIR/marketplace-source")" = "$GIT_SOURCE" ]
}

@test "install.sh removes old skill links and keeps other links and folders" {
  make_old_install
  mkdir -p "$BATS_TEST_TMPDIR/elsewhere/other" "$HOME/.agents/skills/real"
  ln -s "$BATS_TEST_TMPDIR/elsewhere/other" "$HOME/.agents/skills/other"

  run "$INSTALL"

  [ "$status" -eq 0 ]
  [ ! -L "$HOME/.agents/skills/commit" ]
  [ ! -L "$HOME/.agents/skills/pr-review" ]
  [ -L "$HOME/.agents/skills/other" ]
  [ -d "$HOME/.agents/skills/real" ]
  [ ! -L "$HOME/.agents/skills/real" ]
}

@test "install.sh removes skill links into the checkout of an old --dir install" {
  local checkout="$BATS_TEST_TMPDIR/checkout"
  mkdir -p "$checkout/skills/commit" "$BATS_TEST_TMPDIR/elsewhere/skills/other" "$HOME/.agents/skills"
  ln -s "$checkout/skills/commit" "$HOME/.agents/skills/commit"
  ln -s "$BATS_TEST_TMPDIR/elsewhere/skills/other" "$HOME/.agents/skills/other"
  ln -s "$checkout" "$HOME/.wma-ai-toolkit"

  run "$INSTALL"

  [ "$status" -eq 0 ]
  [ ! -L "$HOME/.agents/skills/commit" ]
  [ -d "$checkout/skills/commit" ]
  [ -L "$HOME/.agents/skills/other" ]
  [ ! -L "$HOME/.wma-ai-toolkit" ]
}

@test "install.sh removes the ~/.wma-ai-toolkit symlink" {
  make_old_install

  run "$INSTALL"

  [ "$status" -eq 0 ]
  [ ! -L "$HOME/.wma-ai-toolkit" ]
  [ "${lines[-1]}" = "$INSTALLED" ]
}

@test "install.sh exits 1 and keeps a real ~/.wma-ai-toolkit folder" {
  mkdir "$HOME/.wma-ai-toolkit"

  run "$INSTALL"

  [ "$status" -eq 1 ]
  [ "$output" = "install.sh: ~/.wma-ai-toolkit is not a symlink; remove it by hand" ]
  [ -d "$HOME/.wma-ai-toolkit" ]
}

@test "install.sh keeps the old clone folder and says it can be deleted" {
  make_old_install

  run "$INSTALL"

  [ "$status" -eq 0 ]
  [ -d "$OLD_CLONE_DIR/skills/commit" ]
  [ "${lines[-2]}" = "install.sh: the old install at $OLD_CLONE_DIR $OLD_CLONE_MESSAGE_END" ]
}

@test "install.sh prints no old install message without the old clone folder" {
  run "$INSTALL"

  [ "$status" -eq 0 ]
  [[ $output != *"$OLD_CLONE_MESSAGE_END"* ]]
}

@test "install.sh keeps the old install when a codex call fails" {
  make_old_install

  run env CODEX_FAIL="plugin add wma-ai-toolkit@$MARKETPLACE" "$INSTALL"

  [ "$status" -eq 3 ]
  [ -L "$HOME/.agents/skills/commit" ]
  [ -L "$HOME/.agents/skills/pr-review" ]
  [ -L "$HOME/.wma-ai-toolkit" ]
}

@test "install.sh exits 2 for an unknown flag" {
  run "$INSTALL" --force

  [ "$status" -eq 2 ]
  [[ $output == "Usage: install.sh"* ]]
  [ ! -e "$HOME/.agents" ]
  [ ! -e "$CODEX_LOG" ]
}
