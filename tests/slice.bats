#!/usr/bin/env bats
# shellcheck disable=SC2016  # the backticks are the profile's Markdown, not a command

SLICE="$BATS_TEST_DIRNAME/../skills/slice-deliver/scripts/slice.sh"

setup() {
  REPO="$BATS_TEST_TMPDIR/repo"
  STUBS="$BATS_TEST_TMPDIR/bin"
  mkdir -p "$REPO" "$STUBS"
  # A gh that is never signed in, so no test reaches GitHub.
  printf '#!/bin/sh\nexit 1\n' > "$STUBS/gh"
  chmod +x "$STUBS/gh"
  PATH="$STUBS:$PATH"
  export GIT_AUTHOR_NAME=Test GIT_AUTHOR_EMAIL=test@example.com
  export GIT_COMMITTER_NAME=Test GIT_COMMITTER_EMAIL=test@example.com
  git -C "$REPO" init --quiet
  cd "$REPO" || return 1
}

write_profile() {
  {
    printf '# Repo\n\n## Repo profile\n\n'
    printf '| Entry | Value |\n'
    printf '|-------|-------|\n'
    printf '%s\n' "$@"
    printf '\n## Constraints\n'
  } > AGENTS.md
}

write_spec() {
  local path=$1
  mkdir -p "$(dirname "$path")"
  cat > "$path" << 'EOF'
# Spec

### Work breakdown

| Slice | Work | Verified by |
|-------|------|-------------|
| 1 | Add the thing | A test of the thing |
EOF
}

write_spec_with_notes() {
  local path=$1 notes=$2
  mkdir -p "$(dirname "$path")"
  cat > "$path" << EOF
# Spec

### Work breakdown

| Slice | Work | Verified by |
|-------|------|-------------|
| 1 | Add the thing | A test of the thing |
| 2 | Extend the thing | A test of the extension |

## Notes

$notes
EOF
}

write_breakdown() {
  local path=$1 header=$2 row=$3
  mkdir -p "$(dirname "$path")"
  {
    printf '# Spec\n\n### Work breakdown\n\n'
    printf '%s\n' "$header"
    sed 's/[^|]\{1,\}/---/g' <<< "$header"
    printf '%s\n' "$row"
  } > "$path"
}

commit_fixture() {
  git add -A
  git -c commit.gpgsign=false commit --quiet --no-verify -m fixture
}

load_profile_value() {
  # shellcheck disable=SC2034  # read by the evaluated profile_value
  PROFILE_FILE=AGENTS.md
  eval "$(sed -n '/^profile_value() {$/,/^}$/p' "$SLICE")"
}

has_line() {
  local line=$1
  grep -Fxq -- "$line" <<< "$output"
}

@test "profile_value strips the backticks from a value" {
  write_profile '| Specs folder | `docs/specs/` |'
  load_profile_value

  run profile_value "Specs folder"

  [ "$status" -eq 0 ]
  [ "$output" = "docs/specs/" ]
}

@test "profile_value keeps a pipe inside a value" {
  write_profile '| Gate prerequisites | `make deps | tee deps.log` |'
  load_profile_value

  run profile_value "Gate prerequisites"

  [ "$status" -eq 0 ]
  [ "$output" = "make deps | tee deps.log" ]
}

@test "profile_value prints nothing for a missing entry" {
  write_profile '| Specs folder | `specs/` |'
  load_profile_value

  run profile_value "Gate prerequisites"

  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "status reports a profile without a Specs folder as a blocker" {
  write_profile '| Spec file naming | `NNNN-<slug>.md` |'
  write_spec specs/0001-x.md
  commit_fixture

  run "$SLICE" status specs/0001-x.md 1

  [ "$status" -eq 0 ]
  has_line "blocker=profile: missing Specs folder"
}

@test "status reports a profile without Gate prerequisites as a blocker" {
  write_profile '| Specs folder | `specs/` |'
  write_spec specs/0001-x.md
  commit_fixture

  run "$SLICE" status 1 1

  [ "$status" -eq 0 ]
  has_line "blocker=profile: missing Gate prerequisites"
  [[ $output != *"missing Spec file naming"* ]]
}

@test "a spec number resolves a four-digit spec in the Specs folder" {
  write_profile '| Specs folder | `specs/` |'
  write_spec specs/0004-x.md
  write_spec specs/003-y.md
  commit_fixture

  run "$SLICE" status 4 1

  [ "$status" -eq 0 ]
  has_line "spec_file=specs/0004-x.md"
}

@test "a spec number resolves a three-digit spec in the Specs folder" {
  write_profile '| Specs folder | `specs/` |'
  write_spec specs/0004-x.md
  write_spec specs/003-y.md
  commit_fixture

  run "$SLICE" status 3 1

  [ "$status" -eq 0 ]
  has_line "spec_file=specs/003-y.md"
}

@test "a spec number resolves a spec in a ./ Specs folder" {
  write_profile '| Specs folder | `./specs/` |'
  write_spec specs/0008-x.md
  commit_fixture

  run "$SLICE" status 8 1

  [ "$status" -eq 0 ]
  has_line "spec_file=specs/0008-x.md"
}

@test "a spec number resolves a spec in a symlinked Specs folder" {
  mkdir real
  ln -s real specs
  write_spec real/0008-x.md
  write_profile '| Specs folder | `specs/` |'
  commit_fixture

  run "$SLICE" status 8 1

  [ "$status" -eq 0 ]
  has_line "spec_file=specs/0008-x.md"
}

@test "a spec number matching two specs is refused" {
  write_profile '| Specs folder | `specs/` |'
  write_spec specs/0004-x.md
  write_spec specs/004-z.md
  commit_fixture

  run "$SLICE" status 4 1

  [ "$status" -eq 1 ]
  [[ $output == *"found 2"* ]]
}

@test "status prints the Gate prerequisites value" {
  write_profile '| Specs folder | `specs/` |' '| Gate prerequisites | `make deps` |'
  write_spec specs/0001-x.md
  commit_fixture

  run "$SLICE" status 1 1

  [ "$status" -eq 0 ]
  has_line "prerequisites=make deps"
}

@test "a slice branch comes from the spec name when the Notes give no branch" {
  write_profile '| Specs folder | `specs/` |'
  write_spec_with_notes specs/0007-ABC-42-thing.md '- Nothing about branches.'
  commit_fixture

  run "$SLICE" status 7 2

  [ "$status" -eq 0 ]
  has_line "slice_branch=ABC-42-thing-slice-2"
  has_line "previous_branch=ABC-42-thing-slice-1"
}

@test "a slice branch comes from the story branch the Notes give" {
  write_profile '| Specs folder | `specs/` |'
  write_spec_with_notes specs/0007-ABC-42-thing.md '- Branch: `ABC-42-short`.'
  commit_fixture

  run "$SLICE" status 7 2

  [ "$status" -eq 0 ]
  has_line "slice_branch=ABC-42-short-slice-2"
  has_line "previous_branch=ABC-42-short-slice-1"
}

@test "a slice branch the Notes give keeps a single slice suffix" {
  write_profile '| Specs folder | `specs/` |'
  write_spec_with_notes specs/0007-ABC-42-thing.md '- Branches: `ABC-42-short-slice-1`, `-slice-2`.'
  commit_fixture

  run "$SLICE" status 7 2

  [ "$status" -eq 0 ]
  has_line "slice_branch=ABC-42-short-slice-2"
  has_line "previous_branch=ABC-42-short-slice-1"
}

@test "a Notes branch with -slice- before the end keeps its whole name" {
  write_profile '| Specs folder | `specs/` |'
  write_spec_with_notes specs/0007-ABC-42-thing.md '- Branch: `ABC-42-slice-thing`.'
  commit_fixture

  run "$SLICE" status 7 2

  [ "$status" -eq 0 ]
  has_line "slice_branch=ABC-42-slice-thing-slice-2"
}

@test "a Notes branch ending in -slice- without digits keeps its whole name" {
  write_profile '| Specs folder | `specs/` |'
  write_spec_with_notes specs/0007-ABC-42-thing.md '- Branch: `ABC-42-short-slice-`.'
  commit_fixture

  run "$SLICE" status 7 2

  [ "$status" -eq 0 ]
  has_line "slice_branch=ABC-42-short-slice--slice-2"
}

@test "a Notes branch that is only the story and a slice gives way to the spec name" {
  write_profile '| Specs folder | `specs/` |'
  write_spec_with_notes specs/0007-ABC-42-thing.md '- Branch: `ABC-42-slice-1`.'
  commit_fixture

  run "$SLICE" status 7 2

  [ "$status" -eq 0 ]
  has_line "slice_branch=ABC-42-thing-slice-2"
  has_line "previous_branch=ABC-42-thing-slice-1"
}

@test "status treats a branch whose upstream is gone from origin as unpushed" {
  write_profile '| Specs folder | `specs/` |'
  write_spec specs/0001-x.md
  commit_fixture
  git init --quiet --bare "$BATS_TEST_TMPDIR/origin.git"
  git remote add origin "$BATS_TEST_TMPDIR/origin.git"
  git push --quiet --no-verify --set-upstream origin HEAD:merged-story
  git push --quiet --no-verify origin --delete merged-story
  git fetch --quiet --prune origin

  run "$SLICE" status 1 1

  [ "$status" -eq 0 ]
  has_line "unpushed="
  has_line "stage=checks"
}

@test "status reads a five-column table by its headers" {
  write_profile '| Specs folder | `specs/` |' '| Gate prerequisites | `make deps` |'
  write_breakdown specs/0001-x.md \
    '| Slice | Work | Criteria | Size | Verified by |' \
    '| 1 | Add the thing | 1 to 3 | near the guide | A test of the thing |'
  commit_fixture

  run "$SLICE" status 1 1

  [ "$status" -eq 0 ]
  has_line "slice_work=Add the thing"
  has_line "slice_criteria=1 to 3"
  has_line "slice_size=near the guide"
  has_line "slice_verified_by=A test of the thing"
}

@test "status reads five columns in another order by their headers" {
  write_profile '| Specs folder | `specs/` |' '| Gate prerequisites | `make deps` |'
  write_breakdown specs/0001-x.md \
    '| Slice | Size | Verified by | Criteria | Work |' \
    '| 1 | near the guide | A test of the thing | 1 to 3 | Add the thing |'
  commit_fixture

  run "$SLICE" status 1 1

  [ "$status" -eq 0 ]
  has_line "slice_work=Add the thing"
  has_line "slice_criteria=1 to 3"
  has_line "slice_size=near the guide"
  has_line "slice_verified_by=A test of the thing"
}

@test "status reads a three-column table as before, with no criteria or size" {
  write_profile '| Specs folder | `specs/` |' '| Gate prerequisites | `make deps` |'
  write_spec specs/0001-x.md
  commit_fixture

  run "$SLICE" status 1 1

  [ "$status" -eq 0 ]
  has_line "slice_work=Add the thing"
  has_line "slice_verified_by=A test of the thing"
  has_line "slice_criteria="
  has_line "slice_size="
  has_line "size_accepted=no"
}

@test "status reads a table with no header row by position" {
  write_profile '| Specs folder | `specs/` |' '| Gate prerequisites | `make deps` |'
  mkdir -p specs
  printf '# Spec\n\n### Work breakdown\n\n| 1 | Add the thing | A test of the thing |\n' > specs/0001-x.md
  commit_fixture

  run "$SLICE" status 1 1

  [ "$status" -eq 0 ]
  has_line "slice_work=Add the thing"
  has_line "slice_verified_by=A test of the thing"
  has_line "slice_criteria="
  has_line "slice_size="
  has_line "size_accepted=no"
}

@test "status prints a last Verified by cell that holds a pipe whole" {
  write_profile '| Specs folder | `specs/` |' '| Gate prerequisites | `make deps` |'
  write_breakdown specs/0001-x.md \
    '| Slice | Work | Criteria | Size | Verified by |' \
    '| 1 | Add the thing | 1 to 3 | near the guide | a | b |'
  commit_fixture

  run "$SLICE" status 1 1

  [ "$status" -eq 0 ]
  has_line "slice_verified_by=a | b"
}

@test "status reads the real table, not a format example above it" {
  write_profile '| Specs folder | `specs/` |' '| Gate prerequisites | `make deps` |'
  mkdir -p specs
  cat > specs/0001-x.md << 'SPEC'
# Spec

### Work breakdown

```markdown
| Slice | Size | Verified by | Criteria | Work |
|-------|------|-------------|----------|------|
| n | <size> | <tests> | <criteria> | <work> |
```

| Slice | Work | Criteria | Size | Verified by |
|-------|------|----------|------|-------------|
| 1 | Add the thing | 1 to 3 | near the guide | A test of the thing |
SPEC
  commit_fixture

  run "$SLICE" status 1 1

  [ "$status" -eq 0 ]
  has_line "slice_work=Add the thing"
  has_line "slice_criteria=1 to 3"
  has_line "slice_size=near the guide"
  has_line "slice_verified_by=A test of the thing"
}

@test "status accepts a Size cell that gives a reason after over the guide:" {
  write_profile '| Specs folder | `specs/` |' '| Gate prerequisites | `make deps` |'
  write_breakdown specs/0001-x.md \
    '| Slice | Work | Criteria | Size | Verified by |' \
    '| 1 | Add the thing | 1 to 3 | over the guide: one decision | A test of the thing |'
  commit_fixture

  run "$SLICE" status 1 1

  [ "$status" -eq 0 ]
  has_line "size_accepted=yes"
}

@test "status does not accept a Size cell without the marker" {
  write_profile '| Specs folder | `specs/` |' '| Gate prerequisites | `make deps` |'
  write_breakdown specs/0001-x.md \
    '| Slice | Work | Criteria | Size | Verified by |' \
    '| 1 | Add the thing | 1 to 3 | near the guide | A test of the thing |'
  commit_fixture

  run "$SLICE" status 1 1

  [ "$status" -eq 0 ]
  has_line "size_accepted=no"
}

@test "status does not accept over the guide: with no reason after it" {
  write_profile '| Specs folder | `specs/` |' '| Gate prerequisites | `make deps` |'
  write_breakdown specs/0001-x.md \
    '| Slice | Work | Criteria | Size | Verified by |' \
    '| 1 | Add the thing | 1 to 3 | over the guide: | A test of the thing |'
  commit_fixture

  run "$SLICE" status 1 1

  [ "$status" -eq 0 ]
  has_line "slice_size=over the guide:"
  has_line "size_accepted=no"
}
