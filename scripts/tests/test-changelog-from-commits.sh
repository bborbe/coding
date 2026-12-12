#!/usr/bin/env bash
# test-changelog-from-commits.sh — fixture tests for
# scripts/changelog-from-commits.py.
#
# Each case builds its own throwaway repository (no network, no tags on the
# real repo), so the tests pin the contract rather than the host's history:
#
#   1. a multi-commit PR of one type yields ONE bullet naming every commit
#      (grouping — the entry count is strictly below the commit count);
#   2. a `chore:` commit and a non-conventional commit are dropped (filter);
#   3. a `fix:` commit carrying `Changelog: skip` is dropped (escape hatch);
#   4. the range starts at the last tag (a pre-tag commit never appears).

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
GEN="$ROOT/scripts/changelog-from-commits.py"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

git_init() {
  git -C "$1" init -q
  git -C "$1" config user.email test@example.com
  git -C "$1" config user.name Test
}

fail() { echo "FAIL: $*" >&2; exit 1; }

# ---------------------------------------------------------------------------
# Case 1-3: grouping, filter, skip.
# ---------------------------------------------------------------------------
R1="$TMP/r1"
mkdir -p "$R1"
git_init "$R1"
echo "base" > "$R1/a.txt"
git -C "$R1" add a.txt
git -C "$R1" commit -qm "chore: initial"
git -C "$R1" tag v1.0.0

git -C "$R1" checkout -q -b feat/x
echo 1 >> "$R1/a.txt"; git -C "$R1" commit -qam "fix: one"
echo 2 >> "$R1/a.txt"; git -C "$R1" commit -qam "fix: two"
echo 3 >> "$R1/a.txt"; git -C "$R1" commit -qam "fix: three"
echo 4 >> "$R1/a.txt"; git -C "$R1" commit -qam "feat: four"
echo 5 >> "$R1/a.txt"; git -C "$R1" commit -qam "chore: five"
git -C "$R1" checkout -q master
git -C "$R1" merge -q --no-ff feat/x -m "Merge pull request #1"

# A direct commit carrying the skip trailer.
echo 6 >> "$R1/a.txt"; git -C "$R1" add a.txt
git -C "$R1" commit -qm "fix: six" -m "Changelog: skip"

OUT="$(python3 "$GEN" --repo "$R1" --format json)"

python3 - "$OUT" <<'PY' || fail "case 1-3 assertions"
import json, sys
d = json.loads(sys.argv[1])
text = "\n".join(d["entries"])
# Grouping: three fix commits collapse to one bullet; one feat is its own.
assert d["count"] == 2, "expected 2 entries (one fix group + one feat), got %r" % d["count"]
assert "fix: one" in text and "fix: two" in text and "fix: three" in text, \
    "every admitted fix commit must be named: %s" % text
assert "feat: four" in text, "feat commit must be named: %s" % text
# Filter: chore and non-conventional are dropped.
assert "chore: five" not in text, "chore must not be an entry: %s" % text
# Escape hatch: a skip-trailer commit is absent.
assert "fix: six" not in text, "Changelog: skip commit must be absent: %s" % text
# The skip commit must appear in the dropped list, not silently vanish.
dropped = "\n".join(x["subject"] for x in d["dropped"])
assert "fix: six" in dropped, "skip commit should be reported dropped: %s" % dropped
assert d["bump"] == "minor", "a feat present → minor bump, got %r" % d["bump"]
PY

# ---------------------------------------------------------------------------
# Case 4: the range starts at the last tag.
# ---------------------------------------------------------------------------
R2="$TMP/r2"
mkdir -p "$R2"
git_init "$R2"
echo "a" > "$R2/a.txt"; git -C "$R2" add a.txt
git -C "$R2" commit -qm "feat: before the tag"
git -C "$R2" tag v2.0.0
echo "b" >> "$R2/a.txt"; git -C "$R2" commit -qam "fix: after the tag"

OUT2="$(python3 "$GEN" --repo "$R2" --format json)"
python3 - "$OUT2" <<'PY' || fail "case 4 assertions"
import json, sys
d = json.loads(sys.argv[1])
text = "\n".join(d["entries"])
assert "fix: after the tag" in text, "post-tag commit must appear: %s" % text
assert "feat: before the tag" not in text, "pre-tag commit must be out of range: %s" % text
assert d["last_tag"] == "v2.0.0", "range must start at the last tag, got %r" % d["last_tag"]
assert d["bump"] == "patch", "only a fix present → patch, got %r" % d["bump"]
PY

# ---------------------------------------------------------------------------
# Case 5: no tag — the whole history is read, no crash.
# ---------------------------------------------------------------------------
R3="$TMP/r3"
mkdir -p "$R3"
git_init "$R3"
echo "a" > "$R3/a.txt"; git -C "$R3" add a.txt
git -C "$R3" commit -qm "feat: the only commit"

OUT3="$(python3 "$GEN" --repo "$R3" --format json)"
python3 - "$OUT3" <<'PY' || fail "case 5 assertions"
import json, sys
d = json.loads(sys.argv[1])
text = "\n".join(d["entries"])
assert "feat: the only commit" in text, "no-tag repo must still read its history: %s" % text
assert d["last_tag"] is None, "no tag → last_tag must be null, got %r" % d["last_tag"]
PY

echo "test-changelog-from-commits: PASS"
