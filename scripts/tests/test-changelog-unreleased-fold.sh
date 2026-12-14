#!/usr/bin/env bash
# Fixture tests for scripts/check-changelog-unreleased-fold.sh.
#
# Each case builds a throwaway repository in a temp dir, so this runs without
# history, tags or network — which is why it can sit in `precommit` while the
# guard target itself cannot (that one needs a real base ref).
#
# The cases cover the verdict branches plus the escape regression: a bullet
# carrying a literal backslash sequence must still be found in the merged
# changelog. That one is the reason this file exists — `awk -v` unescapes its
# value, so a bullet containing `\n` compared unequal and the guard reported a
# false MISSING (bborbe/coding#184 review).
#
# Cases 6–8 cover the top-heading gate's removal: a branch that has already
# merged the release cut carries the released heading at the top, and its pending
# bullet must still be refused (6), its repaired form must pass (7), and a bullet
# the target section's own tag already carries must be reported `shipped` rather
# than folded (8).
#
# Exits 1 on any failure so CI catches verdict drift.

set -uo pipefail

SCRIPT=$(cd "$(dirname "$0")/.." && pwd)/check-changelog-unreleased-fold.sh
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

passed=0
failed=0

ok() { printf 'ok   %s\n' "$1"; passed=$((passed + 1)); }
no() {
	printf 'FAIL %s\n' "$1"
	printf '     %s\n' "$2"
	failed=$((failed + 1))
}

repo() { # $1 = name -> creates $TMP/$1 on branch master, prints its path
	git init -q -b master "$TMP/$1"
	git -C "$TMP/$1" config user.email test@example.com
	git -C "$TMP/$1" config user.name Test
	printf '%s\n' "$TMP/$1"
}

changelog() { # $1 = repo, stdin = body after the preamble
	{
		printf '# Changelog\n\n'
		cat
	} >"$1/CHANGELOG.md"
}

commit() { # $1 = repo, $2 = message
	git -C "$1" add -A
	git -C "$1" commit -q -m "$2"
}

# run <repo> <base-ref> -> prints the guard's combined output, returns its exit
run() {
	CHANGELOG_ROOT="$1" CHANGELOG_BASE_REF="$2" CHANGELOG_HEAD_REF=HEAD \
		bash "$SCRIPT" 2>&1
}

expect_rc() { # $1 = case, $2 = want rc, $3 = got rc, $4 = output
	if [ "$3" = "$2" ]; then
		ok "$1 (rc=$3)"
	else
		no "$1" "want rc=$2, got rc=$3; output: $(printf '%s' "$4" | head -3 | tr '\n' ' ')"
	fi
}

expect_contains() { # $1 = case, $2 = needle, $3 = output
	case "$3" in
	*"$2"*) ok "$1" ;;
	*) no "$1" "output does not contain '$2': $(printf '%s' "$3" | head -3 | tr '\n' ' ')" ;;
	esac
}

# --- case 1: no new bullet — nothing a merge could fold ---
# The branch carries no bullet the base lacks, so the guard passes without
# computing a merge. This used to be the "top heading is not ## Unreleased"
# early exit; that gate is gone (see case 6), and this case now covers the
# genuine empty-delta path.
r=$(repo no-new-bullet)
changelog "$r" <<'EOF'
## v1.0.0

- feat: released work
EOF
commit "$r" "release v1.0.0"
out=$(run "$r" master)
expect_rc "no-new-bullet passes" 0 "$?" "$out"
expect_contains "no-new-bullet names the empty delta" "adds no bullet the base lacks" "$out"

# --- case 2: the fold — the branch's Unreleased was renamed on the base side ---
r=$(repo fold)
changelog "$r" <<'EOF'
## v1.0.0

- feat: released work
EOF
commit "$r" "release v1.0.0"
changelog "$r" <<'EOF'
## Unreleased

- feat: pending one

## v1.0.0

- feat: released work
EOF
commit "$r" "add pending work"
git -C "$r" branch branch
changelog "$r" <<'EOF'
## v1.1.0

- feat: pending one

## v1.0.0

- feat: released work
EOF
commit "$r" "release v1.1.0"
git -C "$r" switch -q branch
changelog "$r" <<'EOF'
## Unreleased

- feat: pending one
- feat: pending two

## v1.0.0

- feat: released work
EOF
commit "$r" "add pending two"
out=$(run "$r" master)
expect_rc "fold fails" 1 "$?" "$out"
expect_contains "fold names the released section" "would land under: ## v1.1.0" "$out"

# --- case 3: a fresh Unreleased above the release — legitimate, must pass ---
# The branch is cut AFTER the cut, so its `## Unreleased` is a new heading rather
# than the one master renamed. A heading comparison would fail this case; the
# computed merge must not.
r=$(repo fresh-unreleased)
changelog "$r" <<'EOF'
## v1.0.0

- feat: released work
EOF
commit "$r" "release v1.0.0"
changelog "$r" <<'EOF'
## Unreleased

- feat: pending one

## v1.0.0

- feat: released work
EOF
commit "$r" "add pending work"
changelog "$r" <<'EOF'
## v1.1.0

- feat: pending one

## v1.0.0

- feat: released work
EOF
commit "$r" "release v1.1.0"
git -C "$r" branch branch
git -C "$r" switch -q branch
changelog "$r" <<'EOF'
## Unreleased

- feat: legitimately pending

## v1.1.0

- feat: pending one

## v1.0.0

- feat: released work
EOF
commit "$r" "add pending work"
out=$(run "$r" master)
expect_rc "fresh Unreleased passes" 0 "$?" "$out"
expect_contains "fresh Unreleased reports pending" "land under ## Unreleased" "$out"

# --- case 4: escape regression — a backslash in the bullet must still match ---
# `awk -v` unescapes its value, so `\n` in a bullet became a real newline and the
# exact-line compare failed, reporting a false MISSING. This case is why the file
# exists; it must PASS, and it must never print MISSING.
r=$(repo backslash)
changelog "$r" <<'EOF'
## v1.0.0

- feat: released work
EOF
commit "$r" "release v1.0.0"
changelog "$r" <<'EOF'
## Unreleased

- feat: pending one

## v1.0.0

- feat: released work
EOF
commit "$r" "add pending work"
changelog "$r" <<'EOF'
## v1.1.0

- feat: pending one

## v1.0.0

- feat: released work
EOF
commit "$r" "release v1.1.0"
git -C "$r" branch branch
git -C "$r" switch -q branch
changelog "$r" <<'EOF'
## Unreleased

- fix: replace `tr '\n' '\0'` in the writer

## v1.1.0

- feat: pending one

## v1.0.0

- feat: released work
EOF
commit "$r" "add pending work"
out=$(run "$r" master)
expect_rc "backslash bullet passes" 0 "$?" "$out"
case "$out" in
*MISSING*) no "backslash bullet is found in the merged changelog" "reported MISSING" ;;
*) ok "backslash bullet is found in the merged changelog" ;;
esac

# --- case 5: an unpredictable merge fails closed ---
# Master renames the heading while the branch rewrites a bullet in the same
# hunk, so the merge conflicts and the fold cannot be predicted.
r=$(repo conflict)
changelog "$r" <<'EOF'
## v1.0.0

- feat: released work
EOF
commit "$r" "release v1.0.0"
changelog "$r" <<'EOF'
## Unreleased

- feat: pending one

## v1.0.0

- feat: released work
EOF
commit "$r" "add pending work"
git -C "$r" branch branch
changelog "$r" <<'EOF'
## v1.1.0

- feat: pending one, reworded on master

## v1.0.0

- feat: released work
EOF
commit "$r" "release v1.1.0"
git -C "$r" switch -q branch
changelog "$r" <<'EOF'
## Unreleased

- feat: pending one, reworded on the branch

## v1.0.0

- feat: released work
EOF
commit "$r" "reword on the branch"
out=$(run "$r" master)
expect_rc "conflict fails closed" 1 "$?" "$out"
expect_contains "conflict says the merge cannot be predicted" "cannot be predicted" "$out"

# --- case 6: the branch already merged the release cut, so its top heading is
# the released one and the pending bullet sits under it. This is the live
# 2026-12-14 shape (`bborbe/claude-supervisor#1654`): the old top-heading gate
# printed "no pending section at the top to fold" and passed without computing
# anything. It must now be refused. ---
r=$(repo fold-after-merge)
changelog "$r" <<'EOF'
## v1.0.0

- feat: released work
EOF
commit "$r" "release v1.0.0"
changelog "$r" <<'EOF'
## Unreleased

- feat: pending one

## v1.0.0

- feat: released work
EOF
commit "$r" "add pending work"
git -C "$r" branch branch
changelog "$r" <<'EOF'
## v1.1.0

- feat: pending one

## v1.0.0

- feat: released work
EOF
commit "$r" "release v1.1.0"
git -C "$r" switch -q branch
changelog "$r" <<'EOF'
## Unreleased

- feat: pending one
- feat: pending two

## v1.0.0

- feat: released work
EOF
commit "$r" "add pending two"
# The incident's own resolution: merge master, delete `## Unreleased`, fold the
# bullet into the already-released section.
git -C "$r" merge master >/dev/null 2>&1 || true
changelog "$r" <<'EOF'
## v1.1.0

- feat: pending one
- feat: pending two

## v1.0.0

- feat: released work
EOF
git -C "$r" add -A
git -C "$r" commit -q -m "merge master, fold pending two into v1.1.0" || true
out=$(run "$r" master)
expect_rc "fold after merge fails" 1 "$?" "$out"
expect_contains "fold after merge names the released section" "would land under: ## v1.1.0" "$out"
expect_contains "fold after merge names the folded bullet" "FOLDED: - feat: pending two" "$out"

# --- case 7: the same branch repaired — a fresh `## Unreleased` above the
# released heading holding the pending bullet. The control that stops case 6
# passing on a guard that always fails. ---
r=$(repo fold-after-merge-repaired)
changelog "$r" <<'EOF'
## v1.0.0

- feat: released work
EOF
commit "$r" "release v1.0.0"
changelog "$r" <<'EOF'
## Unreleased

- feat: pending one

## v1.0.0

- feat: released work
EOF
commit "$r" "add pending work"
git -C "$r" branch branch
changelog "$r" <<'EOF'
## v1.1.0

- feat: pending one

## v1.0.0

- feat: released work
EOF
commit "$r" "release v1.1.0"
git -C "$r" switch -q branch
changelog "$r" <<'EOF'
## Unreleased

- feat: pending one
- feat: pending two

## v1.0.0

- feat: released work
EOF
commit "$r" "add pending two"
git -C "$r" merge master >/dev/null 2>&1 || true
changelog "$r" <<'EOF'
## Unreleased

- feat: pending two

## v1.1.0

- feat: pending one

## v1.0.0

- feat: released work
EOF
git -C "$r" add -A
git -C "$r" commit -q -m "merge master, restore Unreleased" || true
out=$(run "$r" master)
expect_rc "repaired after merge passes" 0 "$?" "$out"
expect_contains "repaired after merge reports pending" "land under ## Unreleased" "$out"

# --- case 8: a bullet the target section's own tag already carries is released
# work, not a fold — reported `shipped`, never flagged. The base has dropped the
# bullet from `## v1.0.0` (a repair moved it out), so it is a candidate; the tag
# still carries it there. ---
r=$(repo shipped-bullet)
changelog "$r" <<'EOF'
## v1.0.0

- feat: released work
- feat: already shipped
EOF
commit "$r" "release v1.0.0"
git -C "$r" tag v1.0.0
changelog "$r" <<'EOF'
## v1.0.0

- feat: released work
EOF
commit "$r" "repair: move the shipped bullet out"
git -C "$r" branch branch
git -C "$r" switch -q branch
changelog "$r" <<'EOF'
## v1.0.0

- feat: released work
- feat: already shipped
EOF
commit "$r" "re-place the shipped bullet"
out=$(run "$r" master)
expect_rc "shipped bullet passes" 0 "$?" "$out"
expect_contains "shipped bullet is reported shipped" "shipped: - feat: already shipped" "$out"
case "$out" in
*FOLDED*) no "shipped bullet is not flagged" "reported FOLDED" ;;
*) ok "shipped bullet is not flagged" ;;
esac

# --- case 9: the base's top is `## Unreleased`, but a released section sits
# below it and the branch's new bullet lands there. The old base-top gate passed
# this ("no release cut on the base side"); the merge still folds. ---
r=$(repo fold-below-unreleased-base)
changelog "$r" <<'EOF'
## Unreleased

- feat: base pending

## v1.0.0

- feat: released work
EOF
commit "$r" "base with an unreleased and a released section"
git -C "$r" branch branch
git -C "$r" switch -q branch
changelog "$r" <<'EOF'
## Unreleased

- feat: base pending

## v1.0.0

- feat: released work
- feat: branch pending
EOF
commit "$r" "misfile a bullet into the released section"
out=$(run "$r" master)
expect_rc "fold below an Unreleased base fails" 1 "$?" "$out"
expect_contains "fold below an Unreleased base names the released section" "would land under: ## v1.0.0" "$out"

printf '\n%d passed, %d failed\n' "$passed" "$failed"
[ "$failed" -eq 0 ]
