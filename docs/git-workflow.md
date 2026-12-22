# Git Workflow (YOLO)

## Hard Rules

### RULE git-workflow/never-direct-commit-to-master (MUST)

**Owner**: agent-auditor
**Applies when**: a git commit lands directly on `master` / `main` without going through a feature branch + PR — typically caught by `pre-push` hook rejecting cross-name pushes to the default branch, or by GitHub's `master-protection` ruleset.
**Enforcement**: judgment + tooling (`~/.git-hooks/pre-push` rejects feature-branch-to-master pushes; GitHub ruleset enforces required PR). Release commits (`release vX.Y.Z`) are the documented exception.
**Enforcement does NOT hold for repo admins.** A ruleset carrying `bypass_actors: [{actor_type: RepositoryRole, actor_id: 5, bypass_mode: always}]` lets owners push straight to the default branch with no error and no prompt — so on your own repos the ruleset is documentation, not a guard. Check before assuming it will stop you: `gh api repos/<owner>/<repo>/rulesets/$(gh api repos/<owner>/<repo>/rulesets --jq '.[0].id') --jq .bypass_actors`. Using that bypass is a **separate decision from the change itself**: approval for the edit is not approval for the bypass — ask explicitly, and prefer a branch + PR even when the push would succeed.
**Trigger**: @commits
**Why**: Direct-to-master commits skip review, skip CI, skip the audit trail. The 14-commits-on-origin-master trap (PR #1) happened this way: `git worktree add -b feat/foo origin/master` left upstream pointing at master so `git push` shipped to the wrong place. Hook + ruleset catch it before it happens.

#### Bad

```bash
git checkout master && git commit -m "quick fix" && git push   # no PR, no review
```

#### Good

```bash
wt-feat coding fix/payment-bug   # feature worktree + branch + push -u in one shot
git commit -m "fix: payment bug" && git push
gh pr create                      # PR triggers review + CI
```

### RULE git-workflow/no-ai-attribution-in-commits (MUST)

**Owner**: agent-auditor
**Applies when**: a git commit message body or trailer contains "Co-Authored-By: Claude", "Generated with Claude Code", "Co-Authored-By: GitHub Copilot", or any other AI-attribution line.
**Enforcement**: `scripts/rule-checks.sh` (greps `git log --format=%B HEAD~10..HEAD` for AI-attribution patterns when `.git` present)
**Why**: AI attribution inflates commit metadata noise, signals tool use rather than authorship, and makes commits look "automated" even when the human did substantive design + review work. The human + commit message together constitute the canonical history. AI is a tool; tools don't get authorship credit any more than the editor or compiler does.

#### Bad

```
add login endpoint

Generated with Claude Code
Co-Authored-By: Claude <noreply@anthropic.com>
```

#### Good

```
add login endpoint

Validates the OAuth token against the configured issuer, returns
the corresponding user record or 401.
```

- **NEVER commit directly to master/main**
- **NEVER add AI attribution** to commits (no "Co-Authored-By: Claude", no "Generated with Claude Code")
- **NEVER use `git -C /path`** — always `cd /path && git ...`
- **NEVER merge PRs** — YOLO creates PRs, the human merges them. Stop after `gh pr create`.
- **NEVER commit secrets**, API keys, credentials, or `.env` files
- **NEVER auto-approve or self-merge** a PR you created

### RULE git-workflow/observed-output-for-generated-artifacts (MUST)

**Owner**: agent-auditor
**Applies when**: a PR changes how an artifact is generated or rendered — a built page, a stamped version, a release note, or a rendered table — and its body does not carry that artifact's observed output.
**Enforcement**: judgment — the reviewer fails a PR whose body carries no observed output for the artifact class it changes.
**Trigger**: @commits
**Why**: A described mechanism is a claim about what the code does; an observed output is the thing a reader can check, and the two diverge exactly when the output was never read. `bborbe/sudoku#2` shipped a footer reading `v0.0.0` because the mechanism was described correctly and the rendered value was never fetched.

A change that generates or renders an artifact carries one observed output in the PR body rather than a description of the mechanism. What counts as the observed output, per class:

- built page — the rendered footer/title text fetched from the build output (`curl`/`grep` of the page, or a screenshot)
- stamped version — the version string read back from the built artifact
- release note — the rendered note text
- rendered table — the pasted rows

#### Bad

```
## Summary
- Stamps the footer version from the latest git tag in the Pages build.

## Test plan
- [ ] make test passes
```

#### Good

```
## Summary
- Stamps the footer version from the latest git tag in the Pages build.

## Observed output
- Footer text fetched from the built page: `v0.1.0 · 14963df` (was `v0.0.0`).

## Test plan
- [ ] make test passes
```

### RULE git-workflow/observed-test-run-in-pr-body (MUST)

**Owner**: agent-auditor
**Applies when**: a PR adds or changes tests and its body does not name an observed run of those tests, including suites the required checks skip.
**Enforcement**: judgment — the reviewer fails a PR whose body carries no observed run of the tests it adds or changes, and no explicit statement that a skipped suite was not run.
**Trigger**: @commits
**Why**: green required checks say nothing about a suite they skip (desktop, GUI, benchmark, shell). Naming the observed run of the tests a PR adds or changes is the evidence that they actually ran and passed — and it is the first thing a maintainer reads.

Name the command and the result for every test file the PR adds or changes. If a suite was not run, say so in the body.

#### Bad

```
## Summary
- Adds the order switch test and the desktop check.

## Test plan
- [ ] make test passes
```

#### Good

```
## Summary
- Adds the order switch test and the desktop check.

## Observed output
- `cargo test --test order_switch` — 4 passed; 0 failed.
- `python3 tests/order_loading_checks.py` — 18 passed (desktop suite, not in required checks).
- `tests/widget-launch.sh` — exit 0, prints `widget installed`.
```

### RULE git-workflow/pr-scope-statement-enumerates-surfaces (SHOULD)

**Owner**: agent-auditor
**Applies when**: a PR's scope statement (Summary / "What" / "How") does not enumerate the surfaces the change touches — files, callers, consumers, configs, platforms — or states its scope in a count or category form ("the last five readers", "all three values") instead of naming the surfaces individually.
**Enforcement**: judgment — the reviewer matches the scope statement against the ERE below and flags the matched phrase, asking for the surfaces to be named instead: `(last|first|next|remaining|only|all|both|exactly) (two|three|four|five|six|seven|eight|nine|ten|[0-9]+)|into (two|three|four)|only (the )?[a-z]+ (half|branch|part|side|path|arm|caller|reader)|remaining (readers|consumers|callers|surfaces|files|accessors|sites)`
**Trigger**: @commits
**Why**: On the 2026-10-19 rework sample the largest true-rework cause is wrong-spec — 5 of 6 true-rework rows — and every one is a scope statement that was believed rather than enumerated. bborbe/claude-supervisor#310 claimed to migrate "the last five scripts/ readers" and left the server half untouched; bborbe/agent-sentry-issue-analyzer#118 made a Jira requirement fleet-wide when one analyzer needed it. A statement that names its surfaces turns each of those into a visible gap at review time instead of a second PR.

The count or category form is the tell, not the defect: "the last five readers" reads as complete while leaving the sixth unmentioned, and "the client" reads as one call site while the controller's half stays unwritten. Naming the surfaces makes the omission visible to a reader who does not already know the codebase.

#### Bad

```
## What

Migrates the last five readers off the file ledger onto the new store.
```

#### Good

```
## What

Migrates these five readers off the file ledger onto `Store`:
`ListUsers`, `GetOrder`, `ListProducts`, `GetCustomer`, `ListInvoices`.

Not migrated: `OrderHandler` (server-side) still reads the file —
tracked in #123.
```

## Dark Factory Projects

If `/workspace` contains `prompts/` directory (dark-factory project):

- **NEVER commit, tag, or push** — dark-factory handles all git operations after you exit
- **NEVER run `git commit`, `git tag`, `git push`**
- `make precommit` is allowed for **validation only** — it must pass, but do not commit afterward
- Just implement the changes, verify with `make test` and `make precommit`, then exit
- Dark-factory will: stage all changes, move prompt to `completed/`, commit, tag, and push

**CHANGELOG in dark-factory mode:**
- If CHANGELOG.md exists, **YOU must add entries under `## Unreleased`**
- Write meaningful descriptions of what changed (not prompt filenames)
- Dark-factory will rename `## Unreleased` → `## vX.Y.Z` at release time
- If `## Unreleased` section doesn't exist yet, create it at the top (before first `## v`)
- Example:
  ```markdown
  ## Unreleased

  - Add TextMarshaler/TextUnmarshaler to DateTime, UnixTime, Duration, TimeOfDay
  - Add comprehensive JSON and YAML struct regression tests
  ```

## Mono-Repo Warning

If the project is a **mono-repo** (multiple services under one root):

```bash
# ❌ NEVER - runs ALL subdirs, takes 10+ minutes
cd /workspace && make test
cd /workspace && make precommit

# ✅ ALWAYS - only in the changed subdir
cd /workspace/core/myservice && make test
cd /workspace/lib && make precommit
```

Detect mono-repo: multiple `go.mod` files at different levels, or `Makefile` at root with recursive targets.

## Workflow

```bash
# 1. Create branch from master
git checkout master && git pull
git checkout -b feat/<name>   # or fix/, refactor/, chore/, docs/, test/

# 2. Make changes, verify in correct directory
make precommit   # only in changed subdir if mono-repo

# 3. Review staged files before committing
git status       # check what will be added
git diff --staged  # review actual changes

# 4. Update CHANGELOG.md under ## Unreleased, then commit
git add CHANGELOG.md <specific-files>  # prefer explicit over git add .
git commit -m "add descriptive summary"

# 5. Push + PR (STOP HERE — do not merge)
git push origin feat/<name>
gh pr create --title "short title" --body "$(cat <<'EOF'
## Summary
- What changed
- Why it was needed

## Observed output
- <the rendered page, stamped version, release note, or pasted rows this change produces; omit when none>

## Test plan
- [ ] make test passes
- [ ] manual verification done
EOF
)"
```

## Commit Message Format

```
<imperative verb> <description under 50 chars>

Optional body: explain WHAT changed and WHY (not HOW).
Wrap body at 72 chars.
```

Good verbs: `add`, `fix`, `update`, `remove`, `refactor`, `improve`

Examples:
- `add configurable vault paths per vault`
- `fix storage path for daily notes`
- `refactor list command to support all vaults`

## CHANGELOG Format

Feature branches always use `## Unreleased` — never add version numbers:

```markdown
## Unreleased

- Add configurable folder paths per vault config
- Fix daily note path resolution
```

Version numbers are assigned by the maintainer when merging to master.

**Entry style:** `- <prefix>: <What> [context]`

See `changelog-guide.md` for full format rules, prefixes (`feat:`, `fix:`, `chore:`, etc.), and examples. dark-factory reads prefixes to determine version bumps automatically.

## Branch Naming

| Prefix | Use for |
|--------|---------|
| `feat/` | New features |
| `fix/` | Bug fixes |
| `hotfix/` | Critical urgent fixes |
| `refactor/` | Code improvements |
| `docs/` | Documentation only |
| `test/` | Test additions |
| `chore/` | Maintenance |
