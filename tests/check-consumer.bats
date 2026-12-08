#!/usr/bin/env bats

bats_require_minimum_version 1.5.0

CHECK="$BATS_TEST_DIRNAME/../scripts/check-consumer.sh"

setup() {
  REPO="$BATS_TEST_TMPDIR/repo"
  mkdir -p "$REPO"
}

write_onboarded_agents_md() {
  printf '# Repo\n\n## Repo profile\n\n| Entry | Value |\n|---|---|\n' > "$REPO/AGENTS.md"
  printf '%s\n' "$@" >> "$REPO/AGENTS.md"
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

@test "check-consumer.sh reports a restated rule in AGENTS.md with its line" {
  write_onboarded_agents_md 'Slices follow the Size Guide.'

  run --separate-stderr "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [ "$output" = "AGENTS.md:7: restates a toolkit rule (matches 'size guide')" ]
}

@test "check-consumer.sh reports 800 as a whole number" {
  write_onboarded_agents_md 'A pull request stays under about 800 lines.'

  run "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ "$output" = "AGENTS.md:7: restates a toolkit rule (matches '800')" ]
}

@test "check-consumer.sh reports nothing for 8000, 1800, 8001 or a pointer line" {
  write_onboarded_agents_md \
    'The port is 8000.' \
    'It started in 1800.' \
    'The fallback port is 8001.' \
    "How a spec's work is sliced is the toolkit's rule."

  run "$CHECK" "$REPO"

  [ "$status" -eq 0 ]
  [ -z "$output" ]
}
