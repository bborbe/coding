---
description: Release a git repo — cwd, a directory path, or `owner/repo` / GitHub URL (clone to tmp). Build the version section from the commits since the last tag, classify the bump from them, bump Claude Code plugin manifests, gate on `make check-versions`, commit, tag, push. PR + auto-merge fallback for branch-protected repos.
argument-hint: "[target] [--dry-run]"
allowed-tools:
  - Bash(git clone:*)
  - Bash(git status:*)
  - Bash(git rev-parse:*)
  - Bash(git symbolic-ref:*)
  - Bash(git log:*)
  - Bash(git diff:*)
  - Bash(git fetch:*)
  - Bash(git pull:*)
  - Bash(git describe:*)
  - Bash(git tag:*)
  - Bash(git add:*)
  - Bash(git commit:*)
  - Bash(git push:*)
  - Bash(git checkout:*)
  - Bash(grep:*)
  - Bash(awk:*)
  - Bash(cat:*)
  - Bash(head:*)
  - Bash(mkdir -p /tmp/github-release:*)
  - Bash(mktemp:*)
  - Bash(mv CHANGELOG.md.new CHANGELOG.md)
  - Bash(rm -rf /tmp/github-release/tmp.*:*)
  - Bash(gh pr create:*)
  - Bash(gh pr view:*)
  - Bash(gh pr merge:*)
  - Bash(gh api:*)
  - Bash(make check-versions:*)
  - Bash(python3:*)
  - Read
  - Edit
  - AskUserQuestion
  - Task
---

Direct release command. Target = cwd, a local directory, or a remote repo (`owner/repo` or GitHub URL, cloned to tmp). No task file, no vault interaction — pure git + Claude bump classification, with a confirm step before any write.

Same release logic as the maintainer agent's `planning` + `execution` phases (`agent/github-releaser`), just operator-triggered on the current repo instead of vault-task-driven. Sibling tooling (a vault-task-driven release pipeline and a fleet scanner that emits release tasks) lives outside this plugin.

## When to use which

| Command | Trigger | State |
|---|---|---|
| `/coding:github-release [target]` | "release a repo NOW" — cwd, a worktree path, or a remote `owner/repo` | none — direct |
| `/github-release-task-agent <task>` | Task already emitted by watcher; release per-task with phase tracking | vault task file |
| `/github-release-repo-watcher [owner]` | Scan fleet, emit tasks for repos with `## Unreleased` | emits tasks |

## Arguments

- **`target`** (optional, positional) — *where* to release. Forms:
  - omitted → use cwd
  - directory path (starts with `/`, `~`, `./`, `../`, or exists as a dir) → `cd` into it, release in place
  - `owner/repo` (no slash before the slash, no scheme) → clone `git@github.com:owner/repo.git` to a tmp dir
  - `https://github.com/owner/repo[.git]` → same clone-to-tmp
- **`--dry-run`** — print the plan; no git writes, no remote calls (except read-only `gh api`), no commit, no tag, no push

Bump is always auto-classified from the commits since the last tag. No flag overrides — the major-bump confirm step (#6) gives you the downgrade choice when Claude over-classifies.

Examples:

```
/coding:github-release                                           # cwd
/coding:github-release /path/to/local/repo                       # dir
/coding:github-release bborbe/maintainer                         # owner/repo
/coding:github-release https://github.com/bborbe/maintainer      # URL
/coding:github-release bborbe/maintainer --dry-run               # preview
```

## Workflow

### 0. Resolve target

```bash
# Helpers used throughout the workflow:
die() { echo "ERROR: $*" >&2; exit 1; }
# The manifest-bump helper ships with this plugin. Resolved once so steps 1b and 8 agree.
RELEASE_HELPER="${CLAUDE_PLUGIN_ROOT:-$HOME/.claude/plugins/marketplaces/coding}/scripts/bump-plugin-manifests.py"
default_branch() {
  local b
  b=$(git symbolic-ref --quiet refs/remotes/origin/HEAD 2>/dev/null | sed 's|refs/remotes/origin/||')
  if [ -z "$b" ]; then git show-ref --verify --quiet refs/remotes/origin/master && b=master; fi
  if [ -z "$b" ]; then git show-ref --verify --quiet refs/remotes/origin/main   && b=main;   fi
  [ -n "$b" ] || die "cannot determine default branch (origin/HEAD unset, no master/main)"
  echo "$b"
}
owner_repo() {
  # Parse owner/repo from origin URL. Supports git@github.com:owner/repo(.git)? and https://github.com/owner/repo(.git)?.
  # Uses shell parameter expansion only — portable across bash/zsh, no sed regex flavor issues.
  local url=$(git remote get-url origin 2>/dev/null) || die "no origin remote"
  local stripped="${url#*github.com[:/]}"   # strip everything up to and including 'github.com:' or 'github.com/'
  stripped="${stripped%.git}"                # drop trailing .git if present
  [[ "$stripped" == */* && "$stripped" != */*/* ]] || die "cannot parse owner/repo from origin: $url"
  printf '%s' "$stripped"
}

# Auto-cleanup of tmp clones on any exit path (success, error, Ctrl-C):
clone_path=""
trap '[ -n "$clone_path" ] && rm -rf "$clone_path"' EXIT

target="$1"   # may be empty

case "$target" in
  "")
    workdir="$PWD"; clone_path=""
    ;;
  /*|~*|./*|../*)
    workdir="${target/#\~/$HOME}"
    [ -d "$workdir" ] || die "directory does not exist: $workdir"
    clone_path=""
    ;;
  https://github.com/*|git@github.com:*)
    # URL form
    mkdir -p /tmp/github-release
    tmp=$(mktemp -d /tmp/github-release/tmp.XXXXXX)
    clone_url="$target"; clone_path="$tmp"
    git clone --quiet "$clone_url" "$tmp" || die "clone failed: $clone_url"
    workdir="$tmp"
    ;;
  */*)
    # owner/repo form (one slash, no scheme, no leading dot/slash/tilde)
    case "$target" in
      */*/*)   die "ambiguous target: $target" ;;
      *[:@]*)  die "invalid owner/repo target: $target (contains : or @ — refusing to construct git URL with embedded host)" ;;
    esac
    mkdir -p /tmp/github-release
    tmp=$(mktemp -d /tmp/github-release/tmp.XXXXXX)
    clone_url="git@github.com:${target}.git"; clone_path="$tmp"
    git clone --quiet "$clone_url" "$tmp" || die "clone failed: $clone_url"
    workdir="$tmp"
    ;;
  *)
    # Could be a relative dir without ./ prefix
    if [ -d "$target" ]; then
      workdir="$target"; clone_path=""
    else
      die "unrecognized target: $target (use cwd, a directory path, owner/repo, or a GitHub URL)"
    fi
    ;;
esac

cd "$workdir"
```

Cleanup happens automatically via the `trap '[ -n "$clone_path" ] && rm -rf "$clone_path"' EXIT` set above — runs on success, error, `die`, and Ctrl-C. No additional cleanup needed at exit paths.

For cloned targets, dirty-tree / non-default-branch checks are trivially satisfied — fresh clone, on default branch. They run anyway for uniform code path.

### 1. Preflight (repo state)

```bash
git rev-parse --is-inside-work-tree   # must be a git repo
git symbolic-ref --short HEAD          # current branch
git status --porcelain                 # must be clean (no uncommitted changes)
```

Fail-fast errors:
- Not a git repo → `not a git repository: $workdir`
- Dirty tree → `working tree not clean; commit or stash first` (skip for cloned targets — fresh clones are clean by construction)
- Not on default branch → `not on default branch (HEAD is X, default is master/main)`. Detect default via `git symbolic-ref refs/remotes/origin/HEAD` or fall back to `master` then `main`.
- No `CHANGELOG.md` → `no CHANGELOG.md in repo root`

For non-cloned targets: `git fetch && git pull --ff-only` to sync with remote. Abort on non-ff (`local diverged from origin; rebase first`). For cloned targets: clone is already at remote HEAD, skip.

### 1b. Repo release contract

What else this repo's release must touch beyond `CHANGELOG.md`. Read-only — this step writes nothing, so `--dry-run` stays a pure read.

```bash
# Claude Code plugin manifests at the repo root, one path per line (empty on a non-plugin repo).
MANIFESTS=$(python3 "$RELEASE_HELPER" --paths) || die "manifest detection failed"

# The repo's own version-alignment gate, when it has one.
if grep -qE '^check-versions:' Makefile 2>/dev/null; then CHECK_VERSIONS=1; else CHECK_VERSIONS=0; fi

# The repo's own release doc, when it has one. The version-alignment heading is
# read out of the file and quoted verbatim in the plan — never hardcoded, since
# every repo words its own heading.
RELEASING_DOC=$(ls docs/releasing*.md 2>/dev/null | head -1)
VERSION_SECTION=""
if [ -n "$RELEASING_DOC" ]; then
  VERSION_SECTION=$(grep -m1 -E '^#{1,3} .*[Vv]ersion [Aa]lignment' "$RELEASING_DOC" 2>/dev/null || true)
fi
```

Carry three facts into the rest of the run:

| Fact | Meaning | Effect |
|---|---|---|
| `MANIFESTS` | repo-relative manifest paths, one per line (empty when none) | steps 6, 8, 12 — a non-plugin repo takes the byte-identical pre-existing path |
| `CHECK_VERSIONS` | Makefile has a `check-versions` target | step 8b |
| `VERSION_SECTION` | the version-alignment heading as read from `docs/releasing*.md` | step 6 plan output |

`MANIFESTS` holds one repo-relative path per line (`.claude-plugin/plugin.json`, `.claude-plugin/marketplace.json`); on a repo with neither it is empty and the release commit stays `CHANGELOG.md`-only. `python3 "$RELEASE_HELPER" --plan` renders the same detection as the human-facing plan line used in step 6.

### 2. Changelog source — generated from commits, or a hand-written opt-out

The version section is **generated from the commits since the last tag** (step 4). No PR edits a shared `## Unreleased` line, so a repo with no `## Unreleased` heading is the normal, expected state — nothing to check here.

A repo that still wants a hand-written section opts out by declaring `changelog: hand-written` in `.maintainer.yaml`, or a `<!-- changelog: hand-written -->` marker on the first line of `CHANGELOG.md`. Only an opt-out repo takes the old `## Unreleased` path, and only then do these two preconditions apply:

**P1 (opt-out only). `## Unreleased` MUST be the first `## ` heading.**

```bash
first=$(grep -nE '^## ' CHANGELOG.md | head -1)
echo "$first" | grep -q ': *## Unreleased$' || die "Unreleased is not the first ## section (found: $first). Move ## Unreleased above all release headings."
```

**P2 (opt-out only). `## Unreleased` MUST have ≥1 `- ` bullet.**

```bash
bullets=$(awk '/^## Unreleased$/{flag=1;next}/^## /{flag=0}flag' CHANGELOG.md | grep -c '^- ')
[ "$bullets" -gt 0 ] || die "## Unreleased has no bullet entries; nothing to release."
```

Detect the mode once and carry it as `HAND_WRITTEN`. An explicit `changelog: from-commits` marker forces generation (a repo migrating off `## Unreleased` may still carry a lingering heading). Otherwise a repo is hand-written when it declares the `hand-written` marker **or** still carries a literal `## Unreleased` heading — that heading is the migration signal, and until a repo drops it the old path promotes its bullets rather than leaving them dangling:

```bash
HAND_WRITTEN=0
if grep -qE '^[[:space:]]*changelog:[[:space:]]*from-commits' .maintainer.yaml 2>/dev/null; then
  HAND_WRITTEN=0   # explicit opt-in: always generate from commits
elif grep -qE '^[[:space:]]*changelog:[[:space:]]*hand-written' .maintainer.yaml 2>/dev/null \
   || head -1 CHANGELOG.md | grep -q 'changelog: hand-written' \
   || grep -qE '^## Unreleased[[:space:]]*$' CHANGELOG.md; then
  HAND_WRITTEN=1
fi
```

### 3. Detect current version + header style

```bash
# Latest tag (matches v-prefixed or bare semver)
current=$(git describe --tags --abbrev=0 --match 'v[0-9]*' 2>/dev/null \
  || git describe --tags --abbrev=0 --match '[0-9]*' 2>/dev/null \
  || echo "v0.0.0")

# Infer header prefix style from first historic release heading
sample=$(grep -E '^## [v0-9]' CHANGELOG.md | grep -v '^## Unreleased$' | head -1)
case "$sample" in
  '## v'*) prefix="v" ;;
  '## '[0-9]*) prefix="" ;;
  *) prefix="v" ;;   # first release defaults v-prefixed
esac
```

### 4. Build the version section from commits since the last tag

For every repo except a hand-written opt-out (`HAND_WRITTEN=1`), the section is generated from the commit messages in `<last-tag>..HEAD`:

```bash
gen="${CLAUDE_PLUGIN_ROOT:-$HOME/.claude/plugins/marketplaces/coding}/scripts/changelog-from-commits.py"
GEN_JSON=$(python3 "$gen" --last-tag "$current" --format json) || die "changelog generator failed"
```

The generator keeps only `feat` / `fix` / `perf` / `revert` subjects, drops any commit carrying a `Changelog: skip` trailer, and groups one bullet per (PR, type) — a PR with three `fix:` commits yields one bullet naming all three. Parse its JSON:

- `bump` → drives Step 5 (version arithmetic) and Step 6 (plan + confirm)
- `entries` → the grouped bullets, written under the new `## vX.Y.Z` heading at Step 8
- `dropped` → non-conventional commits in range; show them in the Step 6 plan so an author sees which subjects produced no entry
- `count` → number of entries; `count == 0` means nothing to release → abort

⚠️ A commit whose subject is not `feat` / `fix` / `perf` / `revert` produces **no** changelog entry. That is the contract, not a bug: the commit message is the changelog source, so the author writes it in their own words at commit time. `dropped` is printed so a lost entry is visible before the cut, never silently.

**Hand-written opt-out (`HAND_WRITTEN=1`).** Keep the old path: invoke `release-changelog-assistant` and use its `unreleased_body` / `rewritten_unreleased` exactly as before. Only these repos still consume `## Unreleased`.

```
Task(
  subagent_type="coding:release-changelog-assistant",
  prompt="""
    current_version: $current
    majorBumpAllowed: true
    rewriteChangelogEntries: true
  """
)
```

Parse the returned JSON. Check for `error` field first; abort with the error message if present. Otherwise `bump` drives Step 5, `unreleased_body` is the verbatim text Step 8 replaces, `rewritten_unreleased` (when non-empty) is the replacement body, and `reasoning` is shown in the Step 6 plan.

**Pre-1.0 cap (always-on)** still applies inside the agent — `current_version` starting with `0.` or `v0.` never returns `bump: major` even with `majorBumpAllowed=true`. The agent will downgrade to `minor` with a `pre-1.0` mention in `reasoning`.

Edge case: `current = v0.0.0` (no prior tag) → next is `v0.1.0` regardless of bump.

### 5. Compute next version + header

```bash
# Strip 'v' prefix from current for arithmetic
cur_n="${current#v}"
# Strip pre-release suffix (e.g. 'v0.69.0-rc1' → '0.69.0') so read doesn't choke on '-rc1'.
# The agent's input contract accepts pre-release tags; release-time arithmetic operates on the base version.
cur_n="${cur_n%%-*}"
IFS=. read -r MAJ MIN PAT <<< "$cur_n"

case "$bump" in
  major) MAJ=$((MAJ+1)); MIN=0; PAT=0 ;;
  minor) MIN=$((MIN+1)); PAT=0 ;;
  patch) PAT=$((PAT+1)) ;;
esac

next="${prefix}${MAJ}.${MIN}.${PAT}"
header="## ${next}"
```

### 6. Show plan + confirm

Always print the plan first:

```
Release plan for <owner>/<repo>:
  current: v1.2.6
  next:    v1.2.7  (patch)
  reason:  only fix/perf commits since v1.2.6
  header:  ## v1.2.7
  files:   CHANGELOG.md
           .claude-plugin/plugin.json
           .claude-plugin/marketplace.json
  gate:    make check-versions (after the commit, before push)
  doc:     docs/releasing-coding.md — "## 🚨 Version alignment — locked at release time only"
  entries (2, generated from commits v1.2.6..HEAD):
    - **fix** — a1b2c3d fix: budget the tag so JOB_NAME keeps its tail
    - **feat** — e4f5g6h feat: print the build sha at startup, h7i8j9k feat: add the shared bundle
  dropped (1, no changelog entry):
    - 9z8y7x chore: rebuild the index
```

The `files:`, `gate:` and `doc:` lines come from step 1b:

- `files:` lists `CHANGELOG.md` plus every path in `MANIFESTS` (a non-plugin repo shows `CHANGELOG.md` alone).
- `gate:` appears only when `CHECK_VERSIONS=1`.
- `doc:` appears only when `VERSION_SECTION` is non-empty, and quotes the heading **as read from the file** — never a literal from this command. When `docs/releasing*.md` exists but carries no version-alignment heading, print `doc:     <path> — no version-alignment section found` instead, so the absence is visible rather than silent.

The `entries:` list is `GEN_JSON.entries` verbatim (grouped bullets), and `dropped:` lists `GEN_JSON.dropped` so a non-conventional subject is visible before the cut. On the hand-written opt-out path, print the `## Unreleased` bullets instead, as before.

If `--dry-run` → exit here. **No confirm, no writes.**

Otherwise the confirm depends on the proposed bump:

**Patch / Minor** — single y/n via `AskUserQuestion`:
- "Release v1.2.7?" → `Proceed` / `Cancel` (Recommended: Proceed)

**Major** — operator usually disagrees with Claude's "major" call. Force an explicit choice via `AskUserQuestion` with four options:
- `Confirm major (v2.0.0)` — proceed as classified
- `Downgrade to minor (v1.3.0)` (Recommended) — recompute next as minor, proceed
- `Downgrade to patch (v1.2.7)` — recompute next as patch, proceed
- `Cancel` — exit

On downgrade: recompute `next` (#5) with the chosen bump, re-print one-line "→ now releasing v1.3.0 (minor, operator override)", then proceed straight to step 7 (no second confirm).

On `Cancel` → exit, no writes.

### 7. Tag collision check

```bash
git rev-parse "$next" >/dev/null 2>&1 && die "tag $next already exists locally — pull or delete"
OR=$(owner_repo)
gh api "repos/${OR}/git/refs/tags/$next" --silent 2>/dev/null && die "tag $next already exists on remote"
```

### 8. Write the version section (+ rewritten bullets) + commit

**Generated path (default).** Insert a new `## vX.Y.Z` section carrying the generated entries immediately above the highest existing `## ` heading, leaving the preamble and every released section untouched. `GEN_ENTRIES` is `GEN_JSON.entries` joined by newlines:

```bash
GEN_ENTRIES=$(printf '%s\n' "$GEN_JSON" | python3 -c 'import json,sys; print("\n".join(json.load(sys.stdin)["entries"]))')
first=$(grep -nE '^## ' CHANGELOG.md | head -1 | cut -d: -f1)
if [ -n "$first" ]; then
  { head -n "$((first - 1))" CHANGELOG.md
    printf '## %s\n\n%s\n\n' "$next" "$GEN_ENTRIES"
    tail -n +"$first" CHANGELOG.md
  } > CHANGELOG.md.new
else
  { cat CHANGELOG.md
    printf '\n## %s\n\n%s\n' "$next" "$GEN_ENTRIES"
  } > CHANGELOG.md.new
fi
mv CHANGELOG.md.new CHANGELOG.md
```

A repo that still carries a `## Unreleased` heading is not special: the new section is inserted above it, and the heading is left as a legacy section (it never gains a release). Remove it in a follow-up if it is empty.

**Hand-written opt-out path (`HAND_WRITTEN=1`).** If the agent returned a non-empty `rewritten_unreleased`, use the Edit tool to atomically replace the Unreleased block (`unreleased_body` from Step 4 is the verbatim text — pass it as `old_string`):

```
Edit(CHANGELOG.md):
  old_string: "## Unreleased\n${unreleased_body}"
  new_string: "## ${next}\n${rewritten_unreleased}"
```

Otherwise (passthrough — agent returned empty `rewritten_unreleased`), header-only rewrite via awk:

```bash
awk -v n="$next" 'BEGIN{r=0} /^## Unreleased$/ && r==0 {print "## "n; r=1; next} {print}' CHANGELOG.md > CHANGELOG.md.new && mv CHANGELOG.md.new CHANGELOG.md
```

Then bump the manifests and commit everything the release owns:

```bash
# Bump the detected manifests in the same commit. A no-op on a non-plugin repo,
# and on a plugin repo whose manifests already carry the target version.
if [ -n "$MANIFESTS" ]; then
  python3 "$RELEASE_HELPER" --apply "${next#v}" || die "manifest bump failed"
fi

git add CHANGELOG.md
while IFS= read -r manifest; do
  if [ -n "$manifest" ]; then git add "$manifest"; fi
done <<< "$MANIFESTS"
git commit -m "release ${next}"
COMMIT_SHA=$(git rev-parse HEAD)
```

The helper is byte-preserving — it rewrites only the located version values, so the commit's diff is one line per version field. `${next#v}` strips the header's `v` prefix; manifest values never carry it. A manifest already holding the target version is reported `unchanged` and produces no diff; `git add` on it stages nothing, which is correct rather than an error.

### 8b. Version-alignment gate

Runs after the release commit and before any push. The repo's own `check-versions` compares the CHANGELOG's new top heading against the manifest versions, so a bump that missed a field fails here instead of shipping a tag that disagrees with its own manifests.

```bash
if [ "$CHECK_VERSIONS" = "1" ]; then
  make check-versions || {
    echo "ERROR: make check-versions failed — nothing pushed, no tag created." >&2
    echo "The release commit is local and unpushed at ${COMMIT_SHA}." >&2
    echo "Fix the reported mismatch, then discard the release commit and re-run:" >&2
    echo "  git reset --hard HEAD~1" >&2
    exit 1
  }
fi
```

No `check-versions` target → skip silently: the manifest bump from step 8 is the only alignment step such a repo has.

`--dry-run` never reaches this step — it exits at step 6.

### 9. Try direct push

```bash
git push origin "$(default_branch)"   # branch name, NOT HEAD:<branch> — the wt-feat pre-push hook rejects that refspec even when HEAD is the default branch
```

- Success → step 10 (tag + push)
- Branch-protection error (`GH006`, `Required status check`, `required pull request reviews`) → step 11 (PR fallback)
- **PreToolUse hook denial** (`ask-git-push-gate.sh`, *"the gate evaluates the command, not the conversation"*) → **step 11 (PR fallback)**, never a raw operator push. A handover push bypasses the protection the hook was enforcing, and prints `Bypassed rule violations` only *after* it has already landed on the branch. Measured 2026-10-29: a hook-denied `git push origin master` was handed to the operator as a `you run:` line, and master took a commit with no PR and none of its three required checks.
- Other error → fail, leave commit on local branch for operator to inspect

### 10. Tag + push tag

```bash
git tag "$next"
git push origin "$next"
```

Final report → step 12.

### 11. PR fallback (branch-protected)

```bash
branch="release/${next}"
git checkout -b "$branch"
git push -u origin "$branch"
gh pr create --base "$(default_branch)" --head "$branch" \
  --title "release ${next}" \
  --body "Auto-release via /coding:github-release. Bump: ${bump}. Reasoning: ${reasoning}."
gh pr merge --auto --merge --delete-branch   # never --squash: bborbe repos set allow_squash_merge=false
```

Polling loop (up to 5 min, 10s interval):

```bash
pr_num=$(gh pr view "$branch" --json number --jq '.number')
for _ in $(seq 1 30); do
  sleep 10
  merged_sha=$(gh pr view "$pr_num" --json state,mergeCommit --jq 'select(.state=="MERGED") | .mergeCommit.oid')
  [ -n "$merged_sha" ] && break
done
if [ -n "$merged_sha" ]; then
  git checkout "$(default_branch)" && git pull && git tag "$next" "$merged_sha" && git push origin "$next"
else
  echo "PR open, merge pending: https://github.com/$(owner_repo)/pull/$pr_num"
  echo "Re-run /coding:github-release after merge — Steps 1-8 will detect the released CHANGELOG and exit cleanly; only Step 10 (tag at merge SHA) needs to fire."
  exit 0
fi
```

### 12. Report

```
✓ Released <owner>/<repo> v1.2.7 (patch)
  commit:  abc1234 release v1.2.7
  tag:     https://github.com/<owner>/<repo>/releases/tag/v1.2.7
  files:   CHANGELOG.md, .claude-plugin/plugin.json, .claude-plugin/marketplace.json
  gate:    make check-versions passed
  path:    direct-push | pr-merge
  pr:      <url>           # if pr-merge
```

`files:` lists what the release commit actually touched; `gate:` is omitted when the repo has no `check-versions` target.

## Constraints

- **Target resolution before any work** — resolve `target` arg first; reject ambiguous forms early.
- **Default branch only** — refuse if HEAD is a feature branch. Releases happen on master/main.
- **Clean tree required** — no uncommitted changes for cwd / dir targets (cloned targets are clean by construction).
- **Confirm before write** — `AskUserQuestion` y/n on the plan unless `--dry-run`.
- **Dry-run safety** — zero git mutations, zero remote writes (read-only `gh api` GETs + `git clone` for URL targets are OK; cleanup still runs).
- **Cleanup clones** — every exit path `rm -rf` the tmp clone dir under `/tmp/github-release/`. Don't leak `$(mktemp -d ...)`.
- **Idempotency** — re-running after a successful release: tag collision check catches it; exit with `already released`.
- **Manifests ride in the release commit** — never a separate follow-up commit. A manifest bumped after the tag ships is the exact failure this command exists to prevent.
- **`check-versions` gates the push** — when the repo defines it, a non-zero exit aborts before any push and before any tag. Nothing is pushed, nothing is tagged.
- **A no-op manifest bump is not an error** — a manifest already at the target version is reported `unchanged` and produces no diff.
- **The alignment heading is read, never hardcoded** — `VERSION_SECTION` comes out of the repo's own `docs/releasing*.md`, so two repos with different headings each print their own.
- **No `--force`, no `--no-verify`** — respect hooks and branch protection. PR fallback handles protection cleanly.
- **No Claude attribution** in commit message or PR body.
- **No vault interaction** — this command is a pure local tool; the task-file machinery lives in `/github-release-task-agent`.

## Difference vs `/github-release-task-agent`

| Aspect | `/coding:github-release [target]` | `/github-release-task-agent <task>` |
|---|---|---|
| Input | cwd / dir / `owner/repo` / URL | vault task file |
| Output | release | release + `## Plan` / `## Result` / `## Review` JSON sections |
| Phases | none — one shot | planning → execution → ai_review |
| Resume after crash | no — re-run from start | yes — resumes at last-advanced `phase` |
| Clone | only for `owner/repo` / URL targets | always — clones repo at `ref` |
| Use case | "release a repo NOW" | "watcher emitted N tasks, batch through them" |

Both share the same release logic (preconditions, bump rules, header rewrite, push or PR-fallback). This command is the operator shortcut; the agent is the pipeline drone.
