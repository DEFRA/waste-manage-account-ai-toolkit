#!/usr/bin/env bats

bats_require_minimum_version 1.5.0

CHECK="$BATS_TEST_DIRNAME/../scripts/check-consumer.sh"

setup() {
  REPO="$BATS_TEST_TMPDIR/repo"
  mkdir -p "$REPO"
}

@test "check-consumer.sh prints nothing for a folder with no AGENTS.md" {
  printf 'Follow the size guide.\n' > "$REPO/README.md"

  run "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "check-consumer.sh prints nothing when AGENTS.md has no Repo profile" {
  printf '# Repo\n\nThe Repo profile is described elsewhere. Follow the size guide.\n' > "$REPO/AGENTS.md"

  run "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "check-consumer.sh refuses a path that is not a folder" {
  printf 'text\n' > "$REPO/file.md"

  run --separate-stderr "$CHECK" "$REPO/file.md"

  [ "$status" -eq 2 ]
  [ -z "$output" ]
  [ "$stderr" = "check-consumer.sh: $REPO/file.md is not a folder" ]
}

@test "check-consumer.sh prints the usage line for an unknown flag" {
  run --separate-stderr "$CHECK" --foo

  [ "$status" -eq 2 ]
  [ -z "$output" ]
  [ "$stderr" = "Usage: check-consumer.sh [<repo folder>]" ]
}

@test "check-consumer.sh prints the usage line for a second argument" {
  run --separate-stderr "$CHECK" "$REPO" "$REPO"

  [ "$status" -eq 2 ]
  [ -z "$output" ]
  [ "$stderr" = "Usage: check-consumer.sh [<repo folder>]" ]
}
