#!/usr/bin/env bash
#
# Changelog unreleased-fold PRE-CHECK.
#
# The sibling `check-changelog-fold.sh` runs on a push to master, i.e. AFTER the
# merge landed, and reports what that merge did. By then master is already red
# and the failure mail is already in the operator's inbox — on
# `bborbe/claude-supervisor` that was 91 consecutive runs before it was repaired
# on 2026-10-31, and the repair PR itself was folded by its own merge.
#
# This guard asks the same question BEFORE the merge, by computing the merge:
#
#   a release cut renames the top `## Unreleased` to `## vX.Y.Z` on master. A PR
#   branch cut before that cut still carries `## Unreleased`. GitHub's merge
#   resolution matches the BULLET LIST rather than the heading, so the branch's
#   new bullets are spliced into the already-released section — cleanly, with no
#   conflict and no warning. The changelog then claims work the tag does not
#   contain, and the post-merge guard fails master.
#
# THE VERDICT IS THE MERGE ITSELF, not a heading heuristic. `git merge-tree
# --write-tree` computes the merge of the base branch into the PR head without
# touching any working tree, and the check reads where each of the PR's new
# bullets lands in the RESULT. A bullet that lands under a released heading whose
# tag does not carry it is the fold, named exactly, before it can happen.
#
# A heading comparison alone would be wrong in the common, legitimate case: a
# branch cut AFTER the release adds a fresh `## Unreleased` above `## vX.Y.Z`,
# and that merges cleanly and correctly. `merge-tree` sees the difference because
# the bullet lands under `## Unreleased` in the result; a `head top is
# ## Unreleased while base top is ## vX.Y.Z` test does not.
#
# SCOPE — the probe runs only when the branch carries at least one bullet the
# base does not have anywhere in its changelog. With no new bullet there is
# nothing a merge could fold, and the check passes without computing a merge at
# all. There is no heading-position condition: the verdict is where each new
# bullet lands in the computed merge and whether that section's own tag already
# carries it, so neither side's topmost heading can short-circuit the check.
#
# THE BRANCH'S TOPMOST HEADING WAS ONCE A SCOPE CONDITION, and that was the
# defect this check first shipped with. A branch that has already merged the
# release cut into itself carries the released heading at the top: its
# `## Unreleased` was consumed by that merge, and the pending bullet now sits
# under `## vX.Y.Z`. A topmost-heading gate reads that as "nothing pending" and
# passes without computing anything — it passes on exactly the fold it exists to
# catch. Measured 2026-12-14 on `bborbe/claude-supervisor#1654`: the merge folded
# the liveness-oracle fix into `## v0.486.0`, and the guard printed "topmost
# section is '## v0.486.0' — no pending section at the top to fold".
#
# The BASE's topmost heading is not a condition either, for the same reason one
# step out: a base whose top is `## Unreleased` still carries released sections
# below it, and a bullet the merge splices into one of those is the same fold.
#
# The candidates are therefore every bullet HEAD carries that the base does not
# carry ANYWHERE. Where a candidate lands in the computed merge decides its
# verdict, and a released heading is only a fold when that section's own tag does
# not already carry the bullet: a bullet the tag's section carries is released
# work being re-placed by an unfold repair, which is legitimate.
#
# An unanswerable question is a failure, never a pass: an unresolvable base ref
# or a merge that conflicts in the changelog is reported as FAIL, because a
# silent pass there is indistinguishable from a real one.
#
# Exit codes: 0 clean (or out of scope), 1 fold predicted or the question
# unanswerable.
#
# Run from the repo root (`CHANGELOG_BASE_REF` defaults to `origin/master`), or
# from the reusable workflow .github/workflows/changelog-unreleased-fold-guard.yml,
# which a consuming repo calls from its own `pull_request` job.

set -euo pipefail

# ROOT defaults to the repo the script lives in (the local / Makefile case).
# CHANGELOG_ROOT overrides it for the reusable workflow, which runs this script
# from a sibling checkout of coding while the CHANGELOG under test belongs to
# the calling repo.
ROOT=${CHANGELOG_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}
cd "$ROOT"

CHANGELOG=${CHANGELOG_PATH:-CHANGELOG.md}
BASE_REF=${CHANGELOG_BASE_REF:-origin/master}
HEAD_REF=${CHANGELOG_HEAD_REF:-HEAD}

die() {
	printf 'FAIL: %s\n' "$*" >&2
	exit 1
}

# A repo without a CHANGELOG.md has no released section to fold into. Reported
# as a skip, never an "ok" — a wrong root directory lands here too.
[ -f "$CHANGELOG" ] || {
	echo "  changelog-unreleased-fold skipped: no $CHANGELOG at $ROOT"
	exit 0
}

command -v git >/dev/null 2>&1 || die "git not available — cannot predict the fold"
git rev-parse --git-dir >/dev/null 2>&1 || die "not a git repository — cannot predict the fold"

git rev-parse --verify --quiet "$BASE_REF^{commit}" >/dev/null ||
	die "base ref '$BASE_REF' does not resolve to a commit.
     Fetch it first, or set CHANGELOG_BASE_REF. An unresolvable base is an
     unanswered question, not a clean tree."
git rev-parse --verify --quiet "$HEAD_REF^{commit}" >/dev/null ||
	die "head ref '$HEAD_REF' does not resolve to a commit."

# The helpers below read from a HERESTRING, never from a pipe, and that is
# load-bearing rather than style. Each one stops at its first answer, so with
# `set -o pipefail` an upstream `printf` in a pipeline is left with unread input,
# takes SIGPIPE, and the whole assignment fails with exit 141 — a script that
# reports nothing and exits on a changelog large enough to fill the pipe buffer.
# Measured 2026-10-31 on `bborbe/claude-supervisor`: three of four probe branches
# died with rc=141 before printing a single line.

# Body of `## <heading>` on stdin, stopping at the next `## ` heading. Used to
# read a tag's OWN section, so the "already shipped" verdict is taken from the
# release the bullet claims rather than from the newest tag's snapshot.
section() { # $1 = heading text without the leading "## "
	awk -v want="$1" '
		$0 == "## " want { inside = 1; next }
		inside && /^## / { exit }
		inside { print }
	'
}

# Which section does $1 sit under, in the changelog supplied on stdin?
#
# The bullet reaches awk through ENVIRON, never through `-v`. `-v` processes
# escape sequences in its value, so a bullet containing a literal `\n` — a
# changelog entry quoting `tr '\n' '\0'` is a real example — arrived as a string
# holding a newline, compared unequal to every line, and the guard reported a
# false MISSING that failed the pull request. Measured 2026-10-31 on
# bborbe/coding#184's review; `scripts/tests/test-changelog-unreleased-fold.sh`
# case 4 holds it.
sits_under() {
	WANT="$1" awk '
		BEGIN { want = ENVIRON["WANT"] }
		/^## / { sec = $0 }
		$0 == want { print sec; exit }
	'
}

# Both sides are read from COMMITS, never from the working tree: the merge that
# is being predicted is a merge of commits, and mixing an uncommitted file into
# it would let the bullets and the merge disagree about what the branch is.
head_changelog=$(git show "$HEAD_REF:$CHANGELOG" 2>/dev/null) ||
	die "'$HEAD_REF' does not carry $CHANGELOG — cannot tell what the branch has pending.
     An unanswered question is not a clean tree."

base_changelog=$(git show "$BASE_REF:$CHANGELOG" 2>/dev/null) ||
	die "'$BASE_REF' does not carry $CHANGELOG — cannot tell what the base has released.
     An unanswered question is not a clean tree."

# Candidates are every bullet HEAD carries that the base does not carry ANYWHERE
# — not only the bullets under a top `## Unreleased`. After a branch merges the
# release cut into itself its `## Unreleased` is gone and the pending bullet sits
# under the released heading; a top-heading scope gate would pass that without
# looking at it (see SCOPE above).
head_bullets=$(grep -E '^- ' <<<"$head_changelog" || true)
new_bullets=$(
	while IFS= read -r bullet; do
		[ -n "$bullet" ] || continue
		# Here-string, not a pipe: `grep -q` exits on the first match, so an
		# upstream `printf` would SIGPIPE and pipefail would report the pipeline
		# as failed even though the bullet WAS found — printing it a second time.
		grep -qxF -- "$bullet" <<<"$base_changelog" || printf '%s\n' "$bullet"
	done <<<"$head_bullets"
)
if [ -z "$new_bullets" ]; then
	echo "  changelog-unreleased-fold ok: the branch adds no bullet the base lacks — nothing a merge could fold"
	exit 0
fi

# Compute the merge the way the forge would, without touching any working tree.
#
# stdout and stderr are captured SEPARATELY, and the tree is read from stdout
# alone: `merge-tree` writes the tree OID first on stdout but its progress lines
# ("Auto-merging …", "CONFLICT …") on stderr, so a combined `2>&1` would let a
# stray stderr line become `head -1` and be mistaken for the tree.
merge_err=$(mktemp)
trap 'rm -f "$merge_err"' EXIT
merge_out=$(git merge-tree --write-tree "$BASE_REF" "$HEAD_REF" 2>"$merge_err") && merge_rc=0 || merge_rc=$?
merged_tree=$(head -1 <<<"$merge_out")
if [ "$merge_rc" -ne 0 ]; then
	printf 'FAIL: merging %s into %s conflicts, so the fold cannot be predicted.\n' "$BASE_REF" "$HEAD_REF" >&2
	printf '      Merge %s into the branch first, then re-run.\n\n' "$BASE_REF" >&2
	# `merge-tree` writes the conflicted-stage entries and its progress lines to
	# stdout, below the tree OID; stderr is normally empty. Print both so the
	# reader sees which path conflicted.
	sed -n '1,20p' "$merge_err" | sed 's/^/      /' >&2
	printf '%s\n' "$merge_out" | sed -n '2,20p' | sed 's/^/      /' >&2
	rm -f "$merge_err"
	exit 1
fi
rm -f "$merge_err"
git cat-file -e "${merged_tree}^{tree}" 2>/dev/null ||
	die "'git merge-tree' returned no usable tree (got '$merged_tree') — the fold cannot be predicted"

merged_changelog=$(git show "$merged_tree:$CHANGELOG" 2>/dev/null) || merged_changelog=""

folded=0
missing=0
shipped=0
while IFS= read -r bullet; do
	[ -n "$bullet" ] || continue
	landed=$(sits_under "$bullet" <<<"$merged_changelog")
	case "$landed" in
	"## Unreleased")
		printf '  pending: %s\n' "$bullet"
		;;
	"")
		missing=$((missing + 1))
		printf 'MISSING: %s\n' "$bullet" >&2
		printf '         absent from the merged changelog — the merge would drop it\n' >&2
		;;
	*)
		# A released heading. The verdict is whether THAT section's own tag
		# already carries the bullet: a bullet the tag's section carries is
		# released work being re-placed by an unfold repair, while a bullet it does
		# not carry is pending work the merge is folding into a release that
		# predates it. The candidate set already excludes every bullet the base
		# carries anywhere, which is what keeps a re-placement from reading as an
		# extra — the 2026-09-25 shape the post-merge guard had to solve.
		ver=${landed#\#\# }
		tag_changelog=$(git show "$ver:$CHANGELOG" 2>/dev/null) || tag_changelog=""
		tag_section=""
		if [ -n "$tag_changelog" ]; then
			tag_section=$(section "$ver" <<<"$tag_changelog" || true)
		fi
		if grep -qxF -- "$bullet" <<<"$tag_section"; then
			shipped=$((shipped + 1))
			printf '  shipped: %s\n' "$bullet"
			printf '           %s already carries it\n' "$ver"
		else
			folded=$((folded + 1))
			printf 'FOLDED: %s\n' "$bullet" >&2
			printf '        would land under: %s\n' "$landed" >&2
			printf '        %s is already released, and this branch was cut before that cut —\n' "$landed" >&2
			printf '        the merge splices the bullet into the released section, which then\n' >&2
			printf '        claims work its tag does not contain.\n' >&2
		fi
		;;
	esac
done <<<"$new_bullets"

if [ "$folded" -gt 0 ]; then
	printf '\nFAIL: %d bullet(s) would fold into a released section when %s is merged.\n' \
		"$folded" "$BASE_REF" >&2
	cat >&2 <<EOF
The bullets above are still pending work: no tag contains them, so they belong
under \`## Unreleased\`, not in a released section. Repair the branch:

  git fetch origin
  git merge $BASE_REF

The merge will put them in the wrong place — that is the fold this check exists
to catch. Restore a \`## Unreleased\` heading above the topmost released heading
and move the bullets into it, then push. Do NOT move them into the released
section: the release predates them, and the post-merge guard would fail master.
EOF
fi

if [ "$missing" -gt 0 ]; then
	printf '\nFAIL: %d bullet(s) would disappear from the merged changelog.\n' "$missing" >&2
	printf 'Reported rather than passed: a dropped entry is released work vanishing silently.\n' >&2
fi

if [ "$folded" -gt 0 ] || [ "$missing" -gt 0 ]; then
	exit 1
fi

if [ "$shipped" -gt 0 ]; then
	echo "  changelog-unreleased-fold ok: $(printf '%s\n' "$new_bullets" | grep -c .) new bullet(s), $shipped already released in its own section after merging $BASE_REF"
else
	echo "  changelog-unreleased-fold ok: $(printf '%s\n' "$new_bullets" | grep -c .) new bullet(s) land under ## Unreleased after merging $BASE_REF"
fi
