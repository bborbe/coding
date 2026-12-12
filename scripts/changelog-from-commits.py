#!/usr/bin/env python3
#
# changelog-from-commits.py — build a release's CHANGELOG section from the
# commit messages since the last tag, so no PR has to edit a shared
# `## Unreleased` line.
#
# The author already writes the commit subject deliberately, at the moment they
# know what changed and why. This script reads those subjects, keeps the ones
# that are changelog entries, and groups them one bullet per (PR, type) so a
# multi-commit PR yields a single entry rather than one per commit.
#
# Filter
#   A commit is an entry when its subject matches
#       ^(feat|fix|perf|revert)(\([^)]*\))?!?:\s+
#   A commit carrying a `Changelog: skip` trailer is dropped even when its
#   type qualifies. Merge commits, other conventional types and
#   non-conventional subjects are outside the population by design.
#
# Grouping
#   One bullet per (PR, type). A PR is a merge commit on the first-parent line;
#   its commits are `M^1..M^2 --no-merges`. Non-merge commits made directly on
#   the branch are their own bucket. Every admitted commit is named by its
#   short hash and subject in exactly one bullet.
#
# Usage
#   scripts/changelog-from-commits.py [--repo DIR] [--last-tag TAG]
#                                     [--format json|markdown]
#
#   --repo DIR       repository to read (default: cwd)
#   --last-tag TAG   range start (default: newest `v*`/bare-semver tag)
#   --format         json (default) or markdown (bullets only)
#
# Exit codes
#   0  — output emitted (even when there are no entries)
#   1  — not a git repository, or the range cannot be read
#
# Stdlib only; Python 3.

import argparse
import json
import re
import subprocess
import sys

ENTRY_TYPES = ("feat", "fix", "perf", "revert")

# Conventional subject: type, optional (scope), optional breaking `!`, then `: `.
SUBJECT_RE = re.compile(
    r"^(feat|fix|perf|revert)(\([^)]*\))?(!)?:\s+(.*)$"
)

# Field separator for `git log --format` (unit separator, never in a subject).
SEP = "\x1f"


def run_git(repo, args, check=True):
    proc = subprocess.run(
        ["git", "-C", repo] + args,
        capture_output=True,
        text=True,
    )
    if check and proc.returncode != 0:
        raise RuntimeError(
            "git %s failed: %s" % (" ".join(args), proc.stderr.strip())
        )
    return proc.stdout


def last_tag(repo):
    for pattern in ("v[0-9]*", "[0-9]*"):
        out = run_git(
            repo,
            ["describe", "--tags", "--abbrev=0", "--match", pattern],
            check=False,
        ).strip()
        if out:
            return out
    return None


def commit_meta(repo, rev_range):
    """Return {sha: {"hash","subject","skip"}} for every non-merge commit."""
    fmt = SEP.join(["%H", "%h", "%s", "%(trailers:key=Changelog,valueonly)"])
    out = run_git(repo, ["log", "--no-merges", "--format=" + fmt, rev_range])
    meta = {}
    for line in out.splitlines():
        if not line:
            continue
        parts = line.split(SEP)
        if len(parts) < 4:
            continue
        sha, short, subject, trailer = parts[0], parts[1], parts[2], parts[3]
        skip = any(
            t.strip().lower() == "skip"
            for t in trailer.replace(",", "\n").splitlines()
            if t.strip()
        )
        meta[sha] = {"hash": short, "subject": subject, "skip": skip}
    return meta


def buckets(repo, rev_range, meta):
    """Return [(bucket_label, [sha, ...]), ...] newest bucket first.

    Each merge commit on the first-parent line is one PR; its commits are
    `M^1..M^2 --no-merges`. Non-merge commits directly on the first-parent
    line are their own single-commit bucket.
    """
    merges = [
        ln
        for ln in run_git(
            repo, ["log", "--first-parent", "--merges", "--format=%H", rev_range]
        ).splitlines()
        if ln
    ]
    result = []
    covered = set()
    for merge in merges:
        shas = [
            s
            for s in run_git(
                repo, ["rev-list", "--no-merges", merge + "^1.." + merge + "^2"]
            ).splitlines()
            if s
        ]
        result.append((merge, shas))
        covered.update(shas)
    direct = [
        s
        for s in run_git(
            repo, ["rev-list", "--first-parent", "--no-merges", rev_range]
        ).splitlines()
        if s
    ]
    for sha in direct:
        result.append((sha, [sha]))
        covered.add(sha)
    # Defensive: never lose a commit the two walks missed.
    for sha in meta:
        if sha not in covered:
            result.append((sha, [sha]))
    return result


def classify(subject, skip):
    """Return (type, breaking) when the subject is an entry, else None."""
    if skip:
        return None
    m = SUBJECT_RE.match(subject)
    if not m:
        return None
    return m.group(1), bool(m.group(3))


def generate(repo, tag):
    rev_range = (tag + "..HEAD") if tag else "HEAD"
    meta = commit_meta(repo, rev_range)

    entries = []
    commits = []
    dropped = []  # non-conventional, non-merge commits — surfaced, never lost
    bump = "none"
    seen_major = False
    seen_minor = False

    for _label, shas in buckets(repo, rev_range, meta):
        admitted = []
        for sha in shas:
            info = meta.get(sha)
            if info is None:
                continue
            cls = classify(info["subject"], info["skip"])
            if cls is None:
                dropped.append({"hash": info["hash"], "subject": info["subject"]})
                continue
            admitted.append(
                {
                    "hash": info["hash"],
                    "subject": info["subject"],
                    "type": cls[0],
                    "breaking": cls[1],
                }
            )
        if not admitted:
            continue
        # Group this bucket by type; oldest-first inside the PR.
        by_type = {}
        for c in reversed(admitted):
            by_type.setdefault(c["type"], []).append(c)
        for entry_type in [t for t in ENTRY_TYPES if t in by_type]:
            group = by_type[entry_type]
            names = ", ".join("%s %s" % (c["hash"], c["subject"]) for c in group)
            entries.append("- **%s** — %s" % (entry_type, names))
            for c in group:
                commits.append(
                    {
                        "hash": c["hash"],
                        "subject": c["subject"],
                        "type": c["type"],
                        "breaking": c["breaking"],
                    }
                )
                if c["breaking"]:
                    seen_major = True
                if c["type"] == "feat":
                    seen_minor = True

    if seen_major:
        bump = "major"
    elif seen_minor:
        bump = "minor"
    elif entries:
        bump = "patch"

    return {
        "last_tag": tag,
        "range": rev_range,
        "bump": bump,
        "entries": entries,
        "commits": commits,
        "dropped": dropped,
        "count": len(entries),
    }


def main(argv):
    ap = argparse.ArgumentParser(description="Generate a changelog section from commit messages.")
    ap.add_argument("--repo", default=".")
    ap.add_argument("--last-tag", default=None)
    ap.add_argument("--format", choices=("json", "markdown"), default="json")
    args = ap.parse_args(argv)

    try:
        if run_git(args.repo, ["rev-parse", "--is-inside-work-tree"]).strip() != "true":
            print("not a git repository: %s" % args.repo, file=sys.stderr)
            return 1
        tag = args.last_tag if args.last_tag is not None else last_tag(args.repo)
        # A caller may pass the `v0.0.0` fallback for a repo with no tags; an
        # unresolvable range start is treated as "no tag" so the whole history
        # is read rather than the run failing.
        if tag is not None:
            probe = subprocess.run(
                ["git", "-C", args.repo, "rev-parse", "--verify", "-q", tag + "^{commit}"],
                capture_output=True,
            )
            if probe.returncode != 0:
                tag = None
        result = generate(args.repo, tag)
    except RuntimeError as exc:
        print(str(exc), file=sys.stderr)
        return 1

    if args.format == "markdown":
        for entry in result["entries"]:
            print(entry)
    else:
        json.dump(result, sys.stdout, indent=2, sort_keys=True)
        sys.stdout.write("\n")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
