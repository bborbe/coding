---
tags:
  - guide
  - git
  - documentation
---

Guide for writing consistent, useful CHANGELOG.md entries in dark-factory projects.

## Goal

Produce changelog entries with conventional prefixes so dark-factory can determine the version bump automatically — no guessing from prose.

## File Structure

```markdown
# Changelog

All notable changes to this project will be documented in this file.

Please choose versions by [Semantic Versioning](http://semver.org/).

* MAJOR version when you make incompatible API changes,
* MINOR version when you add functionality in a backwards-compatible manner, and
* PATCH version when you make backwards-compatible bug fixes.

## v1.5.0

- **feat** — a1b2c3d feat: Add SpecWatcher to monitor the source tree for approved changes
- **fix** — d4e5f6a fix: Remove stale Docker container before starting a new executor run

## v1.4.0

- **feat** — 9c8b7a6 feat: Add FuncRunner interface for executing functions with custom behavior
```

There is **no `## Unreleased` section**. The version section is generated at release time from the commit subjects since the last tag (`scripts/changelog-from-commits.py`), so no PR edits `CHANGELOG.md` and two open PRs can never conflict on it.

### RULE changelog/preamble-frozen (MUST)

**Owner**: agent-auditor
**Applies when**: a CHANGELOG.md edit inserts content above the `# Changelog` title, modifies the SemVer preamble bullets (MAJOR/MINOR/PATCH), or places a `## Unreleased` / `## vX.Y.Z` section inside (rather than after) the preamble block.
**Enforcement**: `scripts/rule-checks.sh` (checks `# Changelog` is first content; flags any `## Unreleased`/`## vX.Y.Z` before the preamble block)
**Why**: The preamble is the API contract between the changelog and every tool that parses it (dark-factory's version-bump detector, /coding:commit's CHANGELOG validator, downstream release-notes generators). Moving / deleting / shifting it breaks the parsers silently — the next release attempt either bumps the wrong version or misses entries entirely. Restoring is cheap; preventing the edit is cheaper.

#### Bad

```markdown
## Unreleased
- feat: new thing

# Changelog                          ← preamble shoved below
All notable changes...
```

#### Good

```markdown
# Changelog
All notable changes to this project will be documented in this file.
Please choose versions by [Semantic Versioning](http://semver.org/).
* MAJOR / MINOR / PATCH bullets here

## Unreleased
- feat: new thing
```

**Rules:**
- Preamble with SemVer explanation always present
- **Header is frozen**: everything from the start of the file to the FIRST `##` heading (the `# Changelog` title, the "All notable changes..." line, the SemVer link, and the MAJOR/MINOR/PATCH bullets) MUST NOT be moved, deleted, or have anything inserted above or inside it. Insert `## Unreleased` (or any version section) immediately AFTER the last header line — never before any header line. If the header is incomplete, restore it; never leave it partial.
- `## Unreleased` on feature branches — never a version number
- `## vX.Y.Z` on master — no date suffix
- Newest version first — `## Unreleased` goes directly above the highest `## vX.Y.Z`
- Flat list — no `### Added` / `### Fixed` categories

## Conventional Prefixes (REQUIRED)

### RULE changelog/conventional-prefix-required (MUST)

**Owner**: agent-auditor
**Applies when**: a bullet under `## Unreleased` in CHANGELOG.md does not start with one of the recognised conventional prefixes (`feat:`, `fix:`, `refactor:`, `test:`, `docs:`, `chore:`, `perf:`).
**Enforcement**: judgment (regex over `## Unreleased` bullets: `^- ([a-z]+:)` first token must be in the allowed prefix set)
**Trigger**: CHANGELOG.md
**Why**: dark-factory and `/coding:commit` parse the prefix to decide the version bump automatically — any `feat:` entry triggers a minor bump, everything else triggers a patch. Missing or wrong prefix means the version-bump detection fails: the release may patch-bump a feature commit (downstream consumers miss the new functionality in their range queries) or minor-bump a chore. Standardising the prefix is the cheapest possible structure for unambiguous machine parsing.

#### Bad

```markdown
## Unreleased
- Add SpecWatcher                    ← no prefix
- update go and deps                 ← no prefix
- fix and refactor                   ← ambiguous; multiple prefixes
```

#### Good

```markdown
## Unreleased
- feat: Add SpecWatcher to monitor specs/ for approved status changes
- chore: Update Go from 1.25.5 to 1.26.0
- refactor: Extract worktree cleanup to reduce cognitive complexity
```

Every `## Unreleased` entry must start with a conventional prefix:

| Prefix | Meaning | Version bump |
|--------|---------|-------------|
| `feat:` | New feature or capability | **Minor** (`vX.Y+1.0`) |
| `fix:` | Bug fix | Patch |
| `refactor:` | Code restructure, no behavior change | Patch |
| `test:` | Test additions or improvements | Patch |
| `docs:` | Documentation only | Patch |
| `chore:` | Dependency updates, build, tooling | Patch |
| `perf:` | Performance improvement | Patch |

dark-factory reads these prefixes to determine the version bump automatically. Any `feat:` entry → minor bump; everything else → patch bump.

## The Changelog Is Built From Commit Subjects (REQUIRED)

### RULE git-commit/conventional-subject-required (SHOULD)

**Owner**: agent-auditor
**Applies when**: the repo root contains a `CHANGELOG.md`, the PR changes at least one non-vendored file, and no non-merge commit subject in the PR matches `^(feat|fix|perf|revert)(\([^)]*\))?!?:\s+` and no commit carries a `Changelog: skip` trailer. A repo that declares `changelog: hand-written` (in `.maintainer.yaml`, or a `<!-- changelog: hand-written -->` first line of `CHANGELOG.md`) keeps the old hand-written path and is not checked.
**Enforcement**: script (`scripts/rule-checks.sh`) — diff-scoped; when ≥1 non-vendored file changed and `CHANGELOG.md` exists at the repo root, pass if any non-merge commit subject matches the filter or a commit carries the `Changelog: skip` trailer; else emit `git-commit/conventional-subject-required` at SHOULD. Deterministic — no model judgment.
**Trigger**: CHANGELOG.md
**Why**: The release builds the version section from the commit subjects since the last tag (`scripts/changelog-from-commits.py`). The commit message **is** the changelog entry, written by the author at the moment they know what changed. A PR whose commits carry no conventional subject ships no entry. There is no shared `## Unreleased` line for a PR to edit, so two open PRs can never conflict on `CHANGELOG.md`.

#### Good

```markdown
# Commit subject — the entry, written in the author's own words:
feat: Add Foo.Bar to expose the widget count on the status endpoint

# The release then emits:
## v1.6.0
- **feat** — a1b2c3d feat: Add Foo.Bar to expose the widget count on the status endpoint
```

#### Bad

```markdown
# No conventional prefix → the release emits no entry for this commit:
Add Foo.Bar
```

**Rules:**
- Every source-changing PR carries at least one commit whose subject starts with `feat`, `fix`, `perf` or `revert` (optionally scoped / breaking-marked). Other types (`refactor`, `test`, `docs`, `chore`, `ci`, `build`, `style`) and non-conventional subjects are **not** changelog entries.
- A commit that deliberately needs no entry carries a `Changelog: skip` trailer. The release drops it from the section.
- The entry lives in the commit message, not in `CHANGELOG.md` — a feature PR never edits `CHANGELOG.md`.
- **Migration is opt-in.** A repo declares `changelog: from-commits` in `.maintainer.yaml` to move onto the generated path: `/coding:commit` stops appending the `## Unreleased` bullet and `/coding:github-release` builds the section from commits. Until the repo's releaser also builds from commits, the default stays the `## Unreleased` append — so do not add the marker to a repo whose releaser still reads `## Unreleased`.
- Not a version-string bump — the commit subject is not a manifest edit (see § Version Alignment Is Release-Time).

## Per-PR Changelog Fragments (SUPERSEDED)

The `changelog.d/<slug>.md` fragment convention is **superseded** by building the
section from commit subjects. It existed to keep two PRs from editing the same
`## Unreleased` block; the commit message now carries the entry, so there is no
file to write and no fold to run. A repo that still carries `changelog.d/` files
can drop them; they are not read by the release.

## Entry Style

**Format (commit subject):** `<type>(<scope>)?(!)?: <what> [context]`

**Be specific:**
- Name the exact type, function, command, or package touched
- Include versions for dependency updates
- Add brief context for non-obvious changes

## Anti-Patterns

❌ `Add SpecWatcher` — no conventional prefix, so the release emits no entry
✅ `feat: Add SpecWatcher to monitor the source tree for approved changes`

❌ `feat: update go and deps` — wrong prefix (chore), and too vague
✅ `chore: Update Go from 1.25.5 to 1.26.0`
✅ `chore: Update github.com/bborbe/errors to v1.5.2`

❌ `fix: refactor` — what was refactored?
✅ `refactor: Extract worktree cleanup to reduce cognitive complexity`

❌ `test: add tests` — for what?
✅ `test: Add processor test suite covering retry and failure paths (12 tests)`

❌ `fix: fix bug` — which bug?
✅ `fix: Fix NormalizeFilenames number conflict on non-standard filename format`

## No Merge Conflicts in the Changelog

The conflict class is gone by construction: PRs never touch `CHANGELOG.md`, so two
open PRs cannot both edit the same line. A repo that still carries a legacy
`## Unreleased` heading can leave it; it is not read by the release and is not
renamed. Remove it in a follow-up if it is empty.

## Version Alignment Is Release-Time, Not Feature-PR-Time

In repos with `.maintainer.yaml: release.autoRelease: true` (the bborbe default — coding, vault-cli, dark-factory, semantic-search, …), a feature PR:

- writes a conventional commit subject (the changelog entry)
- does **NOT** edit `CHANGELOG.md`
- does **NOT** bump version strings in `plugin.json` / `marketplace.json` / `pyproject.toml` / `Cargo.toml`

During development all version strings stay at the **last released** version and remain mutually equal — that is the correct, aligned state. The release agent builds the new `## vX.Y.Z` section from the commits since the last tag and bumps every manifest together **post-merge**; the four-string alignment is a release-time gate (`make release-check`), not a feature-PR gate.

**Review guidance — do NOT flag as a violation:**

- manifest versions equal to the latest *released* `## vX.Y.Z` — they are aligned; the pending work is in commits, not in a version string

Only flag misalignment when the top **versioned** `## vX.Y.Z` entry disagrees with a manifest.

## Validation

- [ ] Every source-changing PR carries at least one `feat` / `fix` / `perf` / `revert` commit subject (or a `Changelog: skip` trailer)
- [ ] `feat` used only for genuine new features/capabilities
- [ ] Commit subjects are specific — name types, functions, commands
- [ ] Dependency updates use `chore:` and include version numbers
- [ ] No vague subjects (`fix: fix bug`, `chore: update deps`)
- [ ] Preamble present with SemVer link
- [ ] Newest version at top
- [ ] In an autoRelease repo, the feature PR did NOT edit `CHANGELOG.md` and did NOT bump manifest version strings
