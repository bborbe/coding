#!/usr/bin/env bash
# The fold guard must not report a stalled releaser on a repo that folds per-PR
# fragments: `changelog.d/*.md` is the producer until the post-merge fold promotes
# it into `## Unreleased`. Without that arm every fragment branch reads STALLED —
# a red that means nothing, and on master it would mail the operator once per merge
# between the merge push and the fold commit.
#
# Two directions: a fragment tree must not stall; a tree with the same shape and no
# fragment must still stall, so the arm cannot silently disable the check.
set -uo pipefail

REPO="$(cd "$(dirname "$0")/../.." && pwd)"
GUARD="$REPO/scripts/check-changelog-fold.sh"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

passed=0
failed=0
ok() { printf 'ok   %s\n' "$1"; passed=$((passed + 1)); }
no() { printf 'FAIL %s\n     %s\n' "$1" "$2"; failed=$((failed + 1)); }

make_repo() { # <dir> <with-fragment: yes|no>
	local d="$1"
	mkdir -p "$d"
	printf '# Changelog\n\n## v1.0.0\n\n- feat: shipped\n' >"$d/CHANGELOG.md"
	git -C "$d" init -q
	git -C "$d" add -A
	git -C "$d" -c user.email=a@b -c user.name=t commit -qm base
	git -C "$d" tag v1.0.0
	if [ "$2" = yes ]; then
		mkdir -p "$d/changelog.d"
		printf -- '- feat: new\n' >"$d/changelog.d/feat-x.md"
		printf '# fragments\n' >"$d/changelog.d/README.md"
	fi
	printf 'x\n' >"$d/src-new.js"
	git -C "$d" add -A
	git -C "$d" -c user.email=a@b -c user.name=t commit -qm change
}

with_fragment="$TMP/with"
make_repo "$with_fragment" yes
CHANGELOG_ROOT="$with_fragment" bash "$GUARD" >"$TMP/with.log" 2>&1 || true
if grep -q 'STALLED' "$TMP/with.log"; then
	no "fragment tree: no stalled-releaser report" "STALLED printed"
else
	ok "fragment tree: no stalled-releaser report"
fi

without_fragment="$TMP/without"
make_repo "$without_fragment" no
CHANGELOG_ROOT="$without_fragment" bash "$GUARD" >"$TMP/without.log" 2>&1 || true
if grep -q 'STALLED' "$TMP/without.log"; then
	ok "no-fragment control: stalled-releaser still reported"
else
	no "no-fragment control: stalled-releaser still reported" "no STALLED line"
fi

printf '\n%d passed, %d failed\n' "$passed" "$failed"
[ "$failed" -eq 0 ]
