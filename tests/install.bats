#!/usr/bin/env bats

TOOLKIT="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
INSTALL="$TOOLKIT/install.sh"

setup() {
  HOME="$BATS_TEST_TMPDIR/home"
  mkdir -p "$HOME"
  export HOME
}

@test "install.sh exits 2 for an unknown flag" {
  run "$INSTALL" --force

  [ "$status" -eq 2 ]
  [[ $output == "Usage: install.sh"* ]]
  [ ! -e "$HOME/.agents" ]
}
