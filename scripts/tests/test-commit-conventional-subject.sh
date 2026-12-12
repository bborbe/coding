#!/usr/bin/env bash
# test-commit-conventional-subject.sh — fixture tests for the
# git-commit/conventional-subject-required rule in scripts/rule-checks.sh.
#
#   1. a source-changing PR whose only subject is non-conventional FAILS
#      (the rule id appears in the JSON);
#   2. a conventional subject PASSES (the rule id does not appear);
#   3. a `Changelog: skip` trailer PASSES;
#   4. a repo declaring `changelog: hand-written` is not checked.

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
CHECKS="$ROOT/scripts/rule-checks.sh"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

RULE="git-commit/conventional-subject-required"

fail() { echo "FAIL: $*" >&2; exit 1; }

make_repo() {
  local d="$1"
  mkdir -p "$d"
  git -C "$d" init -q
  git -C "$d" config user.email test@example.com
  git -C "$d" config user.name Test
  printf '# Changelog\n\n## v1.0.0\n' > "$d/CHANGELOG.md"
  printf 'package foo\n' > "$d/foo.go"
  git -C "$d" add CHANGELOG.md foo.go
  git -C "$d" commit -qm "chore: initial"
}

# run_rule <dir> → prints the count of the rule id in the JSON.
run_rule() {
  local d="$1" out
  out=$(bash "$CHECKS" "$d" "$d/foo.go" 2>/dev/null)
  printf '%s' "$out" | grep -c "$RULE" || true
}

# --- 1. non-conventional subject fails ------------------------------------
R1="$TMP/r1"; make_repo "$R1"
printf 'package foo\n\nfunc A() {}\n' > "$R1/foo.go"
git -C "$R1" add foo.go
git -C "$R1" commit -qm "Add the A function"
[ "$(run_rule "$R1")" -ge 1 ] || fail "non-conventional subject must fail"

# --- 2. conventional subject passes ---------------------------------------
R2="$TMP/r2"; make_repo "$R2"
printf 'package foo\n\nfunc A() {}\n' > "$R2/foo.go"
git -C "$R2" add foo.go
git -C "$R2" commit -qm "fix: add the A function"
[ "$(run_rule "$R2")" -eq 0 ] || fail "conventional subject must pass"

# --- 3. Changelog: skip passes --------------------------------------------
R3="$TMP/r3"; make_repo "$R3"
printf 'package foo\n\nfunc A() {}\n' > "$R3/foo.go"
git -C "$R3" add foo.go
git -C "$R3" commit -qm "Add the A function" -m "Changelog: skip"
[ "$(run_rule "$R3")" -eq 0 ] || fail "a Changelog: skip trailer must pass"

# --- 4. hand-written opt-out is not checked -------------------------------
R4="$TMP/r4"; make_repo "$R4"
printf 'release:\n  autoRelease: true\nchangelog: hand-written\n' > "$R4/.maintainer.yaml"
printf 'package foo\n\nfunc A() {}\n' > "$R4/foo.go"
git -C "$R4" add .maintainer.yaml foo.go
git -C "$R4" commit -qm "Add the A function"
[ "$(run_rule "$R4")" -eq 0 ] || fail "a hand-written opt-out must not be checked"

# --- 5. a linked worktree is still checked --------------------------------
# The PR-review checkout is a linked worktree, where `.git` is a FILE (a gitdir
# pointer), not a directory. A `-d` test silently skipped the rule there; this
# case is the regression guard.
R5="$TMP/r5"; make_repo "$R5"
WT="$TMP/r5-wt"
git -C "$R5" worktree add -q "$WT" -b feat/wt
printf 'package foo\n\nfunc A() {}\n' > "$WT/foo.go"
git -C "$WT" add foo.go
git -C "$WT" commit -qm "Add the A function"
[ -f "$WT/.git" ] || fail "fixture precondition: .git must be a file in a linked worktree"
[ "$(run_rule "$WT")" -ge 1 ] || fail "a linked worktree must still be checked (.git is a file)"

echo "test-commit-conventional-subject: PASS"
