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

## Unreleased

- feat: Add SpecWatcher to monitor specs/ for approved status changes
- fix: Remove stale Docker container before starting a new executor run

## v1.5.0

- feat: Add FuncRunner interface for executing functions with custom behavior
- fix: Fix WaiterUntil to handle equal times correctly
```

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

## Every Source-Changing PR Needs an Unreleased Entry (REQUIRED)

### RULE changelog/unreleased-entry-required (SHOULD)

**Owner**: agent-auditor
**Applies when**: the repo root contains a `CHANGELOG.md`, the PR changes at least one non-vendored file, and the PR adds **neither** a `-` bullet under `## Unreleased` **nor** a `changelog.d/<slug>.md` fragment.
**Enforcement**: script (`scripts/rule-checks.sh`) — diff-scoped only; when ≥1 non-vendored file changed and `CHANGELOG.md` exists at the repo root, pass if the diff touches a `changelog.d/<slug>.md` file that exists and holds at least one conventionally prefixed `- ` bullet (`changelog.d/README.md` never counts — the path alone is not an entry), else scan the `## Unreleased` section of the PR-HEAD `CHANGELOG.md` for a `-`/`*` bullet and flag when none is present. Deterministic state-check — does not depend on the review model executing a judgment step (so it fires reliably even on a weak review model). Trade-offs: no trivial-diff waiver (a comment/whitespace-only change still needs an entry), and a `## Unreleased` already populated by an earlier unreleased merge suppresses the flag.
**Why**: In an `autoRelease: true` repo the release agent renames `## Unreleased` → `## vX.Y.Z` after merge. A PR merged with an empty `## Unreleased` makes the release agent no-op — the change reaches `master` but never ships to consumers. Requiring one bullet per source-changing PR is the forcing function that keeps every merge releasable. Gate on `CHANGELOG.md` presence alone, not `autoRelease` — manual-release repos also need the section current for the human releaser.

#### Bad

```markdown
# PR edits pkg/foo/foo.go and adds no CHANGELOG.md entry.
# ## Unreleased stays empty → after merge the release agent has
# nothing to promote → no version ships.
```

#### Good

```markdown
## Unreleased

- feat: Add Foo.Bar to expose the widget count on the status endpoint
```

#### Good — fragment repos

```markdown
# PR adds changelog.d/feat-foo-bar.md and leaves CHANGELOG.md untouched.
# The repo's post-merge fold promotes the fragment into ## Unreleased.
- feat: Add Foo.Bar to expose the widget count on the status endpoint
```

**Rules:**
- Every PR that changes a non-vendored file in a repo with a `CHANGELOG.md` adds one entry — a `## Unreleased` bullet (with a conventional prefix per the rule above), or, in a repo that folds fragments, a `changelog.d/<slug>.md` file carrying that bullet.
- Deterministic state-check — the check reads the PR-HEAD `## Unreleased` section, not the diff, so it needs no base-branch resolution and fires regardless of the review model. It intentionally has **no** trivial-diff waiver.
- Not a version-string bump — the entry is a bullet under `## Unreleased`, never a manifest edit (see § Version Alignment Is Release-Time).

## Per-PR Changelog Fragments

A repo may replace the shared `## Unreleased` block with per-PR files under
`changelog.d/`. Every PR adds one `changelog.d/<slug>.md` and touches nothing in
`CHANGELOG.md`, so two PRs that both carry an entry touch different files and cannot
conflict — the collision the shared block caused on every merge and again on every
release.

- **The fragment holds the bullet(s)** the release notes should carry, conventionally
  prefixed. Prose above the bullet is allowed and is not copied into `CHANGELOG.md`.
- **Assembly order is filename sort** (C locale). When order matters, prefix the names
  `0001-`, `0002-`. mtime is deliberately not used: git does not preserve it, so the
  order would differ between a fresh clone and the machine that wrote the file.
- **The fold runs post-merge**, on the push to master, and concatenates the pending
  fragments into `## Unreleased`; the release cut then promotes `## Unreleased` exactly
  as before. A release poll landing between the merge and the fold commit defers that
  entry to the next release — it is never lost.
- **The rule accepts a fragment as the entry** (see above), so a fragment repo's PRs are
  not flagged for lacking an `## Unreleased` bullet.

Reference implementation: `bborbe/claude-supervisor` (`scripts/changelog-fold.py`,
`changelog.d/README.md`).

## Entry Style

**Format:** `- <prefix>: <what> [context]`

**Be specific:**
- Name the exact type, function, command, or package touched
- Include versions for dependency updates
- Add brief context for non-obvious changes

## Anti-Patterns

❌ `- Add SpecWatcher` — missing prefix, bump detection fails
✅ `- feat: Add SpecWatcher to monitor specs/ for approved status changes`

❌ `- feat: update go and deps` — wrong prefix (chore), and too vague
✅ `- chore: Update Go from 1.25.5 to 1.26.0`
✅ `- chore: Update github.com/bborbe/errors to v1.5.2`

❌ `- fix: refactor` — what was refactored?
✅ `- refactor: Extract worktree cleanup to reduce cognitive complexity`

❌ `- test: add tests` — for what?
✅ `- test: Add processor test suite covering retry and failure paths (12 tests)`

❌ `- fix: fix bug` — which bug?
✅ `- fix: Fix NormalizeFilenames number conflict on non-standard filename format`

## Merge Conflicts in Unreleased

Multiple feature branches writing to `## Unreleased` will conflict. Resolution: keep both bullet lists, remove conflict markers. A repo on § Per-PR Changelog Fragments does not have this problem — its PRs never touch `CHANGELOG.md`.

```markdown
## Unreleased
- feat: Add SpecWatcher
- fix: Remove stale container before run
```

## Version Alignment Is Release-Time, Not Feature-PR-Time

In repos with `.maintainer.yaml: release.autoRelease: true` (the bborbe default — coding, vault-cli, dark-factory, semantic-search, …), a feature PR:

- adds bullets under `## Unreleased`
- does **NOT** bump version strings in `plugin.json` / `marketplace.json` / `pyproject.toml` / `Cargo.toml`

During development all version strings stay at the **last released** version and remain mutually equal — that is the correct, aligned state. The release agent renames `## Unreleased` → `## vX.Y.Z` and bumps every manifest together **post-merge**; the four-string alignment is a release-time gate (`make release-check`), not a feature-PR gate.

**Review guidance — do NOT flag as a violation:**

- an `## Unreleased` section above the latest `## vX.Y.Z`
- manifest versions equal to the latest *released* `## vX.Y.Z` while `## Unreleased` holds pending bullets — they are aligned; `## Unreleased` is not a version string

Only flag misalignment when the top **versioned** `## vX.Y.Z` entry disagrees with a manifest. `## Unreleased` never counts as a version.

## Validation

- [ ] Every `## Unreleased` entry has a conventional prefix (`feat:`, `fix:`, etc.)
- [ ] `feat:` used only for genuine new features/capabilities
- [ ] Descriptions are specific — name types, functions, commands
- [ ] Dependency updates use `chore:` and include version numbers
- [ ] No vague entries (`fix: fix bug`, `chore: update deps`)
- [ ] Preamble present with SemVer link
- [ ] Newest version at top
- [ ] In an autoRelease repo, the feature PR did NOT bump manifest version strings — `## Unreleased` above the last released `## vX.Y.Z` with manifests still at that released version is correct, not a violation
