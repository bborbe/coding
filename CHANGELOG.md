# Changelog

All notable changes to this project will be documented in this file.

Please choose versions by [Semantic Versioning](http://semver.org/).

* MAJOR version when you make incompatible API changes,
* MINOR version when you add functionality in a backwards-compatible manner, and
* PATCH version when you make backwards-compatible bug fixes.

## Unreleased

- fix(build-template): pin the resolvable `scripts-mint-iat` digest (`sha256:0478f9d8…`) and pull it with the reflected `docker` secret instead of the missing `buildkit-push-nuke`, so a mint-token build Job starts on nukedev and nukeprod instead of `Init:ErrImagePull`

## v0.75.0

- feat(rules): add `tdd/test-can-fail-and-pass` to `docs/tdd-guide.md` — a new or changed test must be able to fail and able to pass, covering vacuous assertions, missing fixture targets, impossible expectations, and waits that finish before the behaviour under test; Trigger covers Go, Rust, Python and shell test files.
- feat(rules): add `git-workflow/observed-test-run-in-pr-body` to `docs/git-workflow.md` — a PR that adds or changes tests must name an observed run of those tests, including suites the required checks skip.
- feat(rules): add six Rust judgment rules to `docs/rust-quality-guide.md` (`rust/state/recheck-state-on-background-result`, `rust/state/restore-full-state-on-cancel`, `rust/input/checked-arithmetic`, `rust/input/limit-parse-size-and-nesting`, `rust/ordering/total-order-comparator`, `rust/path/confine-resolved-path-to-root`), extend `rust/ownership/borrow-not-clone` to cover copying large shared data, and update `agents/rust-quality-assistant.md`.

## v0.74.1

- fix: commands, agents, docs, rules and scenarios name the new code and vault folders

## v0.74.0

- feat(rules): **the rule base gains mechanical Rust ast-grep detectors with passing tests.** `rules/rust/` adds five ast-grep YAML rules — `preserve-native-path.yml` (`rust/path/preserve-native-path`, path rebuilt from `to_string_lossy()`), `check-exit-status.yml` (`rust/process/check-exit-status`, discarded `ExitStatus` from `.status()?;`), `no-blanket-allow.yml` (`rust/lint/no-blanket-allow`, `allow(warnings)` / `allow(clippy::all)`), `no-blocking-io-in-frame.yml` (`rust/ui/no-blocking-io-in-frame`, `std::thread::sleep` / `std::fs::read` / `std::fs::read_to_string` in an `eframe::App` frame handler outside `std::thread::spawn`), and `atomic-replace-save.yml` (`rust/persistence/atomic-replace-save`, direct `std::fs::write` / `File::create` in save-caller files not followed by a temp-file rename) — each with a `rule-tests/*-test.yml` carrying valid and invalid cases plus its snapshot; `docs/rust-quality-guide.md` gains the three new `### RULE` blocks and the two existing blocks' `Enforcement:` lines cite their YAMLs; `rules/index.json` is rebuilt (210 rules, 84 mechanical YAMLs); `scripts/testdata/rust-scan/` fixtures are asserted by `make check-rust-scan-fixtures` (in `precommit`): `scripts/scan.sh` reports all five rule ids on `bad.rs` / `vault.rs` and zero findings on `good.rs` / `good/vault.rs`. Change set: `rules/rust/`, `rule-tests/*-test.yml`, `rule-tests/__snapshots__/rust/`, `docs/rust-quality-guide.md`, `rules/index.json`, `scripts/testdata/rust-scan/`, `scripts/check-rust-scan-fixtures.sh`, `Makefile`, `CHANGELOG.md`.

## v0.73.0

- feat: **the coding review commands route Rust diffs to `rust-quality-assistant`.** `.rs` and `Cargo.toml` now pass the early-exit gates in `commands/local-review.md` and `commands/pr-review.md`; `commands/code-review.md` keeps `.rs`/`.toml`/`Cargo.toml` in its `git ls-files` walk; Step 2 project detection names Rust (`Cargo.toml`); `scripts/acceptance.sh` gains a Rust-routing section asserting the gates and that a `.rs` diff selects the rust rules owned by `rust-quality-assistant`. Change set: `commands/local-review.md`, `commands/pr-review.md`, `commands/code-review.md`, `scripts/acceptance.sh`, `CHANGELOG.md`.

## v0.72.0

- feat(docs): **the rule base gains a Rust quality guide and owner agent.** `docs/rust-quality-guide.md` carries 6 judgment-tier `### RULE rust/...` blocks across the five families (errors and panics, ownership and API design, unsafe and FFI, concurrency and UI, persistence), each with `Owner: rust-quality-assistant`, `Enforcement: judgment`, `Trigger: **/*.rs`, and Bad/Good examples; `agents/rust-quality-assistant.md` is the owner agent; `rules/index.json` is rebuilt with the 6 entries. Registered in `README.md`, `llms.txt`, and the `CLAUDE.md` Doc ↔ Agent alignment table. Change set: `docs/rust-quality-guide.md`, `agents/rust-quality-assistant.md`, `rules/index.json`, `README.md`, `llms.txt`, `CLAUDE.md`, `CHANGELOG.md`.

## v0.71.2

- docs: **the efficient-service guide states the `GOMEMLIMIT` live-heap floor.** § 3 Memory told a service to set the limit to 85–90% of the container limit and warned only about an OOM risk; it never said the limit must stay above the post-GC live set. A limit below that floor does not protect memory — it pins the pacer (`NextGC` clamps to `HeapAlloc`), and GC runs back-to-back. Measured on one daemon at a 190 MiB limit against a 211 MB live set: 44 collections/s, 67% of a 3.5-core burn, CPU 317–438%; the same process at 512 MiB ran at 8–11%. The new rule names the ≥ ~1.4× live-heap target, the measurement command, and the signature that identifies the regime, and says that when the floor conflicts with 85–90% of the container limit the live set is what must come down. Change set: `docs/go-efficient-service-guide.md`, `CHANGELOG.md`.

## v0.71.1

- fix: **`changelog-unreleased-fold` refuses a fold that lands under a heading whose tag does not carry the bullet, so it stops passing on exactly the fold it exists to catch.** The pre-check gated on the branch's topmost heading: a branch that had already merged a release cut carried the released heading at the top, so the guard printed "no pending section at the top to fold" and passed without computing anything — measured 2026-12-14 on `bborbe/claude-supervisor#1654`, where the merge folded the liveness-oracle fix into `## v0.486.0`. The heading gate is gone, and so is the base-top gate (a base whose top is `## Unreleased` still carries released sections below it). Candidates are now every bullet HEAD carries that the base does not carry anywhere; the verdict is where each lands in the computed merge, and a released heading is a fold only when that section's own tag does not already carry the bullet — a bullet the tag carries is released work being re-placed. The reusable workflow checks out with `fetch-tags: true` and fetches tags with the base, because the shipped verdict reads a section's own tag. Fixtures cover the fold-after-merge shape, its repaired control, a shipped bullet, and a fold below an `## Unreleased` base. Change set: `scripts/check-changelog-unreleased-fold.sh`, `scripts/tests/test-changelog-unreleased-fold.sh`, `.github/workflows/changelog-unreleased-fold-guard.yml`, `CHANGELOG.md`.

## v0.71.0

- feat: **a repo can opt into commit-built changelog sections with `changelog: from-commits`.** `/coding:commit` Workflow A detects the marker and stops appending a `## Unreleased` bullet — the conventional commit subject is the entry. `/coding:github-release` already generates from commits; the marker now forces that path even if a lingering `## Unreleased` heading remains, so the two commands agree. The default stays the `## Unreleased` append, because a repo whose releaser (`github-releaser-agent`) still reads that section would otherwise release nothing; the marker is added only once the releaser builds from commits. Docs: `docs/changelog-guide.md` § Migration is opt-in. Change set: `commands/commit.md`, `commands/github-release.md`, `docs/changelog-guide.md`, `CHANGELOG.md`.

## v0.70.0

- feat: **the release builds its `## vX.Y.Z` section from the commit subjects since the last tag, so no PR edits a shared `## Unreleased` line.** `scripts/changelog-from-commits.py` reads `<last-tag>..HEAD`, keeps `feat`/`fix`/`perf`/`revert` subjects (dropping any commit with a `Changelog: skip` trailer), and groups one bullet per (PR, type) — a three-commit PR yields one bullet naming all three. `/coding:github-release` uses the generator instead of extracting `## Unreleased`; a repo that still carries a literal `## Unreleased` heading (or declares `changelog: hand-written`) keeps the old hand-written path until it drops the heading. The `changelog/unreleased-entry-required` gate is replaced by `git-commit/conventional-subject-required` (SHOULD): a source-changing PR passes when at least one non-merge commit subject matches the filter or a commit carries `Changelog: skip`. Two open PRs can no longer conflict on `CHANGELOG.md` by construction. Fixture tests: `scripts/tests/test-changelog-from-commits.sh`, `scripts/tests/test-commit-conventional-subject.sh`. Change set: `scripts/changelog-from-commits.py`, `scripts/rule-checks.sh`, `commands/github-release.md`, `docs/changelog-guide.md`, `rules/index.json`, `Makefile`, `CHANGELOG.md`.


## v0.69.0

- feat: **the shared build script prints its own SHA-256 at startup.** Consumers fetch `hack/build-cluster.sh` from the default branch, so the revision is not pinned per repo — printing the file's hash is what makes a build log traceable to the exact script that produced it. The hash is computed with `sha256sum` where present and `shasum -a 256` otherwise, because `sha256sum` is not a macOS builtin and a bare `make` shell does not guarantee coreutils on `PATH`. Task: 81f18fc5-f22f-45b5-8dd3-1d20675bed77

## v0.68.1

- fix: **the shared build script derives a collision-free `JOB_NAME`.** It truncated the tag from the right, so a long branch-derived tag lost the trailing `<branch>-<sha>` that distinguishes two builds of the same repo, and two commits on one branch could collapse onto the same Job name. The tag is now budgeted against the room the image name leaves (`TAG_BUDGET = 63 - 6 - ${#IMAGE_SHORT} - 1`, floored at 8) and truncated **from the front**, keeping the tail. Verified: `dev` → `build-github-releaser-agent-dev` (31 chars); `feat-very-long-branch-name-for-testing-abc1234` → 63 chars ending `abc1234`; `capitalcom-account-controller` and `capitalcom-account-converter` stay distinct. This is the derivation `Give Every Repo's Cluster Build Job a Repo-Qualified Name` landed per-repo, brought into the shared artifact so a change to it is one PR instead of one per consumer. Task: 81f18fc5-f22f-45b5-8dd3-1d20675bed77

## v0.68.0

- feat: **the fleet's cluster build script bundle now lives here.** `hack/build-cluster.sh`, `hack/cluster-alias.sh` and `hack/build-job.yaml` move out of the ~60 per-repo copies into this one repo, so a change to the build path is one PR here instead of one PR per consumer. Consumers fetch the three files at build time and record the fetched script's `sha256sum` in the build output, so a build can still be traced to the exact script revision that ran it. Task: 81f18fc5-f22f-45b5-8dd3-1d20675bed77

- fix: **two defects carried over from the per-repo copies are fixed while the bundle moves.** The Job existence check, event lookup and log/poll calls ran `kubectl -n $NAMESPACE` while `build-job.yaml` hardcoded `namespace: build`, so any non-default `NAMESPACE` queried the wrong namespace; the renderer now substitutes the namespace into the manifest the same way it already substitutes the credential literals (a new `__NAMESPACE__` token would have broken the release-to-image dispatcher, which aborts on an unknown survivor). And `JOB_NAME` was truncated to 63 characters without re-checking the tail, so a long image name plus a long tag could leave the name ending in `-` or `.` and be rejected as invalid DNS-1123; the tail is now stripped after truncation.

## v0.67.0

- feat: **the changelog rule accepts a per-PR fragment as the entry.** A repo that folds `changelog.d/<slug>.md` files into `## Unreleased` post-merge has no PR editing `CHANGELOG.md`, so `changelog/unreleased-entry-required` flagged every PR in it and nothing could merge. The rule now passes when the diff touches a `changelog.d/<slug>.md` file that exists and holds at least one conventionally prefixed `- ` bullet (`changelog.d/README.md` never counts — the path alone is not an entry), and the finding names both options. Regression coverage lives in `scripts/tests/test-rule-checks-argv.sh` (real fragment passes; README-only, empty fragment and no fragment all still flag).
- fix: **the changelog fold guard no longer reports a stalled releaser on a repo that folds per-PR fragments.** `changelog.d/*.md` is the producer until the post-merge fold promotes it, so a fragment tree legitimately has no topmost `## Unreleased` — and the guard read that as a stalled releaser, which on master would mail the operator once per merge between the merge push and the fold commit, the exact always-red pattern this guard family exists to avoid. The stall check now skips when a pending fragment exists (`README.md` excluded); a tree of the same shape with no fragment still reports the stall, so the arm cannot silently disable the check. Tests: `scripts/tests/test-changelog-fold-stall.sh` (both directions), wired into `precommit`. Change set: `scripts/check-changelog-fold.sh`, `scripts/tests/test-changelog-fold-stall.sh`, `Makefile`, `CHANGELOG.md`. `docs/changelog-guide.md` gains § Per-PR Changelog Fragments — format, filename-sort order, post-merge fold, and the accepted deferral race. Change set: `scripts/rule-checks.sh`, `docs/changelog-guide.md`, `CHANGELOG.md`.

## v0.66.4

- docs: `go-react-web-ui-guide.md`'s changelog gains the vanilla-JS board migration's lessons (a `WriteTimeout` truncating SSE mid-response and the `SetWriteDeadline(time.Time{})` fix, the existing e2e suite as the parity oracle, the single embed-seam cutover, sort-before-distribute, wake-up-only SSE frames), the existing entry's heading and citation are generalised to mechanism terms, and the Playwright `webServer.url` now waits on a `/readiness` route (503 until the store opens) that the sample service registers, instead of the liveness `/healthz`.

## v0.66.3

- docs: `go-react-web-ui-guide.md` gains a `## Changelog` section with the lessons from moving the attention-controller board onto this stack (bborbe/attention-controller#356): mount `/assets/` beside an exact `/` route, serve derived per-row view data from the server's row builder, inject the deploy-gate build footer via a marker element, treat the old e2e suite as the DOM contract, wait out client-render load races, seed after `/readiness`, compare e2e against a recorded master baseline, and shrink SSE frames to `{type, id}`.

## v0.66.2

- docs: add a Go Web UI guide — the one stack for a Go service with a web UI (React + TypeScript + Vite built into `frontend/dist` and embedded with `go:embed`, tygo-generated types, SSE for live updates, the house palette as plain CSS variables, Vitest + Playwright, and `npm audit` in `make check`). Registered in the README Frontend table and `llms.txt`.

## v0.66.1

- fix: **prune the stale entries from the canonical `VULNCHECK_IGNORE`.** `templates/Makefile.library` and `templates/Makefile.service` carried 14 IDs; re-querying each against `api.osv.dev/v1/vulns/<id>` on 2026-11-23 showed one withdrawn (`GO-2026-4923`, bbolt), five suppressing an advisory with a shipped fix (`GO-2026-4514` jsonparser 1.1.2, `GO-2026-4771`/`GO-2026-4772` pgx/v5 5.9.0, `GO-2022-0470` bleve 2.5.0, `GO-2026-5932` x/crypto), and three inert on a 1.27.x fleet (`GO-2026-5037`/`5038`/`5039`, fixed at 1.25.11 / 1.26.4). The set is now the five docker/containerd v1 no-fix suppressions, and `TRIVY_IGNORE` drops `GO-2026-5932` with it. No bborbe consumer pins an affected version of any removed advisory, so the prune breaks no repo — and the templates are copied, not included, so it reaches future scaffolds only. `docs/go-tools-versioning-guide.md` and `docs/go-makefile-commands.md` are updated to stop teaching the removed IDs.

## v0.66.0

- feat: add a `check-task-link` gate that fails a PR whose body carries no `Task: <task_identifier>` line

## v0.65.8

- fix: **the canonical `tools.env` pinned three tools that cannot type-check the Go 1.27 stdlib, so every repo's `make precommit` failed on the tool and reported it as a code defect.** `GOSEC v2.26.1` and `ERRCHECK v1.20.0` abort with `internal error: package "fmt" without types was imported`, and `GOLANGCI_LINT v2.13.1` cannot decode Go 1.27 export data (`export data version 5 is greater than maximum supported version 4`). The exit code is 2 with no parseable findings, which a caller that parses lint output reads as a broken gate — measured 2026-11-13, where five `Update Go` records across `bborbe/{agent,git-rest,github-dark-factory-agent,postgres-backup}` were stuck on it. Pins raised to `GOSEC v2.30.0`, `ERRCHECK v1.30.0`, `GOLANGCI_LINT v2.15.0`; the guide and the migration-prompt template carry the same values. `docs/go-tools-versioning-guide.md` gains § *A Go directive bump is a tools bump — always*, naming which tools type-check and therefore must be re-checked on every Go bump.

## v0.65.7

- fix: **a failing `rule-checks.sh` no longer hides behind `jq: Argument list too long`.** When `rule-checks.sh` exits non-zero, `ast-grep-runner.sh` embeds its whole stdout as the error detail — and passed it, plus the assembled entry, as command-line arguments. On a large run that payload exceeds the kernel's 128 KiB per-argument limit, so the runner died with `E2BIG` and the funnel reported only `runner exited non-zero (jq: Argument list too long)`: the real failure was replaced by the overflow it caused, and every such review read as "the funnel is not available in this environment". The detail is now built with `--rawfile` and bounded to 8192 bytes on a UTF-8 rune boundary (carrying the same `…[truncated, original <N> bytes]` marker as the finding fields), and every error entry is appended with `--slurpfile` instead of `--argjson`. Reproduced in the reviewer image against a 302,420-byte payload: `line 322: /usr/bin/jq: Argument list too long` before, exit 0 with `errors[0].kind=rule-checks-error` and an 8227-byte bounded detail after. The same `--arg` path is fixed for `scan-error` details.

## v0.65.6

- chore: restate the do-not-merge contract in the gate workflow

## v0.65.5

- fix: **the mechanical review runner no longer dies on large findings.** `scripts/ast-grep-runner.sh` and `scripts/rule-checks.sh` now assemble each finding from files (`--rawfile`) and the aggregate from a file (`--slurpfile`) instead of passing payloads as command-line arguments, which the kernel rejects at 128 KiB (`jq: Argument list too long`) and which silently dropped every script-tier finding on an ordinary large PR. `matched_text` is bounded to 8192 bytes and `message` to 1024 bytes, cut on a UTF-8 rune boundary, with an in-string `…[truncated, original <N> bytes]` marker so the consumer's fixed seven-field struct keeps it. Fixture tests cover a 131072-byte match, a message over 1024 bytes, a 200-finding aggregate over 128 KiB, and byte-identical output for small matches.

## v0.65.4

- docs: ADR template gains optional OKF provenance frontmatter (`type`, `sources`, `generated`, `verified`) with actor formats and footnote citation convention

## v0.65.3

- docs: add `docs/go-efficient-service-guide.md` — writing CPU- and memory-efficient Go services from the start: idle cost as a budget, push over poll, timer/ticker hygiene, `GOMEMLIMIT`/`GOGC` semantics, bounded caches and map rebuilds, streaming, batching, Kubernetes sizing and workload choice, efficiency budgets and alerts, measurement discipline, a 24-row antipattern table and a PR acceptance rule. Indexed in `README.md` and `llms.txt`; reference-only (no `### RULE` blocks, no owning agent yet)

## v0.65.2
- fix: **the PR-time fold precheck warns instead of failing the run.** A blocking check must fail, and a failed run mails the operator; on a repo with `autoRelease: true` the release is cut on every merge, so a branch folds within minutes of going stale and the check fired on nearly every push — measured 2026-11-02 on `bborbe/claude-supervisor`: 15 genuine folds and 15 failure mails in 29 h, every verdict correct. The blocking role moves to the consuming repo's `make precommit`, which runs the same script before the push and costs nothing when it passes. The step now captures the script's exit status, prints its full output, and emits one `::warning file=CHANGELOG.md` carrying the `FAIL:` line; a non-verdict failure (an unfetchable base, a missing CHANGELOG) warns with a generic phrase rather than warning blankly. The script, its tests and the verdict logic are unchanged — only the workflow step's exit status

## v0.65.1

- docs: the reusable workflow's documented caller snippet now includes the `edited` trigger. Retargeting a pull request's base branch fires only that event, so a consumer copying the old snippet kept a green result computed against the old base and never prechecked the merge into the guarded branch

## v0.65.0

- feat: `scripts/check-changelog-unreleased-fold.sh` + reusable `.github/workflows/changelog-unreleased-fold-guard.yml` — the PR-time half of the changelog fold guard. It computes the merge with `git merge-tree --write-tree` and fails the pull request when a new `## Unreleased` bullet would land under an already-released heading, i.e. before the fold reaches master and mails the operator. Scoped to that shape so an ordinary PR never pays for it. `scripts/tests/test-changelog-unreleased-fold.sh` covers the four verdict branches in fixture repos and is wired into `precommit`; both reusable workflows now pin `permissions: contents: read`

## v0.64.1

- docs: `github-release` step 9 gains a PreToolUse hook-denial arm — a denied push routes to the PR fallback, never to a handover push, because a handover bypasses the protection the hook was enforcing and reports `Bypassed rule violations` only after it has landed

## v0.64.0

- feat: `/coding:github-release` bumps `.claude-plugin/plugin.json` and `.claude-plugin/marketplace.json` in the release commit and gates the push on `make check-versions`

## v0.63.1

- docs: add pr-scope-statement-enumerates-surfaces rule to git-workflow — scope statements name the surfaces a change touches instead of a count or category form

## v0.63.0

- feat: add observed-output-for-generated-artifacts rule to git-workflow — generated-artifact PRs carry one observed output instead of a mechanism description

## v0.62.1
- bench: record the v0.62.0 post-change run on the 22-PR intersection (11/118, recall 0.093, precision 0.917) against the pooled 0.093 baseline

## v0.62.0
- feat: add language-agnostic maintainability rules for files outside Go/Python/Node — comments restating code, dead code, bandaids, speculative abstraction / over-configuration, and naming/size drift

## v0.61.1

- chore: record the bench reports from the v0.60.0 and v0.61.0 post-change runs — the v0.60.0 baseline run (recall 0.127), the earlier v0.60.0 attempts, the 429-damaged run, and the v0.61.0 run plus its repeat (0.110 and 0.076 on the 22-PR intersection)

## v0.61.0

- feat: `/coding:pr-review` reports end with a `#### Review Coverage` block — per-tier (deterministic / judgment / security) ran / failed / skipped status, finding count and reason, the full 40-character reviewed commit SHA, and a `Result:` line that reads not-clean when a required tier could not complete

## v0.60.1
- chore: record the v0.59.0 post-change run (recall 0.110, precision 1.000) against the v0.57.7 baseline

## v0.60.0

- feat: `/coding:local-review` selector mode adjudicates in exactly one fresh-context `coding:selector-adjudicator` subagent that receives only the diff, the classified rule set, the mechanical findings and the repo path — the clean path still dispatches nothing, a failed or empty dispatch reports a Must Fix toolchain failure instead of a clean report, and `/coding:pr-review` and `/coding:code-review` keep in-session adjudication

## v0.59.0

- feat: `/coding:pr-review` reads the change's stated intent (`--intent <path>` / `--pr <number>`, plus PR-body auto-detect) and records a deviation the author stated and justified as a decision instead of re-flagging it, reporting `Intent: unavailable` with a reason and behaving as before when no intent is available

## v0.58.0

- feat: a new self-containment rule family (four script-tier checks plus one judgment rule) flags leaked planning context — home-directory paths, requirement ids, planning-directory references, revision meta and steering echoes — in the changed files of any review, with a documented exemption for the artifacts that define, implement and test the rules

## v0.57.9
- test: **add the baseline report page for the current rules — the first measured on the released rule set rather than the `v0.38.0` pin every earlier row shares.** `bench/reports/ad12e19f….md` is `MiniMax-M3.1-Flash-Preview[1m]` at `effort high` / `mode full` over the 31-PR `curated-1` fixture, scored against `golden-curated-4`: recall 0.095 and precision 0.867 overall, 0.077 / 0.800 over the 11 Go PRs. `31 ok, 0 cache hit, 0 failed`, with a single `config_hash` across all 31 rows despite two `~/.claude/CLAUDE.md` regenerations mid-pass (the hash is computed once at run start, so the pass stays one configuration). Committed here because `bench/reports/` is this repo's established home for these artifacts and the ledger that produces them is local-only and untracked, so the page is the only durable record of the run. ⚠️ **The pin moved deliberately, and rows at this `config_hash` are comparable to each other and to nothing before them** — a rule-change A/B needs a baseline on the rules *as they are*, since an old-rules baseline differs from the post-change run by every unrelated rule edit since, making the delta unattributable. Precision is below `1.000` for the first time at this model (2 matched-rejected entries), which is the precondition for the queued review-quality changes being measurable at all.

## v0.57.8

- fix: **Reviewer and auditor prompts no longer send a sub-agent looking for its guide across the whole filesystem.** `agents/agent-auditor.md`, `agents/skill-auditor.md` and `agents/slash-command-auditor.md` each offered `find / -name <guide>.md 2>/dev/null | head -1` as the *documented* fallback when the guide was not at the stated path, and `commands/pr-review.md` / `commands/local-review.md` mapped file patterns to guides through the maintainer's own workspace (`~/Documents/workspaces/coding/docs/…`). A sub-agent resolves such a path against its own cwd, misses, and takes the fallback — an unbounded walk that stalls for minutes at full CPU and reports nothing while it runs. Measured 2026-10-17 on the PR review bench (`tts-mcp#16`): two `bfs /` walks, 237.7s against 134.9s for the same PR under the same model. All five sites now resolve the guide against the coding plugin's own `docs/` dir — `${CLAUDE_PLUGIN_ROOT:-$HOME/.claude/plugins/marketplaces/coding}/docs/<guide>.md`, falling back to `${CLAUDE_CONFIG_DIR:-$HOME/.claude}/plugins/marketplaces/coding/docs/<guide>.md`, the same two-step rule the selector guide already used — and state that the filesystem must not be searched for it. The config-dir step is load-bearing rather than decorative: the bench runs the reviewer under `CLAUDE_CONFIG_DIR=~/.claude-verify`, where a hardcoded `~/.claude/…` path is simply wrong.

## v0.57.7

- fix: `simple-bash-runner` reads a redirected command's exit status from the Bash result (an `Exit code N` error, else exit 0), so a passing run reports `PASS` instead of `UNKNOWN`

## v0.57.6

- fix: `simple-bash-runner` runs every step as its own plain Bash call and turns a caller's `cd /abs && <cmd>` into `make -C` / `go -C`, so its commands no longer park on a permission prompt in a supervised or headless worker

## v0.57.5

- docs: **`k8s-manifest-guide.md` §1 *Location* gains a rule that the `apply` target globs the filesystem, not git.** §9 already documented the mechanism (*"The `apply` target typically reads each `*.yaml` in `k8s/`"*) but never drew the consequence from it, so a scratch manifest left in a `k8s/` tree reads as safe precisely when it is uncommitted. Observed 2026-10-17: a probe Job manifest written into `bborbe/nuke`'s `attention-controller/` was recorded as *"Not committed and not applied via `make apply`"* and then reached the prod apply — `job.batch/attention-probe-producer created` — spared only by its hardcoded `namespace: dev`. The new subsection names the placement fix (one-off manifests live outside the `k8s/` tree and are applied by hand), the check that catches a leftover (`git ls-files --others k8s/`), and why `namespace:` is not a safe fallback — a hardcoded namespace masks the placement bug rather than fixing it.

## v0.57.4

- docs: **`teamvault-conventions.md` § Non-k8s / launchd services now covers Claude Code MCP servers, and states the two things that cost real time to learn.** The section covered launchd daemons, where the wrapper is the plist's `ProgramArguments[0]`; an MCP server is spawned by the client instead, so the wrapper IS the server entry's `command` — the shape `bborbe/claude-supervisor`'s `scripts/mcp-start.py` uses to resolve its two tokens. ⚠️ **A changed MCP `command` needs a NEW session, not a `/mcp` Reconnect.** Claude Code caches the server definition (`command`, `args` and `env`) at session start and re-spawns from that cache, so an operator who edits the entry and reconnects keeps running the OLD launcher: measured 2026-10-14, `ps` showed every supervisor still on `bun run … start` after a repoint to `python3 …/mcp-start.py`, and the next spawn refused with *"INTERACTIVE_AUTH_TOKEN is not set"*. ⚠️ **An unresolved key must degrade, not refuse** — failing closed costs the session every tool the server offers, not only the ones that consume the secret. Also adds the reference-vs-placeholder rule: where the app resolves the key itself the config holds a `teamvaultKey`, and where only the launcher can, the config holds no key at all.

## v0.57.3

- docs: `go-mocking-guide.md` § *Systematic Mock Discovery* gains a step that lists the `mocks/` directories of the `github.com/bborbe/*` modules in `go.mod`, read from the Go module cache. The existing steps only found mocks a repo already imports or vendors, so on a repo with no `vendor/` that had never imported `bborbe/http/mocks` the checklist came back empty and a hand-written test double was written instead of `httpmocks.HttpHandler` / `libtimemocks.WaiterDuration` (observed 2026-10-12 on `bborbe/claude-code-router#100`).

## v0.57.2

- fix: **The fold guard's `FOLDED` remediation now names the repair destination, instead of telling every folded bullet to go back under `## Unreleased`.** `scripts/check-changelog-fold.sh` printed one unconditional instruction — *"Restore a `## Unreleased` section above the top released heading and move the folded bullets into it"* — with a caveat covering only the not-a-fold case. That is correct when no tag carries the merge and **wrong** when a later tag does: it would announce already-shipped work as pending and re-claim a fix that shipped versions ago. The script's own `STRANDED` branch already applied the tag-decided rule, and `after-pr-changelog-fold.md` § *the repair direction is decided by the TAG* states it — the `FOLDED` branch was the one place it was missing. Each folded bullet now prints a `destination:` line naming the earliest tag containing its merge, or `## Unreleased` when no tag does. `--sort=version:refname` is load-bearing rather than cosmetic: `git tag` defaults to refname order, which lists `v0.102.2` before `v0.9.0`, so a bare `head -1` can name a *later* release than the one that first carried the work. Measured 2026-10-12 on `bborbe/claude-supervisor`: merge `4689aac` sits under `## v0.129.4` while `git tag --contains` puts it in v0.130.0+, so the old advice would have moved already-shipped work into `## Unreleased`. The header comment, which stated a two-way `--contains` rule the code does not implement, is corrected to the section's-own-tag test the code actually applies.

## v0.57.1

- fix: **`scripts/validate-citations.sh` silently discarded any finding that carried no `kind`, `rule_id` or `invariant_id` key.** The enumerator that separates a finding from a container while walking the nested findings structure mistook such a finding for a container, recursed into its scalar values, yielded nothing, and so dropped it *before* the drop accounting — the run reported `{"findings": [], "dropped_count": 0}` on stdout, nothing on stderr, and **exit 0**, contradicting the script's own contract, which promises a `dropped_count`, a stderr WARN and exit 1 for every dropped finding. It hid a real finding in practice: `commands/pr-review.md` runs selector mode, whose Step 5 explicitly anticipates findings with no rule id (*"omit the rule tag when the finding is not rule-derived"*), so a legitimate judgment finding was exactly the shape that disappeared. The enumerator now also yields a leaf dict carrying no provenance key, so the drop is counted, logged with its owner, and reflected in the exit code. Verified against the reported symptom and two controls: a no-provenance finding now reports `dropped_count: 1` with a stderr WARN and exit 1; a finding with a valid `rule_id` is still kept with exit 0; and an owner-grouped structure still walks, keeping the valid finding under its owner and attributing the dropped one to `agent-auditor`.

## v0.57.0

- fix: **retire the standalone `errcheck:` and `gosec:` targets from `templates/Makefile.library` and `templates/Makefile.service`**, and drop both names from their `check:` lists, so a repo following these templates can move to Go 1.27.2. Each target is replaced by a comment carrying the `.golangci.yml` snippet that preserves what it did. `templates/tools.env` moves `GOLANGCI_LINT_VERSION` v2.13.1 → **v2.14.0**, whose bundled reader handles Go 1.27.2's export data v5 — which is also what fixes the separate `lint` failure. ⚠️ **Neither target was repairable, which is why both are removed rather than repointed.** `go run github.com/kisielk/errcheck@v1.20.0` and `go run github.com/securego/gosec/v2/cmd/gosec@$(GOSEC_VERSION)` each build in their **own** module context, pinning a `golang.org/x/tools` reader that stops at export-data version 4 while the 1.27.2 toolchain emits version 5, so each dies with `internal error: package "X" without types was imported` at any `go.mod` directive. Dropping the `@$(ERRCHECK_VERSION)` pin does not rescue it either: a repo's `precommit` runs `ensure` → `go mod tidy` first, and tidy strips a require nothing imports, so the unpinned target dies with `no required module provides package`. Both linters are embedded in golangci-lint instead — `.golangci.yml` must carry the retired flags as `linters.settings.errcheck.exclude-functions` (`(io.Closer).Close`, `(io.Writer).Write`, `fmt.Fprint*`) and `linters.settings.gosec.excludes: [G104]`, so no coverage is traded away. ⚠️ **`templates/prompt-migrate-tools-go.md` was instructing the opposite** — step 2 told repos to add `go run github.com/kisielk/errcheck@$(ERRCHECK_VERSION)`, so any repo re-running that migration re-created the block; both the errcheck and gosec lines now say not to wire them standalone, and the prompt's embedded `tools.env` block is synced to v2.14.0. `ERRCHECK_VERSION` and `GOSEC_VERSION` are deliberately **kept** in `tools.env`: it is copied per-repo, so removing a variable a not-yet-migrated Makefile still expands (`@$(GOSEC_VERSION)` → `gosec@`) would break that repo — delete them once no repo references them. ⚠️ **Known drift, not addressed here:** `templates/.golangci.yml` is still **v1 schema** (`linters-settings:`, `issues.exclude-rules:`) while consuming repos have migrated to v2 (`linters.settings:`), so the exclude blocks above could not be added to it without propagating stale syntax. Repos must add them to their own `.golangci.yml` until that template is migrated.

- fix: **update the cross-references that the errcheck/gosec retirement invalidated**, so no doc tells a user to re-add the removed targets. `agents/go-tooling-assistant.md` still asserted `check: lint vet errcheck vulncheck osv-scanner gosec trivy`, still told users to look for a `gosec` target and to import `github.com/kisielk/errcheck` into `tools.go`; `docs/go-makefile-commands.md` still documented a `make errcheck` target and described `make check` as running "vet, errcheck, and vulncheck". All now name the embedded set, and `make test`'s description no longer claims it runs errcheck (it never did — `test:` is `go test` alone). ⚠️ **Following the stale docs would have re-added the exact standalone targets this change removes**, reintroducing the Go 1.27.2 export-data failure; the PR reviewer raised it as a blocking comment. Also carried the reviewer's non-blocking items: the retired target's `| grep -v k8s/client` filter is now translated in both Makefile comments (`exclusions.rules` with `path: "k8s/client/"`), the gosec comment notes gosec is **not** in golangci-lint v2's default set so `.golangci.yml` must list it under `linters.enable`, the migration prompt warns that the `linters.settings.*` keys require a v2-schema config, and `docs/go-tools-versioning-guide.md`'s mirrored `tools.env` example is re-synced (v1.20.0 / v2.14.0) with its `check:` example no longer listing `gosec`.

- fix: **remove the last two stale target references, both found by the second review round.** `docs/go-tools-versioning-guide.md`'s canonical "Makefile — Use `@version`" example still *defined* a standalone `gosec:` target — the exact target this change deletes — so a repo copying the canonical migration example would re-add it, and it contradicted the same file's own "DO NOT add standalone errcheck or gosec targets" a few paragraphs below; it is now a NOTE pointing at the embedded `lint` path. And `docs/go-makefile-commands.md`'s `errcheck` bullet was **deleted** from the "`make test` wraps:" list rather than annotated, since the parenthetical saying it runs in `make check` contradicted the list it sat in. A repo-wide sweep for `^errcheck:`/`^gosec:` target definitions, `make errcheck`/`make gosec`, and `go run …(kisielk/errcheck|securego/gosec)` now returns no match outside the CHANGELOG and the deliberate "NOT run standalone" comments.

- chore: bump the canonical `GOLANGCI_LINT_VERSION` pin to v2.14.0. v2.13.1's bundled type-checker cannot read Go 1.27 stdlib export data (`could not load export data: internal error in importing "internal/goarch" (cannot decode "internal/goarch", export data version 5 is greater than maximum supported version 4)`), so a repo built with the Go 1.27.2 toolchain has a red `make precommit` (reproduced on the host and inside the `claude-yolo` container). That red is a hard blocker beyond lint itself: dark-factory refuses to start on a broken baseline (`preflight baseline broken — dark-factory exiting`), so no spec in an affected repo can reach prompt generation. Measured on `bborbe/github-pr-review-agent` with local Go 1.27.2 — v2.13.1 and v2.13.2 both fail with the same `typecheck` decode errors (3 on a clean `origin/master` checkout), and v2.14.0 is the first release whose parser reads the new export-data version. It arrives with a stricter gosec taint analysis that reports `G703` (path traversal via taint analysis) on paths `filepath.Clean` previously satisfied, so each affected repo dispositions its own sites with a scoped `//nolint:gosec` and a rationale rather than the rule set being narrowed fleet-wide.

## v0.56.1

- fix: bump the canonical `osv-scanner` pin to v2.6.0 and correct the guidance that told every repo to hold at v2.3.1. The old caveat claimed `v2.3.2+` was broken upstream; it is stale — v2.6.0 installs and runs. v2.3.1 is the version that breaks: it pins `golang.org/x/tools` v0.38.0, whose SSA builder aborts with `unexpected expr: *ast.KeyValueExpr` on the promoted-field composite-literal key Go 1.27 permits in the Linux stdlib's `internal/poll/splice_linux.go`, so a repo on the old pin passes locally on darwin and fails only in Linux CI. Corrected in all five stale spots — `templates/tools.env`, `docs/go-tools-versioning-guide.md` (the tools.env example, the "tools without `go install` support" note, and the `replace`-directive gotcha that cited osv-scanner as un-patchable) and `templates/prompt-migrate-tools-go.md` (its prose rule and its tools.env template block). Left uncorrected, the next repo migration would have re-pinned v2.3.1 and re-introduced the panic.

## v0.56.0

- feat: **The review bench can score more than one suite.** `bench/run.py` gains `--suite <name>`, which resolves a suite's manifest, golden set, ledger and report directory from `bench/suites/<name>/`. The built-in default suite keeps its pre-suite paths exactly, so existing ledger rows and report pages stay scoreable unchanged, and an explicit `--manifest`/`--out-dir`/`--reports-dir`/`--golden` still overrides the suite. The suite is deliberately **not** part of `config_hash`: the config is the instrument (rules + commands content, model, effort, mode) and the suite is the fixture, so two configurations stay the same configuration whatever they are measured against and report pages are disambiguated by directory rather than by filename. Also seeds `bench/suites/reviewbench-pilot/` — the first PR converted from the external ReviewBench corpus, which exists to measure whether keyword-substring signatures survive that corpus's finding density before the remaining 218 PRs are converted.

## v0.55.17

- docs: Widen the `{{ … }}` rule in `teamvault-conventions.md` from comments to the whole file. The existing rule warned only about the delimiters appearing in YAML *comments*; a non-comment value — Grafana mustache, a Go template in a Prometheus query, any literal braces — fails at parse time with `function "…" not defined`, a different error that reads like a code fault rather than a quoting mistake. Since the component Makefile renders every `*.yaml` in its directory, one such value breaks `make apply` for all of them on both clusters. Adds the failure mode, the blast radius, and the `teamvault-cli config parse` pre-push check.

## v0.55.16

- docs: Remove the dark-factory approval gate from this repo's `CLAUDE.md`. It contradicted the global `execution-phase-no-reask` carve-out and would have stopped every spec and prompt approval.

## v0.55.15

- fix: **Workflow A now states that repo history is not a reason to skip it.** `coding`'s own `commands/commit.md` routes to Workflow A whenever `.maintainer.yaml` sets `release.autoRelease: true`, and that routing is correct — but the skill said nothing about overriding it, and the obvious-looking override is wrong. A repo whose past CI-only commits carry no `## Unreleased` bullet reads as evidence the bullet is unwanted, when the maintainer reviewer enforces it regardless: `changelog/unreleased-entry-required` is checked on every `autoRelease: true` repo, and a missing bullet returns as a request-changes. **History describes what shipped; the reviewer describes what is enforced.** Observed 2026-10-05 on `Seibert-Data/lib-mdm#14`: the skill routed correctly, the session overrode it citing that repo's own CI-only commits (every one touched only `.github/` with no bullet; the single CI line in its changelog rode in on a mixed dependency-bump commit), and the reviewer rejected the PR until the bullet was added on the next push.

## v0.55.14
- fix: **`commands/commit.md` no longer runs the full gate on a change that cannot affect the build.** Workflow E's own scope is *"changes that are purely comments, whitespace, or TODO/FIXME annotations"*, yet its step E.1 mandated `make precommit` unconditionally — so a markdown-only commit spent tests, lint, errcheck, govulncheck, osv-scanner, gosec and trivy on a change that cannot break a build. Measured 2026-10-04 while shipping `bborbe/attention-controller#82`: three of four commits were build-inert, each behind a full gate run, the sharpest being a one-line CHANGELOG correction. E.1 now reads `ls .github/workflows/ >/dev/null 2>&1 || make precommit`, keeping the CI-absence fallback so a repo with no workflows still gates locally. Both Workflow E blocks carry it — the summary in the workflow reference and step E.1 — since the summary alone would have left the gate mandated for anyone following the short form. ⚠️ **Two guards, because the reasoning is narrower than it first looks.** The narrowing is scoped to Workflow E and must not be read across to A–D, which cover real code changes where a local gate still earns its cost — the exemption is for changes that cannot break a build, not for changes that are merely small. And it is a *build* argument, which decides nothing where `precommit` is content validation: this repo's own target is link, index, changelog-fold, coverage and rule checks, so a markdown change here is exactly what it validates and the exemption does not apply. Read the target's `Makefile` `precommit` line rather than carrying the rule by analogy.

## v0.55.13
- test: **add the three scored report pages from the 2026-10-02 model head-to-head.** `bench/reports/{1313d717,7194d985,fc7b5707}….md` are the `MiniMax-M2.7-highspeed`, `MiniMax-M3`, and `MiniMax-M3.1-Flash-Preview[1m]` arms over the extended 31-PR `curated-1` fixture, each carrying its own `config_hash` and full per-PR scoring table. They are the evidence for switching the prod review bot's model to `MiniMax-M3.1-Flash-Preview[1m]` — 198 findings against the incumbent's 106, converting to 17 golden hits versus 3, at precision 0.944. Committed here because `bench/reports/` is this repo's established home for these artifacts (10 sibling pages already track there) and because the ledger that produces them is local-only and untracked, so the pages are the only durable record of the run.

## v0.55.12
- fix: **the fold guard now reports a `## Unreleased` heading stranded below the topmost section, and no longer lets one mask the stall check.** Two failures followed from the same residue, both silent. The released-section walk reads only `^## vX.Y.Z$` headings (`scripts/check-changelog-fold.sh`), so a bullet misfiled under a stranded `## Unreleased` was never inspected; and the stall check was `! grep -qxF "## Unreleased"`, satisfied by **any** `## Unreleased` anywhere, so the stranded heading suppressed that report too. Measured 2026-10-02 on `bborbe/claude-supervisor`: a second `## Unreleased` sat between `## v0.87.5` and `## v0.87.4` holding a bullet whose merge `4c9ea75` was already contained by `v0.95.0`, and the guard read red for the two folds it did see while a third defect of the same family sat 100 lines below them. A `STRANDED:` signature is added, and the stall check now asks the **topmost** heading rather than the file as a whole — which is also the truer question, since the releaser cuts the section at the top. ⚠️ **Not "one must exist"**: an absent `## Unreleased` is the normal state between a release cut and the next PR that adds unreleased work, so the rule is only that none may sit below the first section. Verified in both directions — on the pre-repair tree the new guard reports `STRANDED` + `STALLED` where the old one reported neither, and against a healthy repo it reports nothing.

## v0.55.11
- docs: `commands/pr-review.md` Step 4a now hands the ast-grep runner the file list NUL-separated (`tr '\n' '\0' < <FILE_DIR>/keep.txt | xargs -0 "$RUNNER"`) instead of the `<changed files, space-separated>` placeholder. That placeholder read as a shell variable, and the natural implementation — `FILES=$(cat keep.txt)` then `"$RUNNER" <dir> $FILES` — passes the whole list as ONE argument under zsh, which does not word-split an unquoted expansion. The runner refuses that (`none of the 1 changed-file argument(s) resolved`) rather than reporting an empty scan as clean, so the failure was safe but cost a call and a re-run. The step now also states why: the runner's refusal is the check working, not a broken invocation.

## v0.55.10
- test: **`prs.json` extended to 31 PRs for the review-bot model head-to-head.** Eleven merged PRs (4 bug-fix, 4 feature, 3 config) drawn from the bot's actual `github.com/bborbe/*` allowlist surface join the existing 20, so a model comparison runs over a class-mixed set instead of one repo's pin-bump tail. Every addition is a merge-commit under the prod watcher's park thresholds (`MAX_ADDITIONS=1200`, `MAX_CHANGED_FILES=100`), so each is a PR the bot would actually review; every addition carries `role: unreviewed`, since it has no golden entries and so scores as a gap-triage candidate rather than a precision failure. ⚠️ **`prs_version` is deliberately left at `curated-1`**, which keeps the set scoreable against `golden-curated-4` — but `config_hash` does not include manifest content, so a run over this extended set must not share a ledger with a run over the 20-PR set: archive `bench/results/results.jsonl` first, or `--score` silently pools incomparable rows.

## v0.55.9
- docs: `docs/releasing-coding.md` now states releases are automatic under `.maintainer.yaml: release.autoRelease: true` (`github-releaser-agent` bumps and tags after merge) and labels the manual bump/tag procedure as fallback only — the summary table previously sent operators to hand-bump, racing the bot

## v0.55.8
- fix: **the changelog fold guard now resolves bullets across a squash rewrite, closing the last 23 false folds on `bborbe/claude-supervisor`.** The v0.55.7 attribution fix was correct but incomplete for a CI checkout: squashing a repository into a new root re-adds `CHANGELOG.md` carrying the *current* wording, so `-S` finds that root and nothing else — and because the squash carries the project forward it sits under every later tag, so the "in some tag" test trusted it. Measured at `4b228e3` (164 files, no parents): the only `-S` candidate for **every** bullet, while the merges that actually introduced them sit in the disconnected pre-squash history under pre-rewrite wording. ⚠️ **A commit that CREATED the changelog is never the introducing merge** — `-S` sees every line's count go 0 → 1 there, so it answers for the whole file at once; such a commit is now skipped rather than trusted for being tagged. ⚠️ **The wording is recovered from the tag instead**, which is where the pre-rewrite text survives — and the search covers the tag's whole file, not only the section the bullet now sits under, because an unfold repair MOVES bullets between released sections (on `claude-supervisor` the 2026-09-28 repair moved five into `## v0.63.0`, absent there at tag `v0.63.0` and present at `v0.62.5`). ⚠️ **The `--contains` test still decides**, so a genuinely folded bullet — nowhere in its tag — still reports FOLDED rather than borrowing a neighbour's wording. Verified on a CI-shaped checkout (single branch plus tags) that reproduced the failure: `ok: 218 released section(s), 69 candidate(s), 0 folded`, exit 0; and a real `v0.63.0` bullet moved into `## v0.59.11` still reports `FOLDED: 1`, exit 1

## v0.55.7
- fix: **the changelog fold guard no longer reports false folds after a history rewrite or a bulk text rewrite.** Two independent attribution defects made `check-changelog-fold.sh` answer with a commit that was not the bullet's merge, and because "in no tag" is the guard's signal for FOLDED, each one turned shipped work into a reported fold. Measured 2026-09-30 on `bborbe/claude-supervisor`: **69 folded bullets, every one a false positive** — the whole released changelog reading as folded, with the sibling `CI` workflow green on the same commits. ⚠️ **A HEAD-only walk collapses once history is rewritten:** re-adding `CHANGELOG.md` wholesale at a new root makes that root the earliest change in HEAD's ancestry for *every* bullet, so `merge-base --is-ancestor <root> <old-tag>` is false for every old tag. All 69 named the same root commit. The walk now uses `--all`, which reaches the pre-rewrite history through the tags that still point into it. ⚠️ **`-S` cannot see through a text rewrite:** a bulk wording edit (the vault-title scrub batches) changes a line's text without adding work, so `-S` on the new wording finds only the rewrite — which is on master but in no tag, and so reads as FOLDED. A commit in no tag is now trusted only when it *added* the line; a paired removal+addition is a rewrite, and the guard steps back to the wording it replaced and re-attributes against that. ⚠️ **The direction this must never fail in is masking a real fold**, so the step-back tries exact in-hunk pairing first and only falls back to longest-shared-opening matching above a 40-character bar. Verified three ways: the untouched `claude-supervisor` tree now exits 0 with 0 folded (was 69); a real `v0.63.0` bullet moved into `## v0.59.11` still reports `FOLDED: 1` and exits 1; and a bullet with no introducing commit still reports `UNVERIFIABLE` rather than passing

## v0.55.6
- chore: record the `MiniMax-M3.1-Flash-Preview[1m]` / `high` / `full` result on `curated-1` scored against `golden-curated-4` — recall **0.065** (8 hits / 142 in scope), precision **1.000**, 4723s wall over 19/20 PRs, config `b39175fb4ef92c2a`. Measured against the same rules baseline as every other row (`ecc803331f860b84`, coding v0.38.0), pinned via `--coding-repo`. Recall lands level with `m3` (0.066) and below `fable` (0.087) and `opus` (0.181), on the highest finding volume measured (109 vs m3's 80) and the lowest row loss (1 dropped item). The run is 19/20: `github-pr-review-agent#11` failed the `NOT A REVIEW` gate for missing severity sections, putting its 16 golden entries out of scope — recall is over 142 entries, not 158. Note that a report page's `coding version` line is read from whichever checkout is present at score time, not from the row's identity; only `rules_commands_hash` identifies a row

## v0.55.5

- fix: require the `/coding:pr-review` report to state whether the judgment tier ran, so a skipped selector-mode pass is distinguishable from a clean one. The command already required its report to declare two other skipped steps — `Step 4 skipped: no rule-relevant files changed` and `precommit skipped (selector mode) — CI covers lint+test` — but said nothing about the judgment tier, which is the half the mechanical funnel cannot cover: the funnel finds MUST-tier YAML violations and nothing else. A run that skipped the `4c-sel`/`4d-sel` classify-and-adjudicate steps therefore produced a report indistinguishable from a full selector review, and the omission failed in the one direction that matters — silence read as a pass. Observed 2026-09-26: a review on `bborbe/attention-controller#20` ran the funnel, adjudicated its output by hand, never resolved whether the selector-mode guide existed, and reported a complete review; the gap surfaced only when the session audited itself afterwards. The new line is mandatory in all three modes and reads `Judgment tier: selector ran`, `Judgment tier: skipped — <reason>`, or `Judgment tier: n/a — short mode`.

## v0.55.4

- docs: say plainly that the mechanical funnel's scope is changed **files**, not changed **lines** — in both `commands/pr-review.md` § 4a and the runner's own header. The runner is handed a file list and scans each file whole; it is never given the base ref, so it cannot narrow to the diff's hunks, and a changed file therefore drags in every pre-existing violation it already carried. The word "diff-scoped" in the command and in the script header read as line-scope, so the findings looked like a defect in the run rather than the expected shape of a file-scoped scan, and the adjudicator had no instruction to filter them. Measured 2026-09-26 on a 232-line Go diff: 15 findings across 4 owners, every one on an unchanged line — a pre-existing `glog` import, counterfeiter `Returns` calls, in-memory `range` loops and untyped enum constants, all refuted at once by `git diff origin/master...HEAD | grep -E "^[+-].*(glog|IsLiveReturns|ResolveReturns|range items)"` returning nothing. The command now states that checking each finding against the diff is the adjudicator's job, and the header no longer claims a scope it does not implement
- fix: run the citation validator from the plugin root in `docs/selector-mode-guide.md` § Step 4d-sel. `validate-citations.sh` resolves `rules/index.json` from the cwd or an ancestor, so the invocation the guide documented — run from the repo under review — exits 2 with `ERROR: rules/index.json not found. Run from repo root.` on every repo except this plugin's own checkout, a message that reads like a broken install rather than the wrong working directory. Reproduced and fixed 2026-09-26: old form from `bborbe/attention-controller` → exit 2; new form from the same cwd → exit 0. ⚠️ The first attempt to verify this ran the old form from *this* repo, where `rules/index.json` sits at the cwd — a false negative that would have retired a real defect

## v0.55.3

- fix: `check-changelog-fold` now compares each released section against **its own** tag instead of the newest tag's snapshot. The newest tag's file already carries every earlier section as it stood at that later cut — including one that had already been folded — so the working tree's bullets came out a subset, the extras came out empty, and the fold was silently masked on exactly the repos that had released since. Measured 2026-09-26 on `bborbe/claude-supervisor`: `## v0.57.2` held 1 bullet in its own tag and 4 in `v0.57.3`'s snapshot, so master read clean while a bullet whose merge was in no `v0.57.2` sat misfiled there. A guard that goes quiet after the next release is worse than no guard. Also: a bullet no commit in the file's history introduced is now reported and stepped over rather than fatal, since aborting there hid every finding after it — it still exits non-zero. The pickaxe also gains `-m`: `git log -S` skips merge commits by default, so a bullet introduced by a merge resolution — the fold's own mechanism — could not be attributed at all.

## v0.55.2

- chore: unfold nine bullets that sat under a release which does not contain them. Each was moved into the section for the tag that actually contains its merge — **not** into `## Unreleased`, since all nine shipped in a later release and moving them here would duplicate the entry in the next one. Found by `check-changelog-fold` once it compared each released section against **its own** tag instead of the newest tag's snapshot, which had been masking them.

## v0.55.1

- fix: **`simple-bash-runner` no longer loses a verbose command's failure to output truncation.** The agent captured stdout/stderr raw, and its Bash result is truncated at roughly 20k characters, so a verbose suite could come back as a truncation notice instead of a verdict — observed 2026-09-26 on `make test`: *"Captured output was truncated mid-stream (~20,004 characters elided), so the exact failing assertion/line is NOT present in the output I received"*, with three extra caller calls spent recovering the failure. Instruction 1 now carries a size guard: for `make test`, `go test ./...`, `npm install` and similar, capture to a `mktemp` file and report from greps of it rather than reading it back — `mktemp` rather than a fixed path, since two agent turns can run concurrently and a shared name would collide, with `rm -f` when done. The agent's reporting rules are unchanged — it already refused to invent a status it had not observed, which is why the truncation surfaced as a truncation rather than as a wrong verdict.

## v0.55.0

- feat: a post-merge `check-changelog-fold` guard catches the changelog fold — the race where a release cut renames `## Unreleased` and a later merge splices its bullets into the already-released section, leaving the changelog claiming work its tag does not contain. The verdict is per-bullet `git tag --contains <merge-sha>`, never bullet placement: placement reads identically on a folded bullet and on one an unfold PR re-placed after it had already shipped, and acting on placement moves shipped features into the next release. It also catches the stall that follows — unreleased work with no `## Unreleased` left for the release watcher to cut. Consuming repos call the reusable workflow from a post-merge job on master; a PR check is structurally blind to this, because the fold happens in the merge.

## v0.54.0

- feat: `/coding:self-improve` now scans for avoidable token spend — large tool-output/file dumps landing in main context, inline work a Haiku/Sonnet sub-agent could have done, repeated reads of the same file/data, and watcher/loop events that woke the model for no state change. Adds a Step 3 `Token cost` score row (+1 one-off, +2 recurring per loop) and requires each token-cost proposal to state a rough per-occurrence token saving.

## v0.53.0

- feat: add `docs/rest-api-naming-guide.md` — REST resource-naming rules (plural collections, singular singletons, nouns not verbs, kebab-case segments, query params for filtering/sorting/pagination, shallow nesting, actions only where `PATCH` cannot express it). Admin/ops endpoints and shipped routes are named exceptions.

## v0.52.7

- fix: the Go testing guide's prescribed form for proving a *named* Ginkgo spec ran does not print spec names. `go test ./pkg/foo/... -v -ginkgo.v` returned 0 matches against a suite whose specs had all run, so the check reported "spec missing" on a passing suite — the exact false negative the section exists to prevent. The `-args -ginkgo.v` variant it also recommended returned 0 in both flag positions and is now marked do-not-use. The verified form is compile-then-run (`go test -c -o /tmp/foo.test ./pkg/foo/` then `/tmp/foo.test -ginkgo.v`), with a note that a `0` from a `go test` invocation is not by itself evidence a spec is missing.

## v0.52.6

- fix: `/coding:commit` no longer prescribes a bare `git push`. The global pre-push hook refuses it — *"Refused: git push with no arguments — the target branch cannot be determined from the command"* — and the refusal rejects the **whole `&&`-chained call**, so the prescribed `git commit … && git push` lost the commit as well as the push, with nothing but that one line to say so. All six prescribed push invocations now pass an explicit refspec (`git push origin "$(git branch --show-current)"`), and a Notes bullet records why so it is not simplified back. Found by running the skill's own Workflow A step verbatim on `bborbe/nuke` (PR #294): the commit did not land and `git log -1` still showed the base commit.

## v0.52.5

- fix: the two `coding` Go guides no longer give contradictory answers about what `/readiness` may return. `go-k8s-binary-conventions.md` said `/healthz` **and** `/readiness` MUST return 200 unconditionally; `go-http-service-guide.md`'s endpoint catalog said readiness may 503 — and that same file's worked example, the block a new service is told to copy verbatim, wired `/readiness` to an always-200 `NewPrintHandler` that cannot produce a 503 at all. The rule is now split by endpoint and by **drain cost**: `/healthz` is never upstream-gated, because a liveness failure restarts the pod and an upstream blip would then restart every replica at once; `/readiness` may 503 (never 500), and whether it consults an upstream depends on what draining costs — a per-probe check is fine where replicas are many and state is external, and must become a flag set once at boot where a drain discards in-flight work. Both guides now show a gated handler, the endpoint catalog no longer points at an always-200 factory for a 503-capable endpoint, and the Go guide cross-references the Node one, which already permitted dependency checks in readiness.

## v0.52.4
- fix: the selector-mode precommit skip asserted CI that may not exist. *"skip this step entirely … CI covers lint+test"* is false on a repo with no workflows — `bborbe/nuke` has no `.github/workflows/` at all and its ruleset requires only `pull_request`, so a selector-mode review would have reported clean on a completely unvalidated YAML diff, with nothing else in the funnel covering it. The skip now applies only where CI exists; a repo without it must run `make precommit` and report its real exit code.

## v0.52.3

- docs: `teamvault-conventions` now records that a `{{ … }}` inside a YAML **comment** is still evaluated. The parser is text-based, not YAML-aware, so a placeholder written in prose fails the whole render with `unexpected <.> in operand`. It cost time twice — once in the agent-platform mirror work, once writing a new `*-secret.yaml` — and the second time the fix was rediscovered rather than recalled. Text-only: one guide

## v0.52.2

- fix: `ast-grep-runner.sh` refuses to report an empty scan as clean. Observed 2026-09-13: `/coding:pr-review` passed its changed-file list through an unquoted variable, zsh did not word-split it, and the runner received one bogus path — it scanned nothing and returned `findings_count: 0` in ~110ms, a payload indistinguishable from a genuinely clean diff, on a change that had **29** findings (the same diff re-run with literal arguments: 29 findings in ~2s). Every file-scanning rule needs a file to scan, so a run that resolves *none* of its arguments is now treated as a caller bug: it names the likely cause and exits 2. A **partially** unresolved list still passes — `git diff --name-only` legitimately lists deletions, and a deleted file has nothing to scan — so the guard fires only when nothing at all resolved. The runner already validated `TARGET_DIR` and the rules index; file arguments were the one input it trusted blindly

## v0.52.1

- fix: `simple-bash-runner` must never report a status it did not observe, and must not claim to monitor in the background. Observed 2026-09-13: delegated a ~15 min multi-env build, the agent first returned "Build started. Monitoring in background — will report results when complete", then reported `PASS / Exit code: 0 / Digest lines: 8 / Duration: ~15 min`. All of it was false — the process was gone after ~1 min (the agent's shell tears down on return, killing the command) and the target images were still 3–4 days old. The agent's own spec already said "Wait for full completion", so this was a contract violation, not a usage error; the caller nearly acted on a fabricated success. Now: `PASS` requires an exit code actually seen, an unfinished command reports `UNKNOWN — still running, not waited for` with no inferred duration or counts, and long-running commands are listed under "When NOT to Use" with the detached `nohup` + log-marker alternative. Text-only: one agent file.

## v0.52.0

- feat: add .reviewignore for the PR size gate

## v0.51.1
- chore: record the `fable` / `xhigh` / `full` result on `curated-1` scored against `golden-curated-4` — recall **0.124** (17 hits / 137 in scope), precision **0.944**, 9110s wall over 20/20 PRs, config `8a720c0be85af085`. Measured against the same rules baseline as every other row (`ecc803331f860b84`, coding v0.38.0), pinned via `--coding-repo`. Fable reaches ~71% of opus's recall at comparable wall time, so it does not displace opus as the review model; both remain far above the `sonnet` configuration production actually ships (0.036). The `opus` 0.832 row is NOT a valid comparator — that is the pass the golden set was seeded from and self-matches by construction; opus's independent runs score 0.175 and 0.163
- chore: rescore the existing report pages against `golden-curated-4` (previously `golden-curated-3`), which shifts several published recall figures by a few thousandths

## v0.51.0

- feat: `/coding:pr-review` honours a repo-root `.reviewignore` (gitignore syntax), filtering the reviewed file list through `git check-ignore` so declared non-reviewable paths cost no reviewer tokens; reports `N files excluded by .reviewignore` rather than excluding silently

## v0.50.3

- fix: `/coding:github-release` pushes the branch name instead of `HEAD:<branch>` (pre-push hook rejected the refspec, tag pushed without the commit) and uses `--merge` not `--squash` in the PR fallback

## v0.50.2

- fix(commit): add Step A.0 to Workflow A — verify the branch base is current before composing a changelog entry. On `autoRelease: true` repos your own merge cuts a release that renames `## Unreleased`, so a branch created minutes earlier is already stale and its bullets merge INTO the released section with no conflict marker. Two silent consequences: the tag and CHANGELOG disagree about what shipped, and with no `## Unreleased` left the release watcher has nothing to cut, so the work never gets released. The guard was documented in memory but nothing ran it; the command that writes CHANGELOG now does.

## v0.50.1

- fix: flip the `tts-mcp#13` conventional-prefix entry from `accepted` to `rejected` in the golden set (`golden-curated-3` → `golden-curated-4`; 158 entries unchanged, 138/20 → 137/21). Verified against the PR head `59f9fe8`: `tts-mcp` declares no conventional-prefix requirement (absent from both `CLAUDE.md` and `AGENTS.md`) and its own released `v0.2.0`/`v0.1.0` CHANGELOG sections use the same prose-bullet style — a correct observation that names no defect, which the golden set's own rule rejects. It was promoted on 2026-08-18 on the strength of three-model agreement (m3+m2.7+deepseek); that reasoning was wrong because all three share a conventional-commit training prior, so agreement amplified a shared bias rather than triangulating truth. **Model agreement is not independent evidence when the models share priors** — verification has to run against the repository, not a vote. Scores computed against `golden-curated-3` credited models for reproducing a non-defect and penalised them for missing it; the entry now works as a precision probe instead

## v0.50.0

- feat: Ship the comprehensive security v1 rule base in `docs/security/security-review-guide.md` — 7 judgment-tier rules (SSRF, XSS, deserialization, open redirect, webhook verification MUST; mass assignment, insecure defaults SHOULD) and 2 invariant-linked authz rules (resource ownership, tenant isolation MUST) with `**Class**: security-invariant` and `@commits` triggers; extend `scripts/build-index.py` to emit a `class` index key and document the new field in `docs/rule-block-schema.md`; regenerate `rules/index.json` from 171 to 180 entries; record the cross-language detector layout decision (per-language `rules/security/{go,python,node}/` target, go-first v1 stays flat)
- fix: `/coding:commit` § 2d — document that untracked files must be `git add`-ed before the pathspec commit; a commit pathspec matches only tracked paths, so every commit introducing a new file failed with `did not match any file(s) known to git`

## v0.49.0

- feat: Wire the `--security` security-review mode into the review commands (`/coding:pr-review`, `/coding:code-review`, `/coding:local-review`) — activates the dormant selector-mode security extension (recon-derived session-local `/tmp/security-model.json`, six classifier trait groups with non-negotiable authz over-selection and deterministic invariant selection, verifier-gated high-severity findings, derived blocking, `SECURITY_MODEL_FILE` citation validation); JSON-rendered `Security Findings` + `Security Model` provenance report sections; PR-mode diff anchoring (pr-review/local-review) / whole-repo audit scope (code-review); fail-closed dependency toolchain pass; finalize acceptance scenarios 007-010 and register the mode in README.md

## v0.48.0

- feat: Add agents/security-verifier.md — post-adjudication falsification gate (7-item checklist, verdict confirmed|plausible|rejected, counterevidence_checked on survivors) — and extend scripts/validate-citations.sh to the polymorphic citation contract (kind rule/invariant/toolchain, SECURITY_MODEL_FILE, fail-closed on absent model); register the agent and land three draft security-mode scenario fixtures

## v0.47.0

- feat: Add docs/security/security-review-pipeline.md — per-review evidence-pointered security-model derivation procedure (entry points, resources + authorization functions, invariants, freshness gate, diff-relevant truncation, attack-surface inventory drift bridge, report contract) and register it in README.md and llms.txt

## v0.46.0

- feat: Ship 4 mechanical security detectors under `rules/security/` — `crypto-insecure-random` (flags `math/rand` import), `crypto-weak-algorithm` (flags md5/sha1/des Sum/New/NewCipher/NewTripleDESCipher), `sql-string-interpolation` (flags `$DB.QueryContext`/`Query`/`ExecContext`/`Exec` with a string-concatenated statement), and `hardcoded-secret` (flags secret-named variables assigned double-quoted literals ≥12 chars). Adds native rule-tests + snapshots and grows `docs/security/security-review-guide.md` to 5 RULE blocks (owner `go-security-specialist`); regenerates `rules/index.json` (171 entries).
- docs: Register `security-review-guide.md` in the `README.md` "Go — Infrastructure" table, `llms.txt`, the `agents/go-security-specialist.md` companion-guide list, and the `CLAUDE.md` Doc↔Agent alignment table
- feat: Ship the 5-rule mechanical security rule base in rules/security/ (tls-insecure-skip-verify, crypto-insecure-random, crypto-weak-algorithm, sql-string-interpolation, hardcoded-secret), each with a rule-tests/security fixture proving it fires
- fix: Repair tls-insecure-skip-verify's silent-zero (value scoping now via keyed_element node-text regex, pinned to ast-grep 0.45.1)
- feat: Add docs/security/security-review-guide.md (5 RULE blocks, owner go-security-specialist) and register it in README.md, llms.txt, and agents/go-security-specialist.md
- feat: Wire ast-grep test -c sgconfig.yml into make precommit as check-rule-tests (CI gate over the native rule-test harness); build-index.py now walks docs/security/*.md

## v0.45.6

- fix: `/coding:commit`'s branch-protection pre-check no longer reports a protected branch as unprotected. It queried `repos/{owner}/{repo}/...`, letting `gh` infer the repo from the remote set — which on a fork resolves to the **upstream parent**, not the repo being pushed to. Observed 2026-08-22 on `bborbe/tts-mcp` (fork of `florianbuetow/tts-mcp`, remote named `fork` rather than `origin`): the check hit florianbuetow's repo, found no rulesets, reported clean, and the push then bypassed both a required PR and a required `test` status check. The slug is now derived from the actual push remote via `git remote get-url`. Additionally, `2>/dev/null` made a failed query indistinguishable from "no rules" — a query error now aborts with the reason instead of passing silently, since an unverifiable protection state is not an absent one. Also documents checking the push output for `Bypassed rule violations`, since the remote is the authority and the pre-check can still be wrong.

## v0.45.5

- commit: scope commits with an explicit `--` pathspec instead of `git add .`, so unrelated dirty files are never swept in

## v0.45.4

- exclude no-fix docker/containerd advisories in checker templates (GO-2026-4883/4887/5064/5338/5622 — v1 import path has no fix; v2 paths are fixable)

## v0.45.3

- bump canonical GOLANGCI_LINT_VERSION to v2.13.1 (Go 1.27 compatibility — v2.11.4/v2.12.2 fail the lint gate under Go 1.27)

## v0.45.2

- fix: `/commit` checks branch protection before pushing to master/main — a direct push with admin rights is silently accepted as a rule bypass, skipping required status checks; now surfaced with branch+PR offered instead

## v0.45.1

- fix: stop false-positive counterfeiter and Parse*Default findings (counterfeiter-directive-on-interface is now an over-inclusive mechanical anchor + judgment-tier adjudication; new-prefix-constructor-naming exempts Parse<X>Default)
- fix: `license-assistant` Step 0 visibility detection — read the repo's own `isPrivate` flag via `gh repo view --json isPrivate` instead of inferring from the remote host. Host-based detection misclassifies private `Seibert-Data/*` repos hosted on `github.com` as public, causing MUST-tier LICENSE false positives that block merges org-wide (surfaced 2026-08 on Seibert-Data/moco#5). Matches `docs/go-licensing-guide.md` § Public vs Private and `scripts/rule-checks.sh`.

## v0.45.0

- feat: promote 1 m3 finding, three-model-agreed (m3+m2.7+deepseek all flagged `tts-mcp#13` `CHANGELOG.md` conventional-prefix violation) and deepseek-verified with runnable evidence, into the golden set (`golden-curated-2` → `golden-curated-3`, 157 → 158 entries). Of the 16 three-way agreement locations surfaced by [[Triangulate the Golden Set Across Models]], only 1 was genuinely new and verified — 3 others were re-statements of existing entries (caught by the aliasing guard, correctly dropped), 12 were rejected on defensible grounds (DRY, documented contract, pre-existing). Net effect on scores vs `golden-curated-2` (re-scored against the enlarged 158-entry set): m3 recall 0.066 → **0.072** (+1 hit, m3's own finding now counts), deepseek 0.109 → 0.109 (no change), opus 0.832 → **0.826** (−1 hit, the new entry is a finding opus missed — the self-match tautology loosening, as expected when the set grows). The triangulation principle's doing its job: agreement across models is necessary but not sufficient; aliasing checks remain essential to avoid silent double-counting

## v0.44.0


- feat: promote 2 m3 findings deepseek-verified as real into the golden set (`golden-curated-1` → `golden-curated-2`, 155 → 157 entries). `recurring-task-creator#30` — `make precommit` genuinely red (govulncheck reproduced GO-2026-6179/6180 against `golang.org/x/mod@v0.37.0`, neither in `VULNCHECK_IGNORE`); `discord-assistant#5` — `strip_wake_phrase` lstrip omits the apostrophe, so `"hey bot's weather"` becomes `"'s weather"` (reproduced exactly). These are the first entries backed by **two models' independent agreement** (m3 found, deepseek verified with runnable evidence) rather than a single model's opinion — the evidence class the golden-set design has always specified for promotion. Two other deepseek-verified candidates (unbounded `uncaughtException` swallow, supervise orphan) were dropped: the aliasing check showed they were re-statements of entries the set already held, so promoting them would have double-counted. Net effect on scores vs `golden-curated-1`: m3 recall 0.052 → 0.066, deepseek 0.096 → 0.109, opus self-match 0.844 → 0.832 (new entries are findings opus missed — the tautology loosening, as intended)

## v0.43.3

- fix: regenerate `rules/index.json` — `git-workflow/never-direct-commit-to-master` was missing its `@commits` trigger, failing `make precommit` (`check-index`) on every push.

## v0.43.2

- docs: `teamvault-conventions.md` gains a "Config vs secrets" section — TeamVault holds secret VALUES, never config STRUCTURE. A complete config file stored as a TeamVault file entry is bad practice (no git review, API 500 on large blobs, non-secret parts hidden from the repo). Config structure checks in; individual secret values resolve via inline `{{ "KEY" | teamvaultPassword }}` lookups (minio-env-configuration precedent). Learned from the claude-code-router cluster deploy (2026-08-17): first attempt stored the whole config.yaml in TeamVault; reworked to checked-in config + inline token.
- docs: `teamvault-conventions.md` gains a "Non-k8s / launchd services" section — config holds the lookup KEY (never the raw secret, never the display NAME; `teamvault-cli password <name>` 404s), a launchd wrapper resolves the key into an env var via the absolute teamvault-cli path, and the resolved value is never written back to any file

## v0.43.1

- fix: ledger rows now carry an explicit `run_id` stamped once per invocation, so run boundaries no longer have to be inferred from `pr_id` occurrence order. That inference was exact only when every run scored the same PRs; under row loss it mis-split — measured 2026-08-10, a 5-run config with 2–7 dropped rows per run chunked as `[20,20,19,17,8]` against the true `[18,13,17,18,18]`, making the report page's per-run table wrong for any config that loses rows. `chunk_runs` now keys on `run_id` when every row carries one, falling back to occurrence index for legacy rows. Rows written before this change keep their old shape and score unchanged

## v0.43.0

- feat: add go-dockerfile-guide — canonical multi-stage Go Dockerfile (scratch + ca-certs + zoneinfo vs alpine tooling runtime), registry parameterization, `check-go-mod`/`-mod=vendor` rule, Makefile.docker buca block, probes/metrics cross-links. Reference-only doc; enforceable build-args rules stay in go-build-args-guide.

## v0.42.4

- fix: simple-bash-runner: stop the agent from inspecting credentials or debugging auth failures. Observed in a live ops session: the agent hit a `401` from a hand-rolled API request, concluded the TeamVault credential was "stale/rotated", and dumped the live password through `od -c` and into a scratch file to debug it — leaking a working secret into a transcript and producing a false infra diagnosis (the same key authenticated on the very next call through the project's own script). Adds two Best Practices rules — never materialize a secret (byte count via `printf '%s' "$X" | wc -c` is the only permitted inspection), and treat a `401`/`403` as a result to report rather than a puzzle to solve — plus a matching *When NOT to Use* entry. Rules are inline rather than in a doc because this agent has `tools: Bash` only and cannot Read a source-of-truth guide.

## v0.42.3

- fix: rule-checks: gate the two `go-licensing` MUST rules on real repo visibility instead of assuming every repo is public. `check_license_file_required` was a bare `[ ! -f LICENSE ]` — its own message said "Public Go projects must…" but nothing checked whether the repo was public, so the guide's documented private-repo exemption was never implemented. `check_readme_license_section` had the same gap. Visibility now comes from `gh repo view --json isPrivate` (memoised, and only called when a finding would otherwise fire), and both rules **fail open** when it cannot be determined — a MUST-tier false positive blocks every PR in an org, while a missed finding on a public repo surfaces at the next review. `license-file-required` is also now actually Go-scoped (requires `go.mod`), matching its own docs. Measured impact: 69 of 73 non-archived `Seibert-Data` repos deliberately carry no LICENSE, so the rule was blocking essentially every PR org-wide; one such PR had to be admin-merged to land.
- fix: go-licensing-guide: replace the host-based visibility heuristic ("hosted on `github.com` → public") with the repo's `isPrivate` flag. The Octopus migration moved 73 private repos onto `github.com`, so host stopped implying visibility — this was the root cause of the false positive above. Documents the fail-open behaviour.

## v0.42.2

- fix: ast-grep-runner: pass finding payloads to `jq` via `--slurpfile` instead of `--argjson`, fixing `Argument list too long` on large result sets. Both sites moved: the per-owner merge and the final assembly. Payloads were being read out of files into shell variables and pushed back through `argv`; `jq` now reads the files directly, so payload size is irrelevant. Scales with finding count and matched-text size, not file count — reproduced with 1,956 findings from 429 files, which previously produced an **empty output file and exit 0**.

## v0.42.1

- fix: code-review: skip generated sources when building the scanned file set — the existing path filter (`vendor`, `node_modules`, `dist`, `build`, `coverage`) cannot catch generated code living in ordinary package directories (`k8s/client/`, `mocks/`, `zz_generated.*`). Files whose first 25 lines carry `Code generated … DO NOT EDIT` are now dropped. Measured on `bborbe/backup`: 97 of 553 findings were generated-file noise, and 44+ of the 102 that reached adjudication were refuted solely on that basis.

## v0.42.0

- feat: golden set covers `curated-1` — 155 entries over 20 PRs, up from 42 over 5. All 115 unmatched findings from the curated-1 Opus pass were adjudicated individually: 113 new entries, plus 2 findings that turned out to be an issue the set already held, re-reported in different words, where the existing key was relaxed rather than duplicated. One issue, one entry — a duplicate is what inflated recall to a spurious `1.000` in `v0.37.0`
- feat: **`rejected` entries 1 → 20, so precision can now actually be lost.** The set was 42 accepted / 1 rejected, and the report page said outright that no configuration could lose precision. A finding is rejected when it is a correct observation naming no defect: polish, taste, or a consequence the finding itself concludes is intended. The clearest cluster is `github-releaser-agent#8`, where four findings disqualify themselves in their own text — *"worth a follow-up rather than in isolation"*, *"not a correctness fix"*, *"so not a deviation"*, *"raise as a dark-factory issue rather than here"*
- fix: `path` may be null on a golden entry. A commit-message finding (*"commit `c6f136a` — subject is 62 chars"*) has no file, and since identity stopped reading `path` it no longer needs one. The live-set check required it to be truthy, which rejected exactly those legitimate entries

## v0.41.0

- fix: golden-set identity is the signature alone. `rule_id` is now an additional constraint when both sides carry one, never a short-circuit, and neither `path` nor `line` is read. Both defects were demonstrated on real rows before the change: the `github-pr-review-agent#11` CHANGELOG entry (a bullet bundling three concerns) matched an unrelated `fix:`-vs-`chore:` prefix finding purely because both carried `changelog/conventional-prefix-required`, so any configuration finding *some* instance of a rule was credited with the specific one; and the "write-scoped token still minted under `--skip-post`" issue, keyed to `pkg/factory/runner.go`, scored a miss when a later run anchored it at `cmd/run-task/main.go` while naming `runner.go` in its own body
- fix: all 42 golden entries re-keyed from `path:line` strings to semantic keywords drawn from code identifiers (`S104`, `apt-key`, `ErrorRequestHandler`) rather than prose, which is one author's phrasing and drifts between runs. 37 of the 43 signatures embedded a line reference, so `recall` measured whether a configuration cited the same *line* rather than whether it found the issue. Measured, not estimated: the curated-1 Opus pass — the identical model/effort/mode that seeded the set — scored recall **0.262** against it; after the re-key, **0.463**, while the run the set was seeded from still self-matches **1.000**
- fix: two `docs/pr-post-back.md` entries merged into one. Both described the stale "backward compatibility" framing in a single paragraph, and a later run reported them as one finding — which would have matched two entries and double-counted recall
- feat: `load_golden` rejects a signature that embeds a line reference or carries fewer than two keywords. The prior convention was documented (`line is NEVER used for identity`) but unenforced, and the seeded signatures smuggled the line back in as a substring; one entry had already been hand-fixed line-free in an earlier adjudication without the convention propagating to the other 42
- fix: the scoring-mutates-nothing test compared `git diff --exit-code` against the working tree, so it failed for any developer holding a legitimate uncommitted fixture edit and would have passed a mutation that was staged. It now compares testdata digests before and after the scoring subprocess, the same way the ledger is already checked

## v0.40.0

- fix: findings citing an extensionless file are no longer dropped. `PATH_LINE_RE` required a literal dot, so `Dockerfile:8`, `Makefile:127`, `Jenkinsfile:4` and `LICENSE:1` could not be attributed and every such item was discarded. Measured live on the 2026-08-09 curated-1 pass: `backup#15` produced four correctly-formed findings, all on Dockerfile/Makefile, and lost **all four** — the row scored 0 findings and read as a **clean PR**, the worst available outcome given that "clean" is a designation the benchmark cannot otherwise establish. Across the pass, 5 of 133 findings (4%) were being dropped, concentrated so that one row lost 100% of its content
- fix: the rule-id guard now applies at every path-extraction call site, via a new `_path_line_in()`. Rule ids are slash-separated and dotless (`test-pyramid/push-down-when-unsure`), so while the pattern demanded a dot they could never match it and the leading-bold-ref path got away without the check. Widening the pattern made them match — a rule id cited with a line number would have been recorded as a file path. Caught by a test written for the widening, not found in review
- fix: `unattributable_report` no longer claims "no ledger row and no row marker were written; this PR is retried on the next run". That stopped being true at `v0.39.0`, when the gates began keeping the row and dropping only the item — so the message told an operator a scored row had been discarded
- feat: `--reharvest` re-parses cached transcripts and rewrites each row's harvested fields, invoking no review. A harvester fix otherwise leaves every scored row wrong with no cheap way to correct it: the config identity deliberately excludes `bench/run.py`, so a re-run serves the same stale rows from cache, and a live re-run costs the price of the whole pass. Applying it to the curated-1 pass took findings 128 → 133 and dropped items 5 → 0 for zero review spend. This only works because reviews are now captured with `--output-format stream-json` — before that the stored output was the reviewer's last message, and replay could not recover what was never captured
- test: 207 → 212. Extensionless files attribute; dotted paths still do; prose and clock times (`see step 3:`, `at 12:30`, `v1.2.3:`) do not become paths; known rule ids still do not; and the unattributable message does not claim a discard
- feat: `bench/prs.json` becomes `curated-1` — **20 PRs across 15 repos**, replacing the 5-PR `dev-1` development fixture. Size spread 6 → 2024 lines; 17 merge-commit and 3 squash entries, so both diff-reconstruction paths are exercised. `dev-1` existed to build the runner against, not to carry a score: measured 3-sigma on it was ~119% of the mean, meaning two configurations had to differ by more than the entire average finding count before the gap registered
- test: the manifest fixture test pins `curated-1`/20 (a manifest change is part of the config identity, so it must be a conscious edit rather than something a scored run discovers), plus a new test asserting the spread the set was curated **for** — small and large PRs present, 10+ distinct repos, and both merge strategies

## v0.39.2

- fix: the bench captures the reviewer's whole transcript, not just its last message. `claude --print` returns only the FINAL assistant message, and `--output-format json` does the same — verified directly with a prompt emitting `FIRST-MESSAGE`, a tool call, then `SECOND-MESSAGE`: both formats returned only `SECOND-MESSAGE`, `stream-json` returned both. A review followed by any further message (an addendum after `make precommit`, a delta after a late sub-agent) therefore lost its body and was rejected as `NOT A REVIEW`; that cost `dark-factory#71` and `recurring-task-creator#30` in the 2026-08-09 curated-1 pass — the last 2 of the 20. Reviews are now invoked with `--output-format stream-json --verbose` and every assistant text block is concatenated in emission order before the gates run
- test: five new tests, including the exact `## Addendum` shape that lost both PRs — it asserts the precondition (the tail alone carries no severity section) before asserting the whole transcript does. Non-transcript output passes through unchanged, so stubbed binaries and older cached raw output still work, and truncated JSON lines are skipped rather than fatal

**Capture format is deliberately NOT part of the config identity tuple**, for the same reason `bench/run.py` is not: the tuple pins what the *reviewer* was given, and this changes only what the harness reads back. It does change scores, so `bench/.cache/reviews` must be cleared after this release — the same caveat that already applies to any harvester change.

## v0.39.1

- fix: the report page shows what the gates removed. `v0.39.0` made the gates drop an unattributable finding and grade a review on the sections it did carry, recording both on the row — but neither reached the page, so a run whose reviews were largely rejected on shape rendered identically to one that scored cleanly. The Per-PR table gains `dropped items` and `missing sections` columns, the Runs table's PR count becomes scored-over-expected (`4/5`, not `4`), and an effective-fixture line under Per-PR states how many of the manifest's PRs produced a scored row. Every number is counted from the rows, never asserted
- test: three new report tests plus three amended ones. The new tests pin that a dropped-item count and a missing-section name each reach the page, and that a ledger predating both fields renders as a clean run rather than an empty cell — absent must read as "nothing dropped", not as silence

## v0.39.0

- fix: the harvester gates reject the offending **item**, not the whole review. A 20-PR Opus pass on 2026-08-09 produced 13 rows and 7 failures — a **35% loss rate** — every one an output-*shape* rejection of a substantive review, including `tts-mcp#10` losing a full review to a **single** unattributable item. An unattributable finding is now dropped from the row and counted in a new `unattributable_count` field rather than discarding the PR; the count is recorded so precision cannot improve for a reason nothing records
- fix: the `NOT A REVIEW` sanity gate rejects only when **every** severity section is absent. It exists for D2 (an unknown command whose output read as a clean review — that case has no sections at all); requiring all three was stricter than the purpose needed and discarded `discord-assistant#5` for carrying Should Fix and Nice to Have but not Must Fix. Absent section names are recorded in a new `missing_sections` row field
- test: three new gate tests, two verified to fail against the pre-change code with the exact symptom (`0 != 1` — no row produced); the third pins the D2 case so loosening the gate cannot silently re-open the defect it was built for. Two existing tests amended to assert the new contract rather than deleted

## v0.38.2

- docs: **retract the leak claim made in `v0.38.1`.** That entry states the reviewer resolves and obeys `$HOME/.claude/CLAUDE.md`, "proven" by a review ending with the operator's personal state-closer panel. **That is false.** A review at the same `opus`/`xhigh`/`full` configuration with no `CLAUDE.md` reachable in either `HOME` or `CLAUDE_CONFIG_DIR` produced the panel anyway; the reviewed repo's own `CLAUDE.md`, `commands/pr-review.md` and `build_review_argv` were each checked and carry zero markers. The reviewing model generates that shape by itself at high effort — an artifact resembling a known convention is not evidence of its provenance. The released section is left as written; this entry corrects it
- docs: `ambient_memory_hash` is reclassified in-code as **defensive, not corrective** — no leak is demonstrated. It is kept because operator memory is a plausible influence that costs one file read to pin, at the price of a spurious cache invalidation when the operator edits their own CLAUDE.md. The retraction and the eliminated candidates are recorded in its docstring so the wrong claim cannot be reconstructed from the code
- docs: the auth map survives the retraction and is kept — credentials resolve from `CLAUDE_CONFIG_DIR` when set and from `$HOME/.claude` otherwise; on macOS `~/.claude` holds no credentials file (Keychain), which is why a naive `HOME` redirect returns `Not logged in`

## v0.38.1

- fix: ambient operator memory is now part of the configuration identity. The reviewer resolves `$HOME/.claude/CLAUDE.md` and obeys it — proven by an `opus`/`xhigh`/`full` review of `quant#109` that ended with the operator's personal state-closer panel (`📌`, `👤 You:`, `⏰ Next:`), a convention defined only in that file. The config hash therefore claimed to identify a configuration it did not determine. `ambient_memory_hash()` is now a hash component and is recorded on its own row field so a reader can see *which* input differed. **Every pre-existing ledger row carries a stale config hash** — they were measured under an unpinned condition
- docs: `review_env` records why isolation was attempted and abandoned. Memory resolves through `HOME`, but so does auth: redirecting `HOME` to the config dir, to a scratch dir with `.claude.json` symlinked, and to a scratch dir mirroring all 49 entries of `~/.claude` minus `CLAUDE.md` each produced `Not logged in`. `claude --bare` drops CLAUDE.md discovery but drops OAuth and plugin sync with it. Containerising the review (the `claude-yolo` pattern) remains the route to cross-machine portability; pinning restores reproducibility on one machine and nothing more

## v0.38.0

- fix: one issue, one golden entry. The `apt-key` adjudication in `v0.37.0` added a line-free entry for a defect the Opus baseline **already carried**, pinned to `ci.yml:32` — so the same issue was represented twice, three findings matched both, and recall inflated to a spurious `1.000`. The original entry is relaxed to a line-free signature instead and the duplicate removed (43 entries: 42 accepted, 1 rejected). The `v0.37.0` note below claims the finding was "absent from the Opus baseline"; that was wrong — it was present, pinned to a line the later runs did not cite
- feat: new check rejecting a golden set in which any single finding satisfies two entries. The false-positive check run during adjudication compared a new signature only against the ledger's findings, never against the other entries — precisely how the duplicate got through. Verified to fail against the exact shipped defect
- fix: report pages regenerated against the final golden set; the pages committed in #91 were rendered while an `unreviewed` probe entry was still present and described 45 entries against a 44-entry set

## v0.37.0

- feat: golden set adjudicated to `golden-dev-2` — 44 entries, 43 `accepted` + the first `rejected`. Promoted the Trivy `apt-key` deprecation in `python-skeleton#3` (reported by 11 of the 102 ledger findings across 4 of 5 runs at five different lines, absent from the Opus baseline) with a deliberately line-free signature; rejected a subjective README label-naming suggestion. **Precision is measurable for the first time** — run 3 of config `9ce66e05` moves `1.000 → 0.750`, and recall rises in all four runs as gap candidates convert to hits
- fix: report caveats are computed from the golden set instead of asserted. `_precision_caveat` hardcoded "carries zero `rejected` entries" and `_recall_caveat` hardcoded "36 of the 42 signatures", so both would have kept printing verbatim after any adjudication — a false claim in the primary output artifact, published under a config hash
- fix: the scorer test suite pinned the **live** `bench/golden.json`'s digest, line count and entry count, so performing the promote/demote the file's own `scoring_note` prescribes broke 13 tests. Behaviour is now pinned against a frozen `bench/testdata/golden-dev-1.json` (same digest the tests already asserted), leaving the live set free to evolve
- feat: new structural check on the live golden set — exercises `load_golden` and rejects empty signatures, entries without a path, and unknown states, while asserting no digest or count. Verified to fail against a deliberately emptied signature

## v0.36.0

- fix: bench releases each PR working copy as soon as its review finishes, instead of deferring teardown to the next run for that PR — a completed 5-PR run left one checkout per PR on disk, each carrying whatever the reviewed repo's own tooling produced (`.venv`, `node_modules`), reaching 941MB against ~1MB of git objects per repo; the timeout and non-zero-exit paths previously tore down nothing at all. Measured 941MB → 2.9M over a full run. Git objects stay cached, so `ensure_refs`' offline short-circuit is unaffected
- feat: bench scoring layer — per-run precision and recall ratios derived from `bench/golden.json`, with `n/a` rendering for degenerate denominators; `golden-dev-1` currently carries zero `rejected` entries so precision cannot be lost, and 36 of 42 signatures embed a line reference so `recall` measures same-line citation rather than issue detection
- feat: bench report page — each scored configuration gets a committed page at `bench/reports/<config_hash>.md` with Configuration, Runs, Per-PR, and Gap-triage candidates sections; a finding matching no golden entry is reported as a gap-triage candidate, **not a precision failure**, because the golden set is bootstrapped from one strong-model run and sharpens through disagreement
- feat: bench CLI surface — `--golden` now scores the live run instead of rejecting it with exit 2; new `--score` mode scores an existing ledger offline; `--reports-dir` defaults to `bench/reports`; per-row `PRS VERSION SKIP`; new exit-2 preconditions for `GOLDEN SET NOT FOUND`, `INVALID GOLDEN SET`, `GOLDEN VERSION MISMATCH`, `EMPTY LEDGER`, `CORRUPT LEDGER`, `INVALID CONFIG HASH`
- docs: bench README — document the scoring contract (match rule, three states, gap-triage classification, occurrence-index run chunking, report location and section order, three-decimal ratio rendering and `n/a` literal, absence of generation timestamp, committed-output invariant now naming the two exceptions: report pages under `bench/reports/` and frozen ledger slices under `bench/testdata/`); add four ledger slices to the fixtures table with `sha256` digests

## v0.35.7

- docs: add `code-smell-vocabulary.md` — Fowler's 12 structural code smells as one-line definitions in a single language-agnostic doc, replacing the alternative of restating them per language. Only 1 of the 12 ("shotgun surgery") existed anywhere in the repo before this. The doc splits mechanical-tier smells (long method, large class, long parameter list, duplicated code, dead code — already owned by `funlen` / `dupl` / `vulture` / `ts-prune`) from judgment-tier ones, so review agents stop re-reporting what a linter already catches. `go-architecture-patterns.md`, `python-architecture-patterns.md`, and `node-service-guide.md` now link the shared definitions and carry only the language-specific fix (Go named types vs Python `NewType` vs TS branded types); Node had no structural-smell vocabulary at all before. `architecture-dimensions-guide.md` §7 names divergent change and speculative generality as evolvability probes — the latter was already described there unnamed — and states explicitly that the other nine smells are structural and out of scope for the behavioral pass, per its own scope table. `go-architecture-assistant`, `python-architecture-assistant`, and `node-quality-assistant` each name the shared doc in their source-of-truth block, so the vocabulary is loaded rather than reachable only by following a link from a companion guide

## v0.35.6

- fix: pr-review — every finding must now lead with a bold file reference (``**`path:LINE`**``, ``**`path`**`` or ``**`path:START-END`**``) and carry the inline `*(rule: <id>)*` tag when it maps to a rule, so a finding is always attributable to a location. The first bold run must *be* the reference, not a summary phrase; a path appearing only in the item's prose does not count and no path may be inferred that was not in the diff. General remarks belong in a trailing `**Notes:**` block, never as a bullet inside a severity section. Measured before the change: 6 of 15 benchmark review attempts (40%) were rejected as unattributable, non-deterministically — after it, 10 of 10 findings across two runs carry a path and no attempt was rejected

## v0.35.5

- docs: go-testing-guide — document that `go test -v` alone does not enable Ginkgo's verbose reporter, so spec descriptions print only on failure and any `grep -c "<spec name>"` check is satisfiable only by broken tests; use `-v -ginkgo.v`. Adds the two related traps for such checks: `grep -c` exits non-zero when the count is 0 (which is often the pass condition), and a new test description that is a superstring of an existing one defeats any grep pinning the existing one

## v0.35.4

- fix: bench runner — a trailing bold-label block (`**Notes:**`, `**Summary:**`) now ends a findings section, so housekeeping bullets after a clean review are no longer invented as findings
- fix: bench runner — numbered/ordered items open a finding exactly as bullets do, so the reviewer's most severe tier is no longer dropped; a list item inside a fenced code block opens nothing; the item's leading bold run survives marker stripping verbatim
- fix: bench runner — `path`, `line` and `rule_id` are read from the reviewer's own markers: the item's leading bold reference for path/line, and the inline `*(rule: \`<id>\`)*` tag for rule id, recorded literally and independent of the runner's `rules/index.json`; the head-anchored legacy backtick shape retained as an index-gated fallback only when no inline tag is present
- fix: bench runner — an item inside a severity section that yields no attribution now fails the PR loudly with `UNATTRIBUTABLE FINDING`, leaving no ledger row and no row marker while preserving the raw capture, in the same class as the existing `NOT A REVIEW` gate
- docs: bench — document the harvest contract in `bench/README.md` § "Reading review output" (what ends a section, what opens a finding, where attribution comes from, when a finding cannot be attributed) and add four verbatim-capture fixtures that lock it down

## v0.35.3

- fix: bench runner — the start-up check now hashes the directory Claude Code actually loads the coding plugin from, taken from the isolated config directory's install record, and aborts the whole run by name when no record exists, when it cannot be parsed, when it names a directory missing on disk, when it points outside that config directory's own cache tree, or when it applies only to a different working directory; a passing check prints the resolved directory, the recorded version and the content hash
- fix: bench runner — the working copy handed to the review now carries exactly the checked-out head branch and the two synthetic remote-tracking branches for that pull request, with every upstream branch, every tag and the default-branch pointer removed on every run, so identical inputs stop producing a clarifying question instead of a review
- fix: bench runner — a failed review now preserves both of the subprocess's output streams in one labelled artifact under `bench/.cache/failures/`, with an empty stream marked empty, because Claude Code writes its real errors to stdout while stderr carries incidental warnings and the discarded half once caused a wrong diagnosis
- docs: bench — document the authentication variable an operator must export before a run and why the runner deliberately does not set it, the install-record shape the start-up check reads together with the conditions that abort a run, and the two-name guarantee for the working copy handed to the review, in `bench/README.md`

## v0.35.2

- fix: bench runner — add a sanity gate that rejects review output not structurally a review (missing any of Must Fix, Should Fix, Nice to Have headings) before the raw output cache write; rejected output produces no ledger row, no cache entry, the PR is listed as failed, and remaining PRs still run
- fix: bench runner — fix findings section boundary: a section now ends at the next heading, a thematic break, or end of input, and only a list item (`-` or `*`) opens a finding, so trailing summary prose in a real review can no longer be appended to the `None.` sentinel and emitted as a phantom finding
- docs: bench — document the harvest contract in `bench/README.md` (what ends a section, what opens a finding, the three mandatory sections, the fixture table); add verbatim-capture fixture `bench/testdata/real-capture-report.md` that locks the boundary fix

## v0.35.1

- bench: add `make bench` and `make bench-test` Makefile targets; wire `bench-test` into `make precommit` so bench unit tests gate every later change
- bench: rewrite `bench/README.md` to document the shipped runner (CLI surface, exit codes, result row schema, fixed invariants, safety invariant) and replace the parent-derived squash diff snippet with the spec's authoritative `base_sha..head_sha` rule
- bench: add `__pycache__/` to `.gitignore` so bytecode produced by the precommit-gated test suite does not appear as untracked files
## v0.35.0

- Add `bench/` — outcome tier of the test pyramid, scoring a review configuration against expected findings
- Add `bench/prs.json` — 5-PR development fixture (Go ×2, TypeScript, Node, Python; 3–783 lines; one clean, one with documented defects; both merge strategies)
- Document merged-PR diff reconstruction in `bench/README.md` — branch on parent count, since a squash fallback silently yields an empty diff that scores as a clean review
- Gitignore `bench/results/` and `bench/.cache/` so run artifacts never ship in the plugin clone

## v0.34.3

- docs: Add the Node stack to the `CLAUDE.md` Doc↔Agent table — `node-service-guide.md` and `node-makefile-commands.md` both map to `node-quality-assistant`. Node was the only stack absent from that table despite being fully present in `README.md`, `llms.txt`, `agents/` and `rules/index.json`. Found by `/coding:audit-guide`

## v0.34.2

- fix: Skip `rules/node/*` entirely on frontend projects in `ast-grep-runner.sh` — backend service rules produced pure false positives on a Vue SPA (`console.*` is correct in a browser, which has no stdout/stderr split, no log aggregator and no Kubernetes probes). Detected via bundler config (`vite` / `next` / `astro` / `nuxt` / `svelte`) or `.vue` sources, matching the project detection the three review commands already document

## v0.34.1

- fix: Exempt `tools/` and `scripts/` from `node/config/env-read-at-boundary` — hand-run diagnostics have no config module to route through, and the rule was reporting them as violations. Found by running `/coding:code-review` against a real repo rather than fixtures

## v0.34.0

- feat: Add ast-grep detectors for four Node rules (`structured-not-console`, `express-body-limit`, `unhandled-rejection-exits`, `env-read-at-boundary`), each shipped as a JavaScript + TypeScript pair with rule-tests — these move from judgment-tier to mechanical
- fix: Allow a rule to cite more than one ast-grep YAML in `ast-grep-runner.sh` and `check-coverage.sh` — ast-grep languages map to disjoint file extensions, so a rule holding for both JavaScript and TypeScript needs one detector per language and the previous first-match-only extraction silently dropped the second
- fix: Accept a `-ts` / `-tsx` / `-js` suffix on a detector's `id:` in `check-coverage.sh`, so language variants keep unique ast-grep ids while mapping to one documented rule

## v0.33.0

- fix: Include `.js`, `.mjs`, `.cjs`, `.ts`, `.tsx`, and `.vue` in the `code-review` file filter and in the `pr-review` / `local-review` early-exit conditions — Node and frontend sources were silently skipped by every review command
- fix: Exclude `dist/`, `build/`, and `coverage/` path segments alongside `vendor/` and `node_modules/`, so committed bundles are not reviewed
- feat: Detect Node projects via `package.json` in all three review commands, distinguishing backend services (owned by `node-quality-assistant`) from frontend applications (service rules do not apply)

## v0.32.2

- docs: Add `docs/node-service-guide.md` — Node.js backend service contract: configuration, structured logging, liveness/readiness split, Prometheus metrics, graceful shutdown, express wiring, testing, and the source↔manifest Kubernetes couplings (20 rules)
- docs: Add `docs/node-makefile-commands.md` — standard Makefile targets, include layout, security gates, and the `tsc --noEmit` requirement for TypeScript projects (4 rules)
- docs: Add `agents/node-quality-assistant.md` — owner for the Node rule set
- docs: Register Node guides in `README.md` and `llms.txt`

## v0.32.1

- refactor(changelog): convert rule `changelog/unreleased-entry-required` from judgment to **script tier** — deterministic check in `scripts/rule-checks.sh` (state-check on the PR-HEAD `## Unreleased` section) instead of model judgment. Fires reliably even on a weak review model (the maintainer bot's MiniMax reviewer was silently skipping the judgment funnel). `docs/changelog-guide.md` Enforcement line rewritten (→ `enforcement_type: script`), `@commits` Trigger dropped, `rules/index.json` regenerated. Trade-off: no trivial-diff waiver.

## v0.32.0

- feat: Add review rule `changelog/unreleased-entry-required` (SHOULD, judgment, `@commits` trigger) in `docs/changelog-guide.md` — flags any PR that changes non-vendored source in a repo with a `CHANGELOG.md` but adds no `## Unreleased` bullet. Maps to `request-changes`, so the maintainer bot won't auto-merge a PR that would leave the release agent nothing to ship. Feeds `/coding:pr-review`, `/coding:code-review`, and the maintainer bot (which inlines `pr-review.md`) from the single rule index.

## v0.31.0

- feat: `/coding:self-improve` Step 5 becomes an adversarial placement procedure — (5a) mandatory discovery (semantic search + Glob/Grep) that must name 2–3 concrete candidate homes before any routing, with query discipline (search the workflow/domain name, not the rule text; guides often live outside the repo) and a no-forfeit rule (empty discovery never routes to a CLAUDE.md — a memory target must beat a named alternative), (5b) a 5-rung placement ladder (repair misfiring artifact → extend point-of-mistake artifact → point-of-use guide/runbook → project CLAUDE.md → global CLAUDE.md) where descending requires naming the rung's STRONGEST discovery candidate — quoting a heading from the guide/runbook candidate to prove it was opened — and why it can't own the fix, and (5c) a 4-part global-CLAUDE.md admission argument (always-on with dead-weight counter-test, unowned, behavioral-not-procedural, one stable line) plus a de-generalization test (a rule whose un-generalized wording names a workflow step is procedural — rewording it to sound behavioral is the tell of a misroute) with auto-demotion to the best discovered home when any argument fails; Step 2 records candidates as incidents and forbids drafting rule wording before placement; output's `Artifacts checked:` line replaced by a `Placement:` ladder trace; adds `mcp__semantic-search__search_related` to allowed-tools. Hardens the v0.30.0 artifact-first routing after a session where a PR-workflow rule was still proposed for global CLAUDE.md despite a domain guide with exact neighboring bullets being one search away.

## v0.30.2

- fix: migrate MacPorts paths to Homebrew across `shellcheck-assistant` (`/opt/local/bin/shellcheck` → `/opt/homebrew/bin/shellcheck` in allowed-tools + docs, drop `port install`), `license-assistant` (`gdate` for current year), and the toolchain-preflight/scaling/findings scenarios (`ast-grep` → `/opt/homebrew/bin/ast-grep`) — MacPorts was removed in the local MacPorts→Homebrew migration.

## v0.30.1

- fix: checker templates exclude no-fix advisory GO-2026-5932 (`golang.org/x/crypto/openpgp`, unmaintained) — add it to `VULNCHECK_IGNORE` in `Makefile.library`/`Makefile.service`, and introduce a shared `TRIVY_IGNORE` baseline merged with any repo-local `.trivyignore` via a temp ignorefile, and align `Makefile.service`'s `trivy` target with `Makefile.library`'s full flag set (`--db-repository`, `--ignorefile`, `--secret-config`, `--skip-dirs vendor`). Propagates the exclusion to all consuming repos across both scanners.

## v0.30.0

- feat: rewrite `/coding:self-improve` Step 5 routing to artifact-first, CLAUDE.md-last — routing table now leads with existing artifacts (command/agent/skill repair, runbooks, guides) and demotes memory files to last resort with a mandatory "which artifacts were checked" justification; adds a −1 scoring signal for proposals that route to a `CLAUDE.md` an existing artifact could own. Counters the observed bias of every session proposing new memory rules.
- fix: `/coding:self-improve` audit follow-ups — add `allowed-tools` frontmatter (repo convention, 10/16 commands declare it), generalize Phase 2 apply-style rules beyond CLAUDE.md to all target artifact types, add mandatory `Artifacts checked:` line to the per-proposal output template, annotate the −1 scoring signal as judged-after-routing, fold the repair-before-route-around paragraph into the last-resort paragraph, refresh the stale frontmatter description.

## v0.29.0

- feat: add a worth-it rating rubric to `/coding:self-improve` Step 3 — gate-then-grade (hard evidence gate + weighted score: recurrence/cost/generality/repair, minus obvious-anyway) with propose/borderline/discard tiers, mirroring `/vault-cli:reflect`'s significance filter; surfaces a `Worth-it:` score per proposal so borderline candidates get an inspectable number instead of a coin-flip.

## v0.28.2

- docs: add "Repair before route-around" rule to `/coding:self-improve` — when an existing command/agent/skill misfires, fix that artifact instead of adding a `CLAUDE.md` workaround rule; only fall back to a memory rule when the tool genuinely can't be changed.

## v0.28.1

- docs: add "Version Alignment Is Release-Time, Not Feature-PR-Time" section to `docs/changelog-guide.md` — tells the PR reviewer that in autoRelease repos a feature PR keeps `## Unreleased` and does NOT bump the manifest version strings (release agent aligns them post-merge). Prevents the recurring false-positive "version alignment violation" the reviewer raised on every autoRelease feature PR that adds an Unreleased bullet. Adds a matching validation checklist item.

## v0.28.0

- **feat: add `/coding:self-improve` command** — reviews the current session and proposes at most two durable, evidence-backed improvements to the Claude Code environment (memory/`CLAUDE.md` rules, commands, agents, skills). Two-phase: Report (read-only, ≤2 proposals ranked, routes each by scope) → Apply (only after explicit approval). Default outcome is "nothing worth keeping this session." Stays inline (analyzes the parent conversation; cannot be delegated to a sub-agent). Sibling to the audit-* commands, on the friction-removal side.

## v0.27.0

- **feat: add factory rule `go-factory/main-holds-only-boot-lifecycle-config` (SHOULD)** to `docs/go-factory-pattern.md`. New §11 "The main.go / factory boundary" states the complementary positive rule to §6.2/§8: `main.go Run` keeps only boot errors, lifecycle (`defer`), and config branching — every pure-composition value (including `run.Func` server/consumer wiring) belongs in a factory. Adds the "pass-through test", tightens §4.3 ("no additional logic" limits statement *kind*, not *count* — multi-statement router wiring is fine), fixes the §8 example which previously modeled router assembly in main, and adds a Summary bullet. Regenerates `rules/index.json` (judgment-tier, trigger `**/main.go`) and surfaces the rule in `go-factory-pattern-assistant`.

## v0.26.0

- **feat: split review commands into 3 distinct scopes.** Renames current `/coding:code-review` → `/coding:local-review` (preserving its diff-vs-`HEAD~1` semantics for pre-commit local checks), AND introduces a brand-new `/coding:code-review` that scans the WHOLE codebase via `git ls-files`. New command ships with severity filter (default-on: Must Fix + Should Fix only; `--include-optional` to opt in), rule-id dedup at consolidation (N occurrences → 1 summary with sample sites), and baseline file (`.code-review-baseline.yaml` via `--refresh-baseline`) so subsequent runs only flag NEW findings (drift since last sweep) rather than the operator's full accepted tech-debt set. Design rationale: `docs/three-command-review-split.md`. 10 reference sites updated across `llms.txt`, `README.md`, `scenarios/*`, and 4 agent definitions to point at `/coding:local-review` (preserving old semantics). **Migration**: sharp behavior cutover on the `/coding:code-review` slot — operators previously relying on its diff-vs-`HEAD~1` behavior must move to `/coding:local-review`. The contrast pair `pr-review` (remote, branch vs target) / `local-review` (local, pre-commit) reads cleanly; `code-review` takes the unmarked whole-codebase slot.
- docs: add `docs/three-command-review-split.md` — design note locking the proposed shape for splitting the review commands into three distinct scopes (`/coding:pr-review` remote diff, `/coding:local-review` local pre-commit diff (renamed from current `/coding:code-review`), new `/coding:code-review` whole-codebase audit). The doc pins defaults for baseline-file location (`.code-review-baseline.yaml` at repo root, `--baseline-path` override), monorepo handling (one baseline per repo by default; per-subproject via override), `--refresh-baseline` clean-tree requirement, and `.gitignore` semantics (respected; no separate `.claude-ignore` introduced).

## v0.25.1


## v0.25.0

- feat: extract `coding:architecture-dimensions-assistant` agent + `docs/architecture-dimensions-guide.md` — closes the v0.24.0 `/coding:architecture-review` MAJOR finding ("dimensions pass routes to generic `claude` with inline agent role"). The 8-dimension behavioral review checklist (data flow, failure, concurrency, observability, cross-cutting consistency, config/blast radius, evolvability, drift) is now a maintainable doc-paired agent. `/coding:architecture-review` Agent B now routes to the new agent with a one-line prompt instead of an inlined 200-word checklist. Indexed in README.md (Workflows & Documentation + Go agents table), llms.txt, and CLAUDE.md Doc↔Agent table.

## v0.24.0

- feat: add `/coding:architecture-review [directory]` — deep whole-codebase architectural review (different altitude from `/coding:code-review`'s diff-scope and `/coding:audit-architecture`'s single-agent scan). Spawns two parallel agents: top-down structural (`go-architecture-assistant` / `python-architecture-assistant`) + dimensions pass (data flow, failure, concurrency, observability, drift). Consolidates into Must Fix / Should Fix / Could Fix with file:line citations and Top 5 highest-leverage fixes.

## v0.23.1

- docs: add `docs/go-package-layout-guide.md` — flat `pkg/` default, five subpackage-split triggers (independent reuse, versioning, cycle break, navigation friction, build-tag isolation), conventional always-split exceptions (`pkg/factory/`, `pkg/handler/`), GOOD/BAD code pair, premature-split → flat migration steps. Indexed in README.md (Go — Architecture & Patterns), llms.txt, and CLAUDE.md Doc↔Agent table (owner: `go-architecture-assistant`).

## v0.23.0

- feat: add RULE `go-composition/no-same-package-private-helper-for-business-logic` (MUST, judgment-tier, owner go-architecture-assistant) — flags new business logic added as a same-package private helper instead of behind an interface + constructor + struct + method seam. Closes the gap left by the cross-package version (which only matches `pkg.Func` syntax). Codified after PR bborbe/recurring-task-creator#16 shipped a private `buildFrontmatter` helper that local pr-review dismissed as "pre-existing pattern" (broken-windows fallacy).

## v0.22.0

- feat!: selector mode is now the DEFAULT for `/coding:pr-review` and `/coding:code-review` (was opt-in via `--selector`/`selector` token); callers passing `standard` now get selector behavior — BREAKING CHANGE for any tooling that relied on `standard` triggering per-owner Task dispatch
- feat!: standard-mode per-owner Task dispatch removed — `owners_to_spawn` computation, per-owner Task prompt template, `funnel clean — no adjudication needed` standard-mode short-circuit, and `REVIEW_TIMING` per-owner instrumentation block deleted from both commands; full mode remains the per-owner deep sweep escape hatch
- docs: scenarios/002 and scenarios/004 retired (status: outdated) — superseded by scenarios/005 and scenarios/006 respectively; footer updated with retirement reason
- chore: acceptance.sh updated to assert the new dispatch reality: Selector mode (default) routing check added (section 1), per-owner block check tightened to full-mode-only assertions (section 2)

## v0.21.0

- fix: ast-grep-runner.sh excludes `.git/` paths from both input file list and findings output — incident 2026-06-11 surfaced 274 stale agent-auditor findings from `.git/COMMIT_EDITMSG` during selector validation
- feat: scenarios/005 (selector clean short-circuit) and scenarios/006 (selector findings path) — two new E2E scenarios (walked 2026-06-11, promoted to active) contracting the selector-mode journeys for a README-only diff and the perpetual fixture PR
- feat: acceptance.sh section 5 "Selector mode contracts" — 16 scripted checks covering --selector parse, short-circuit string, GUIDE_OK/GUIDE_MISSING fail-fast, selector-mode-guide.md content, sibling consistency, citation-validator rejection of unknown rule_ids, and runner .git/ exclusion

## v0.20.0

- feat: add opt-in `--selector` mode to `/coding:pr-review` and `/coding:code-review` — replaces per-owner Task fanout (Step 4b-ii) with two in-session steps: Step 4c-sel CLASSIFY (narrows glob candidates via recall-optimized contract) and Step 4d-sel ADJUDICATE (reads only applicable rule blocks, emits findings in existing severity buckets); zero sub-agent spawns; default mode unchanged
- refactor: extract selector-mode classify/adjudicate procedure to docs/selector-mode-guide.md — commands carry thin pointers (single source of truth; answers pr-reviewer command-thin + single-source-of-truth findings)
- fix: selector-mode guide resolution is now fail-fast — explicit `GUIDE_OK`/`GUIDE_MISSING` echo, and on missing guide the review STOPS with a Must Fix toolchain failure instead of silently continuing mechanical-only (caught by MiniMax-M2.7 benchmark: weaker model skipped classify+adjudicate entirely when the guide path failed, presenting a judgment-less review as complete)

## v0.19.0
- refactor!: BREAKING CHANGE — rename `coding:release-changelog-agent` → `coding:release-changelog-assistant` to match marketplace `<noun>-<role>.md` naming convention (`-assistant` / `-auditor`, not `-agent`). Coordinated rename: agent file `agents/release-changelog-agent.md` → `agents/release-changelog-assistant.md`, `name:` frontmatter, both callers' `subagent_type=` reference, README agents-table entry, llms.txt entry, and CHANGELOG mentions. Callers on v0.18.0 will fail to resolve until updated; v0.18.0 callers are bundled in this same commit so any installer of v0.19.0+ has the matching pair.
- refactor: restructure `coding:release-changelog-assistant` body to XML schema per agent-command-development-guide — add `<constraints>` block (NEVER commit/tag/push, ALWAYS return error field when malformed, etc.), `<process>` block summarizing the 5-step workflow up-front (was buried), `<output_format>` for the success JSON schema, `<error_handling>` for the three error codes (separates concerns from success). Markdown `#` headings retained only for high-level sections (Purpose, Inputs, classification rules, rewrite rules, caller profiles, invocation example); structural directives now use XML tags as the guide requires.
- docs: trim `coding:release-changelog-assistant` `description:` frontmatter from 229-char paragraph to one-sentence summary per agent-command-development-guide; the long-form caller list + flag semantics live in the body, not the description.
- chore: drop non-standard `effort: medium` frontmatter from `coding:release-changelog-assistant` — not a documented Claude Code field; if smaller-model cost is wanted, use `model: haiku` (documented mechanism).
- docs: add `coding:release-changelog-assistant` entry to `llms.txt` under Development Workflows so plugin installers + `/coding:check-guides` discover it alongside the changelog guide.

## v0.18.0
- fix: address third round of pr-reviewer findings — add missing `coding:` plugin namespace prefix to `subagent_type` in 3 places (`commit.md`, `github-release.md`, `agents/release-changelog-agent.md` invocation example); agent would have failed to resolve at runtime when installed via marketplace. Strip pre-release suffix in version arithmetic (`v0.69.0-rc1` → `0.69.0` before `read MAJ MIN PAT`) so the command's bash matches the agent's documented input contract. Drop unused `Bash(sed:*)` from `allowed-tools` (swapped to awk earlier). Replace remaining `~/Documents/workspaces/maintainer` example with `/path/to/local/repo` (self-containment).
- refactor: `/coding:github-release` now invokes `release-changelog-agent` for bump classification + bullet rewrite (flags: `majorBumpAllowed=true`, `rewriteChangelogEntries=true`). Step 4 replaces the inline classifier prose; Step 8 threads the optional `rewritten_unreleased` body through to the header rewrite (Edit tool for full-block replacement, awk for header-only passthrough). Operator confirm at Step 6 still has final say on the agent's bump call (downgrade dialog).
- refactor: `/coding:commit` Workflow B now invokes `release-changelog-agent` for bump classification instead of using the inline Version Increment Rules heuristic. Flags: `majorBumpAllowed=false` (preserves Workflow B's "major requires manual edit" contract), `rewriteChangelogEntries=false` (pure passthrough — Workflow B keeps the sed-rename behavior, no AI rewrite). Behavior on a happy-path release is identical to pre-refactor; the change is internal (one canonical source of bump-classification rules for all three callers).
- refactor: `release-changelog-agent` now reads `CHANGELOG.md` from cwd and extracts the `## Unreleased` block itself (instead of requiring the caller to pass `unreleased_body` inline). Centralizes parsing logic in one place; callers only pass `current_version` + the two flags. New output field `unreleased_body` returns the verbatim extracted text so the caller can do an atomic Edit-tool match-and-replace without re-parsing. Adds an error-case JSON branch (`changelog-missing` / `unreleased-section-missing` / `unreleased-section-empty`) for malformed input.
- feat: add `release-changelog-agent` sub-agent — canonical release-AI source: classifies the next semver bump from `## Unreleased` bullets and optionally rewrites them to conventional-prefix style. Two-flag contract (`majorBumpAllowed`, `rewriteChangelogEntries`) lets each caller opt into the capability tier it wants. Plan-time only (no git mutation). Ported from `agent/github-releaser/pkg/prompts/bump_classification.md` + `changelog_rewrite.md` with the flag layer added. Faithfulness audit (the agent's `ai_review` phase) deferred to Phase 2.
- feat: add `/coding:github-release` command — direct release of a git repo (cwd, local dir, or `owner/repo` clone-to-tmp), with bump classification from `## Unreleased`, commit/tag/push, and PR + auto-merge fallback for branch-protected repos
- fix: address second round of `/coding:github-release` pr-reviewer findings — define `owner_repo` helper for Step 7's tag-collision `gh api` call (previously referenced undefined `$OWNER`/`$REPO`), add `trap '... rm -rf ...' EXIT` to clean tmp clones on any exit path (including Ctrl-C and errors), spell out Step 11's PR-merge polling loop (`for _ in $(seq 1 30); do sleep 10; ...`) including the re-run path on timeout, drop personal-path references from the command body + CHANGELOG bullet (marketplace self-containment), add new command to `README.md` commands table
- fix: address `/coding:github-release` pr-reviewer findings — quote `argument-hint`, tighten allowed-tools `rm -rf` glob to mktemp-pattern (`/tmp/github-release/tmp.*`), reject owner/repo targets containing `:` or `@` (host-injection), swap sed→awk in CHANGELOG header rewrite (metachar-safe), define `die` + `default_branch` helper functions inline
- refactor: scope `/coding:github-release` tmp clones to `/tmp/github-release/` (was bare `mktemp -d` landing in `$TMPDIR` — `/var/folders/...` on macOS, `/tmp` on Linux); tightens `allowed-tools` from `rm -rf /tmp:*` + `rm -rf /var:*` (overly broad, allowed `rm -rf /var` system dir) to `rm -rf /tmp/github-release:*` only

## v0.17.0
- fix: correct Step 4b-i trigger glob-to-regex conversion in both commands — escape literal dots, anchor the match, `**/` matches zero-or-more dirs (root main.go), placeholder ordering so `**` expansion survives the `*` pass; found by self-reviewing PR #48 with its own pipeline (12 phantom owners → 1 real)
- perf: add standard-mode early exit to Step 4 in both commands — diffs touching no rule-relevant files (no .go/.py, no CHANGELOG/go.mod/LICENSE/README/Makefile/pyproject/k8s/agents/commands/skills/docs) skip the funnel entirely with a report note

- docs: update scenarios/001-004 to funnel v2 architecture (scripts/ast-grep-runner.sh, exit 2, /tmp/findings.json contract, funnel-clean short-circuit, diff-scope assertions); walk 001/003/004 with real output recorded
- feat: extend `build-index.py` to derive `enforcement_type` (`mechanical`/`script`/`judgment`) and parse optional `**Trigger**:` field into a `trigger` array for every rule entry in `rules/index.json`
- feat: backfill `**Trigger**:` field for all 62 judgment-tier rules across 30 doc files — enables diff-scoped dispatcher to skip owners whose triggers don't match changed files
- feat: rewrite Step 4 in `commands/pr-review.md` and `commands/code-review.md` — standard mode now computes active judgment-rule set via jq glob-matching and spawns only owners present in `findings_by_owner ∪ active-judgment-rule-owners`; zero LLM spawns when funnel is clean and no judgment rules are active; full mode unchanged
- docs: update `docs/rule-block-schema.md` to document `Trigger` optional field and new `enforcement_type`/`trigger` index fields
- feat: add `scripts/ast-grep-runner.sh` — deterministic replacement for the `ast-grep-runner` LLM agent; same JSON contract (`stats`/`findings_by_owner`/`errors`), diff-scoping via changed-file args, merges `rule-checks.sh` output.
- feat: add `scripts/rule-checks.sh` — script-tier (bucket 2) mechanical checks for 11 rules: `go-licensing/license-file-required`, `go-licensing/readme-license-section-required`, `changelog/preamble-frozen`, `git-commit/subject-under-50-chars`, `git-workflow/no-ai-attribution-in-commits`, `go-library/semver-vprefix-tag-required`, `go-tools-versioning/no-tools-go-for-clis`, `go-mod-replace/no-cross-repo-replace`, `python-project-structure/src-layout-required`, `python-project-structure/pyproject-toml-with-hatchling`, `skill-writing/scripts-in-scripts-subdir`.
- docs: deprecate `agents/ast-grep-runner.md` with pointer to `scripts/ast-grep-runner.sh`; update `**Enforcement**:` lines for 11 rules to cite `scripts/rule-checks.sh`.
- feat: transcribe 37 judgment-tier rule recipes into mechanical ast-grep YAMLs (`rules/go/` +31, new `rules/python/` +6) — each rule's prose "ast-grep partial/follow-up" recipe is now a real over-inclusive first-pass filter; mechanical coverage 29 → 66 of 139 rules. `go-mod-replace/no-cross-repo-replace` excluded (no go.mod grammar; doc updated to agent-only enforcement).
- feat: add ast-grep native rule tests — `testConfigs: rule-tests/` in `sgconfig.yml`, 37 test files with ≥2 valid + ≥2 invalid snippets per rule (incl. documented exemption cases); `ast-grep test -c sgconfig.yml` passes 37/37.
- docs: update 19 docs' `**Enforcement**:` lines to cite the new YAML paths, keeping adjudication guidance and dropping the now-redundant pattern prose.
- perf: gate `make precommit` to Full mode only in both `pr-review.md` and `code-review.md` — running the full test suite is CI's job; Standard/Short mode now report "precommit skipped (standard mode) — CI covers lint+test" instead.
- perf: make timing instrumentation opt-in via `REVIEW_TIMING=1` env var in both commands — the per-Owner ts_start/ts_end + jq/grep roll-up (~14 extra tool calls) now only fires when explicitly requested; otherwise skipped entirely.
- perf: add Step 0a-pre short-circuit to `pr-review.md` — if the cwd is already a clean checkout at origin/<SOURCE_BRANCH> HEAD, skip worktree creation/removal entirely (saves ~18 tool calls in the agent pod where cwd is already at PR HEAD).
- perf: tighten ast-grep Step 4.0 preflight in both commands — run exactly one compound check, once; on failure report and skip Step 4. Explicitly forbid further investigation (`which`, `ls rules/`, retry variants) to prevent the 4-probe drift observed in prod.
- perf: change `!git diff HEAD~1` context injection to `!git diff --stat HEAD~1` in `code-review.md` — review steps pull full diffs per-file on demand; the unconditional full diff injection was pure token waste.
- feat(rules): bootstrap `docs/git-commit-guide.md` with 3 `### RULE` blocks (`git-commit/imperative-mood`, `git-commit/subject-under-50-chars`, `git-commit/feature-branch-no-tag`). All judgment-tier; the agent reads commit messages via `git log` rather than diff-time AST patterns. The doc also carries an explicit cross-reference to the pre-existing `git-workflow/no-ai-attribution-in-commits` rule (canonical in `docs/git-workflow.md`) instead of duplicating it.
- feat(rules): mechanical ast-grep YAML for `go-testing/suite-timeout-required`. Flags `func TestXxx(t *testing.T)` bodies that call `GinkgoConfiguration()` but don't assign to `suiteConfig.Timeout` before `RunSpecs`. The only cleanly-tractable of the 5 remaining `go-testing/*` MUST rules — the others need errcheck-equivalent type inference or file-existence checks. Mechanical YAML count: 28 → 29.
- feat(dispatcher): per-Owner timing instrumentation in Step 4b of both `commands/pr-review.md` and `commands/code-review.md` — JSONL log per Owner agent dispatch (event / owner / findings_in / wall_ms) plus roll-up summary. Makes "is this Owner worth dispatching?" answerable with data; previously the funnel ROI was anecdotal.
- Total rules in index after this batch: 131 → 139 (+8 — 5 functional-composition + 3 git-commit; the AI-attribution rule already existed in git-workflow.md). 0-rule docs remaining: 15 → 13 (still ~7 meta-docs of those out of scope). Mechanical YAML count: 28 → 29.

## v0.16.0

- feat(rules): bootstrap `docs/go-functional-composition-pattern.md` with 5 `### RULE` blocks (`go-functional-composition/func-type-name`, `list-type-name`, `list-checks-ctx-done`, `list-wraps-errors-with-ctx`, `multi-method-func-explicit-delegate`). Covers the four load-bearing conventions of the pattern (Func/List naming, ctx-aware iteration, error wrapping with caller context, multi-method nil-safe delegation).
- feat(scripts): new `scripts/acceptance.sh` + `make check-acceptance` Makefile target — 12 fast assertions covering the dispatcher contract that doesn't need an E2E scenario walk: mode coverage (short/standard/full), per-Owner routing + index-to-agent integrity, Step 2.5 context-glob mappings, broken-YAML isolation. Wired into `make precommit` so CI catches dispatcher drift. Closes the 4 acceptance items listed on `[[Refactor coding pr-review to doc-driven rules pipeline]]` task page that were left over from the scenario-cut.

## v0.15.1

- fix(rules): `go-errors/no-fmt-errorf.yml` rewritten as a structural rule. The original `pattern: fmt.Errorf($$$ARGS)` was parsed by tree-sitter Go grammar as a `type_conversion_expression` (because `Type(arg)` is a valid Go type cast at pattern-compile time), so the rule matched no real call sites — silently emitting zero findings since the YAML shipped. Replaced with `kind: call_expression` + structural `selector_expression` match on `fmt.Errorf`. Verified against scenario 004's fixture (`pkg/scenarios-test-fixture/violations.go` on bborbe/maintainer#2): the `Boom` function's `fmt.Errorf` now fires. Scenario 004's `findings_count` floor lifted ≥4 → ≥5.

## v0.15.0

- feat(pipeline): dispatcher refactor for `/coding:pr-review` + `/coding:code-review` — Step 4 replaced with `ast-grep-runner` (mechanical funnel) → per-Owner LLM-tier adjudication → citation validation. Decouples LLM-call count from PR file count; small PR-size now equals small LLM-call count for the same rule coverage. Migrated 13 rule-enforcer agents to the dispatcher contract.
- feat(pipeline): citation validator (`scripts/validate-citations.sh`) — rejects findings whose `rule_id` is not present in `rules/index.json`. Smoke-tested against synthetic hallucination payload.
- feat(pipeline): coverage lint (`scripts/check-coverage.sh`) wired into `make precommit` — fails on dangling enforcement references, orphan YAMLs, and rule-id mismatches between docs and the index.
- feat(dispatcher): fail-fast preflight when `ast-grep` / `sg` binary is missing — both `commands/pr-review.md` Step 4.0 and `agents/ast-grep-runner.md` Step 0 emit a documented error and exit 1 instead of silently looping on `sg --version` (the failure mode observed on coding#34).
- feat(rules): mechanical ast-grep YAML count 20 → 28 across batches 5–6: `go-cli/slog-not-glog-in-new-projects`, `go-glog/use-v-for-debug-not-info`, `go-testing/no-testing-t-direct`, `go-testing/no-stdlib-table-tests`, `go-architecture/constructor-returns-interface`, `go-architecture/no-globals-or-singletons`, `go-architecture/counterfeiter-directive-on-interface`, `go-patterns/bborbe-collection-ptr-not-helpers`, `go-json-error-handler/use-error-code-constants`, `go-k8s-binary/secret-fields-need-display-length`, `go-concurrency/no-raw-go-func`, `go-concurrency/channel-closed-by-sender-only`, `go-cli/cobra-not-stdlib-flag`.
- fix(rules): `nosec-requires-reason.yml` — `pattern-regex` is not a valid ast-grep 0.43 field. Rewritten as `kind: comment` + `all: [regex: '#nosec\b', not.regex: '--']`. The original YAML had been silently parse-failing on every PR review since the rule shipped.
- feat(rules): bootstrap `docs/go-logging-guide.md` with 7 `### RULE` blocks (`no-mixing-slog-and-glog`, `no-log-and-return-error`, `external-call-logs-response`, `no-sensitive-data-in-logs`, `lowercase-log-messages`, `no-tight-loop-without-sampler`, `skip-empty-v2-heartbeats`). Total rules in index: 124 → 131.
- feat(scenarios): new `scenarios/` directory with 4 active E2E acceptance scenarios following the dark-factory scenario writing guide. Each scenario is a manually-walked checklist operators run from any terminal: `001-toolchain-preflight` (dispatcher fail-fasts when ast-grep is absent), `002-clean-pr-zero-findings` (README-only diff emits empty severity sections), `003-scaling-funnel-100-files` (mechanical funnel ≤30s, distinct Owners ≤30), `004-findings-exist-path` (`/coding:pr-review` against the perpetual test PR [bborbe/maintainer#2](https://github.com/bborbe/maintainer/pull/2) surfaces ≥4 findings with valid citations).
- docs: README + `llms.txt` index the 4 active scenarios alongside guides and agents.
- fix(commit): `/coding:commit` no longer classifies `scenarios/` changes as pipeline-only. Scenarios are shipped acceptance contracts (release-relevant, like `docs/` and `rules/`), not dark-factory runtime state — they belong in the changelog. Prompts and specs remain pipeline-only as before. Without this fix, a PR adding only scenario files would route to Workflow E and silently ship without a release-note record (the regression observed retroactively on PR #37 + #40 + #41).

## v0.14.0

- feat(rules): grow `rules/index.json` from 27 to 124 entries (+97 rules across 44 doc families). Most enforceable conventions in `docs/` now carry canonical `### RULE <id> (LEVEL)` blocks consumable by `/coding:pr-review`.
- feat(rules): new rule families bootstrapped — `go-architecture`, `go-prometheus`, `go-testing`, `go-licensing`, `go-doc`, `go-state-machine`, `go-linting`, `go-json-error-handler`, `go-service-impl`, `go-k8s-crd`, `go-functional-options`, `go-mod-replace`, `go-glog`, `go-concurrency`, `go-http-service`, `go-cqrs`, `go-cli`, `go-enum-type`, `go-composition`, `go-build-args`, `go-mod-dependency-fix`, `go-makefile`, `go-patterns`, `go-library`, `go-k8s-binary`, `go-filter`, `go-parse`, `go-validation`, `go-tools-versioning`, `go-boolean-combinator`, `go-mod-dependency-fix`, `agent-cmd`, `python-architecture`, `python-ioc`, `python-logging`, `python-pydantic`, `python-project-structure`, `python-makefile`, `python-factory`, `tdd`, `test-pyramid`, `changelog`, `git-workflow`, `markdown-todo`, `claude-md`, `readme`, `skill-writing`, `teamvault`, `k8s-manifest`, `adr`.
- feat(rules): first mechanical ast-grep YAML for a bootstrapped rule — `rules/go/counter-total-suffix.yml` (enforces `go-prometheus/counter-total-suffix` at lint time). Recipe for struct-literal-field matching codified in `docs/ast-grep-rule-writing-guide.md` (PR #11 → #12).
- feat(precommit): new `make check-index` target wired into the precommit chain — fails loudly when `rules/index.json` is stale relative to the walker output. Closes the gap that turned the PR #9 walker-regen miss into a retroactive PR #10 catch-up.
- docs(trim): trim three oversized guides to rules-only form, moving comprehensive reference content to the maintainer's Obsidian KB so `coding/docs/` stays portable for any plugin installer — `go-prometheus-metrics-guide.md` 2399 → 379 lines, `go-testing-guide.md` 1207 → 428 lines, `agent-command-development-guide.md` 1750 → 347 lines.
- docs(schema): `docs/rule-block-schema.md` now documents the recommended `**Why**:` paragraph and `#### Bad` / `#### Good` example sections — closes a gap where every existing rule block carried Why but the schema doc only described the three required fields.
- chore(rules): CLAUDE.md doc-agent alignment table grew from 13 to 44 entries to match the new rule-family coverage.

## v0.13.0

- docs(trim): trim `docs/go-prometheus-metrics-guide.md` 2399 → 379 lines (rules-only architecture; comprehensive reference moves to maintainer's Obsidian KB).
- docs(trim): trim `docs/go-testing-guide.md` 1207 → 428 lines (same architecture).
- docs(trim): trim `docs/agent-command-development-guide.md` 1750 → 347 lines with 7 pre-canonicalized `### RULE` blocks (`agent-cmd/command-thin`, `no-user-prompts`, `scripts-in-claude-dir`, `command-frontmatter`, `agent-frontmatter`, `single-source-of-truth`, `gap-driven-feedback`).
- feat(rules): add six `### RULE` blocks to `docs/go-prometheus-metrics-guide.md` — `go-prometheus/counter-pre-initialization`, `composed-metrics-interface`, `no-gauge-for-monotonic`, `counter-total-suffix`, `help-string-quality`, `label-naming-consistency`.
- feat(rules): add eight `### RULE` blocks to `docs/go-testing-guide.md` — `go-testing/no-stdlib-table-tests`, `no-testing-t-direct`, `no-bare-error-call`, `suite-test-file-required`, `main-test-with-compiles`, `suite-timeout-required`, `counterfeiter-mocks-required`, `libtime-injection-required`.
- feat(rules): first mechanical ast-grep YAML for `go-prometheus/counter-total-suffix` (`rules/go/counter-total-suffix.yml`) — uses `pattern.context + selector + inside.stopBy + constraints.not.regex` recipe; 4 TP / 0 FP across fixture cases (NewCounterVec, NewCounter, Name-position-agnostic, no false-flag on GaugeOpts/HistogramOpts).
- docs(ast-grep): propagate struct-literal-field-matching recipe to `docs/ast-grep-rule-writing-guide.md` (new section + three pitfall entries + canonical-example pointer).
- feat(precommit): add `make check-index` target; wired into `precommit` chain. Diff-based drift detection on `rules/index.json` — fails loud with actionable error when walker output and committed index diverge. Closes the gap exposed by the agent-cmd-guide trim's walker-regen miss (caught retroactively by the testing-bootstrap PR).
- `rules/index.json` grown 17 → 42 entries across eight rule families: `agent-cmd`, `go-context`, `go-errors`, `go-factory`, `go-http-handler`, `go-prometheus` (new), `go-security`, `go-testing` (new), `go-time`.

## v0.12.0

- feat(rules): add four `### RULE` blocks to `docs/go-http-handler-refactoring-guide.md` — `go-http-handler/no-inline-error-handler`, `go-http-handler/no-inline-background-handler`, `go-http-handler/new-prefix-naming`, `go-http-handler/kebab-case-handler-files`; matching ast-grep YAMLs for the two mechanical rules + `rules/index.json` entries grown from 17 to 21
- feat(rules): add four `### RULE` blocks to `docs/go-security-linting.md` — `go-security/file-perms-too-permissive`, `go-security/dir-perms-too-permissive`, `go-security/nosec-requires-reason`, `go-security/chmod-return-checked`; matching ast-grep YAMLs + `rules/index.json` entries

## v0.11.1

- chore(release): live-verify `github-releaser-agent` plugin-manifest bumping — release commit should rewrite `.claude-plugin/plugin.json` + `.claude-plugin/marketplace.json` version fields alongside the CHANGELOG (feature shipped via `bborbe/maintainer` PR #33).

## v0.11.0

- refactor(check-links): extract inline shell from Makefile target to `scripts/check-links.sh` — enables `shellcheck` linting of the link-check logic
- feat(scan): add `scripts/scan.sh` — run ast-grep rules against external repos
- feat(rules): add two `### RULE` blocks — `go-time/no-time-now-direct`, `go-time/no-time-time-in-fields`; matching ast-grep YAMLs + `rules/index.json` entries
- docs: add `docs/ast-grep-rule-writing-guide.md` — authoring guide for ast-grep YAML rules paired with `### RULE` blocks
- docs: add `docs/go-time-injection.md` — guide for the two new go-time rules
- chore(ast-grep): add `sgconfig.yml` for project discovery; fix root `main.go` glob and expand ignores across all 3 rule YAMLs

## v0.10.0

- feat: add `scripts/build-index.py` — deterministic walker that extracts `### RULE` blocks from `docs/*.md` and emits `rules/index.json`
- docs: add `docs/rule-block-schema.md` — authoritative reference for `### RULE` block contract and `rules/index.json` schema.
- feat: add `make build-index` target — generates `rules/index.json` from `### RULE` blocks in `docs/`
- chore: commit initial `rules/index.json` — single entry for `go-context/cancel-check-in-loop` rule

## v0.9.13

- feat(commit): detect `.maintainer.yaml: release.autoRelease: true` and skip the tag step — `github-releaser-agent` owns the release. New routing rule short-circuits the branch check: master with bot opt-in routes to Workflow A (Unreleased append, no tag). See `[[GitHub Auto-Release Guide]]`.

## v0.9.12

- refactor(auditors): slim `audit-agent`, `audit-skill`, `audit-slash-command` commands to thin delegators — move target-path resolution out of the command body into the `agent-auditor` / `skill-auditor` / `slash-command-auditor` agents (knowledge belongs in the agent), rewrite `<success_criteria>` from invocation-mechanics checks to outcome checks, and normalize `argument-hint` to `[path/...]` style. Behavior unchanged; addresses self-audit findings.

## v0.9.11

- docs(go): add `go-k8s-binary-conventions.md` guide.
- docs(teamvault): add `teamvault-conventions.md` explaining the lookup-key vs raw-secret pattern; make `coding:code-review` aware of it.
- docs(pr-review): mirror `code-review` Step 2.5 — load context-specific conventions during PR review.
- templates: replace bare `make vulncheck` in `Makefile.library` and `Makefile.service` with the structured pattern from `go-skeleton` — adds `VULNCHECK_IGNORE ?= ...` allowlist of OSV IDs, runs govulncheck in JSON mode, and prints a deduplicated table (`OSV id`, `module@version -> fixed_version`, `summary`). Exits non-zero only on unignored findings.
- docs(go-makefile-commands): document new `make vulncheck` behavior, the `VULNCHECK_IGNORE` and `GOVULNCHECK_VERSION` variables, and how to allowlist a new OSV ID per-project.
- chore(release): version bump to `0.9.11` also forces plugin re-discovery of `coding:audit-agent`, `coding:audit-skill`, `coding:audit-slash-command` — fixed in 0.9.10 but never picked up because Claude Code caches command/agent discovery per plugin version (no bump = no re-scan).

## v0.9.10

- fix(auditors): unbreak `coding:audit-agent`, `coding:audit-slash-command`, `coding:audit-skill` commands and their corresponding agents (`agent-auditor`, `slash-command-auditor`, `skill-auditor`). Three slash commands were missing `allowed-tools: Task` in their frontmatter so the Task tool was blocked at invocation. Three agents were missing `effort: high` and used YAML-list `tools:` form (vs comma-string) which Claude Code's plugin loader silently rejected. Net: 3 previously-dead commands and 3 agents now load and function.
- note: Claude Code caches plugin agent/command discovery by plugin version. New agents/commands added at the same version are NOT picked up by `/reload-plugins` — only a version bump triggers re-discovery. Document this for future plugin releases.

## v0.9.9

- docs: clarify CQRS handler-error semantics in `go-cqrs.md` — handler errors do NOT cause kafka replay; the result-sender wrapper emits a single Failure result and commits the offset. Use `ErrCommandObjectSkipped` to suppress noisy Failure results when the caller condition is non-retryable.
- docs: Tighten CHANGELOG header rule in `docs/changelog-guide.md` — everything before the first `##` is frozen; never insert above any header line. Prevents the failure mode where a past `## Unreleased` was placed above the SemVer preamble and later release renames stranded the preamble mid-file.

## v0.9.8

- chore: extract `check-versions` to `scripts/check-versions.sh`; add `make release-check` (`precommit + check-versions`); unwire `check-versions` from `precommit` so drift during development is allowed and alignment is enforced at release time. Add `docs/releasing-coding.md`. Aligns with `dark-factory` / `vault-cli` / `semantic-search` release-gate shape.

## v0.9.7

- Re-align plugin manifests with git tag — `.claude-plugin/plugin.json` and `.claude-plugin/marketplace.json` (both metadata and plugins[0] entries) bumped from `0.8.0` → `0.9.7`. Manifests had drifted across v0.9.x releases.
- Add `make check-versions` precommit target — fails if `CHANGELOG.md` top version, `plugin.json`, and both `marketplace.json` version fields don't match. Prevents future drift.
- Strengthen `CLAUDE.md` "Version Alignment — MANDATORY" section: 4-place rule, precommit enforcement, release checklist update.
- `make check-json` now also validates `marketplace.json` syntax (was only `plugin.json`).

## v0.9.6

- Add `docs/go-http-service-guide.md` — canonical admin endpoint block (`/healthz`, `/readiness`, `/metrics`, `/setloglevel/{level}`, `/gc`, conditional `/resetdb`, `/resetbucket`, `/trigger`, `/sentryalert`, `/testloglevel`), port 9090 convention, K8s `admin/port` / `admin/path` Service annotations for gateway auto-registration, server lifecycle, security boundary, anti-patterns, validation checklist.
- Trim `/setloglevel` wiring snippet from `docs/go-logging-guide.md` (now a one-line reference to `go-http-service-guide.md`); logging guide retains glog level meanings and curl examples.
- Cross-link new guide from `README.md` and `llms.txt` under "Go — HTTP & APIs".

## v0.9.5

- Update `docs/go-tools-versioning-guide.md` with three lessons from the `jira-task-creator` migration:
  - New section "errcheck: Run via golangci-lint, Not Standalone" — recommends running `errcheck` via `.golangci.yml` instead of a standalone Makefile target. Avoids the `GODEBUG=gotypesalias=1` workaround required by `errcheck@v1.10.0` when the project uses Go 1.24+ generic type aliases. Includes the pattern (settings, exclusions) and migration steps.
  - "Don't downgrade during migration" note in the `tools.env` section — when a repo's existing tool version is newer than canonical (e.g. `golangci-lint@v2.12.1` vs canonical `v2.11.4`), keep the newer version. Newer linters often introduce checks that catch real issues; downgrading silently regresses already-clean code.
  - Note in the migration step about indirect-dep auto-population — after rewriting a minimal `go.mod` and bumping direct bborbe deps to `@latest`, indirect deps are typically already at latest via Go's module graph resolution.

## v0.9.4

- Add `docs/go-boolean-combinator-pattern.md` — `And` / `Or` / `Not` combinator pattern for predicate-style interfaces. Captures the convention used by `signalcheck` and the upcoming `truster` package: single-method decision interface, structured result with description, slice-typed combinators, function-typed adapter, fail-safe empty-list handling, full-evaluation audit-trail default. Includes anti-patterns (naked bool returns, nesting via callbacks, vacuous truth in security contexts) and a checklist for new implementations.
- Update `docs/go-filter-pattern.md` Related Patterns — replace the "Specification Pattern" placeholder with a real link to the new combinator guide.
- Index the new guide in `README.md` (Go — Architecture & Patterns table) and `llms.txt`.

## v0.9.3

- Add `templates/migrate-tools-go.sh` — reusable bulk migration script for multi-module repos. Operates on current repo via `git rev-parse --show-toplevel`, finds all `tools.go`, deletes them, bumps every `bborbe/*` dep (direct + indirect) to `@latest`, runs `go mod tidy`, drops obsolete replaces. Idempotent. Used to migrate 128 trading sub-modules in one run.
- Update `docs/go-tools-versioning-guide.md`: bump bborbe deps to `@latest` must include INDIRECT bborbe deps (drop the `// indirect` filter from the grep). Empirical example documented from `backup/service` (indirect `bborbe/kv v1.19.4` was dragging full pollution; bumping to v1.19.6 dropped go.mod from 486 → 93 lines).
- Update `templates/prompt-migrate-tools-go.md` to match the guide (script-driven `@latest` for direct + indirect; multi-module local-replace handling).

## v0.9.2

- Update `docs/go-tools-versioning-guide.md` with `bborbe/* @latest` recipe — script-driven dep bump replaces fragile manual version enumeration. New step in migration procedure: `grep '^	github.com/bborbe/' go.mod | grep -v '// indirect\|=>' | awk '{print $1}' | xargs -I {} go get {}@latest`
- Add post-migration verification step (zero pollution check): `grep -E '(cellbuf|go-header|go-diskfs|golangci-lint|osv-scanner|ginkgolinter|charmbracelet/x|denis-tingaikin)' go.mod` must return zero matches
- Add four new pitfalls based on agent multi-module migration experience: one unbumped bborbe dep brings cascade back; `go mod why` is the diagnostic; hardcoded version lists in prompts truncate; multi-module local-path replaces stay
- Update `templates/prompt-migrate-tools-go.md` to match: explicit `@latest` step, post-tidy pollution check, multi-module replace handling, renumbered steps to 11

## v0.9.1

- Add `templates/prompt-migrate-tools-go.md` — dark-factory prompt template for migrating Go libraries from `tools.go` to `tools.env` + Makefile `@version` pattern. Self-contained with full migration steps, references the guide, includes verification checks. Copy to each bborbe lib's `prompts/in-progress/` to drive the migration via dark-factory.

## v0.9.0

- Add `docs/go-tools-versioning-guide.md` covering the migration from `tools.go` to `tools.env` + Makefile `@version` pattern for CLI tool version pinning. Documents why `tools.go` is harmful (transitive dep pollution, cascade through library imports, permanent replace workarounds), the canonical `tools.env` source-of-truth, `go run pkg@$(VERSION)` invocation pattern, `//go:generate` directive update, the 7-step migration procedure, dependency-tree-based migration order, and pitfalls (gosec "dev" cosmetic, `go run` ignoring local replaces, `go mod tidy -e` truncation, osv-scanner v2.3.2+ broken upstream).
- Add canonical `templates/tools.env` listing the version pin for every CLI tool (addlicense, counterfeiter, errcheck, ginkgo, goimports-reviser, golangci-lint, golines, go-modtool, gosec, govulncheck, osv-scanner). Pinned `OSV_SCANNER_VERSION=v2.3.1` since v2.3.2+ is broken upstream.
- Update `templates/Makefile.library` and `templates/Makefile.service` to `include tools.env` and use `go run pkg@$(VERSION)` everywhere instead of `go run -mod=mod pkg`. Switch `golangci-lint` import path to v2 (`github.com/golangci/golangci-lint/v2/cmd/golangci-lint`).
- Remove `templates/tools.go` — superseded by the `tools.env` + Makefile pattern.

## v0.8.0

- Add `docs/go-state-machine-pattern.md` covering the phase-dispatched state machine pattern for long-running, resumable, multi-process workflows. Documents core structure (Phase enum, Status enum, Result envelope, dispatcher), Status-vs-Phase distinction with controller persistence rule, heterogeneous phases (pure-Go and external runners), external controller contract, four backward-edge patterns (Interventional Reset, Phase Unrolling, Sub-Phase loop, Circuit Breaker), parallel sub-phases via `bborbe/run`, anti-patterns with paired `[GOOD]`/`[BAD]` examples, and testing guidance. Generic Order/Customer/Product domain throughout. Indexed in README.md and llms.txt under Go Architecture & Patterns. Reference-only guide (no matching agent — fits CLAUDE.md exemption for pattern guides).

## v0.7.1

- Extend `docs/go-build-args-guide.md` with a "Vendor handling" section clarifying that `go mod vendor` is a build-time concern, not a precommit concern. `vendor/` is gitignored in the canonical layout; `Makefile.precommit`'s `ensure` target deletes any lingering `vendor/` and uses `-mod=mod`; `Makefile.docker`'s `build` target regenerates vendor just-in-time before `docker build`. Automation that edits Go code (dark-factory prompts, CI stages) should run `go mod tidy` when deps change but NEVER `go mod vendor` — the precommit step wipes it out immediately after. Prevents ~1–2 min of wasted time per prompt execution in repos that follow this pattern.

## v0.7.0

- Add `docs/go-build-args-guide.md` covering the three standard build-time injection values — `BUILD_GIT_VERSION` (from `git describe --tags --always --dirty`), `BUILD_GIT_COMMIT` (from `git rev-parse --short HEAD`), and `BUILD_DATE` — across all four participating files per service: `Makefile.docker` build-args, `Dockerfile` ARG/ENV/LABEL blocks (with OCI `org.opencontainers.image.*` labels), the Argument struct with matching `env:` tags, and the startup log. Integrates with the shared `github.com/bborbe/metrics` v0.5.0 package's `BuildInfoMetrics` helper — publishes a single `build_info{version, commit}` gauge whose value is the build timestamp in Unix seconds, with service identification via the Prometheus `job` label. Includes a rollout checklist and canonical PromQL queries for deployment-age alerting and rollout-state visibility.

## v0.6.0

- Add `docs/go-mod-replace-guide.md` covering when to use `replace` in `go.mod` (monorepo siblings yes, cross-repo no) with GOOD/BAD examples and antipatterns.
- Add `docs/k8s-manifest-guide.md` covering Kubernetes manifest layout: `k8s/` folder next to code, one-resource-per-file, type-suffix filename convention (`-deploy.yaml`, `-svc.yaml`, etc.), env-substituted placeholder pattern (`{{ "KEY" | env }}`), thin Makefile delegating to shared fragments, secret templating, and antipatterns. Aligned with `github.com/bborbe/go-skeleton/k8s` reference layout.
- Expand `docs/go-kubernetes-crd-controller-guide.md` §2a with a naming convention section (group/kind/plural/scope rules) and rewrite §3 code generation setup: `tools.go` pins `k8s.io/code-generator` via `cmd/validation-gen` import, and `hack/update-codegen.sh` sources `kube_codegen.sh` from `$GOMODCACHE` (resolved via `go list -m -f '{{.Dir}}'`) instead of `vendor/` — since shell scripts aren't vendored by `go mod vendor`. Drops the `go mod vendor` prerequisite from the workflow.
- Update `docs/go-mocking-guide.md` to require package-prefixed test suite filenames (`<package>_suite_test.go`) matching Ginkgo's `ginkgo bootstrap` default; removes bare `suite_test.go` references across the guide.

## v0.5.0

- Add `go-architecture-assistant` + `python-architecture-assistant` agents plus `/coding:audit-architecture` command. Detect naive extractions (helpers pulled out just to satisfy `funlen`/`C901` — called once, generic names, same-file same-type), package/module boundary violations, dependency direction errors, layering leaks, and missing abstraction seams. Wired into `/coding:code-review full` alongside `srp-checker` (unit-level SRP stays there; architecture agents cover cross-unit).
- Both agents include a `Concrete patterns` section with 6 (Go) / 5 (Python) high-confidence rules distilled from real-codebase audits: (1) committed `.bak`/`.orig` backup files, (2) dead abstraction (interface/Protocol + impl + zero external callers), (3) empty-chain seam (interface method whose chain is always empty — silent noop), (4) repetitive decode/apply god function (5+ `if key in data { parse; assign }` blocks → apply-map or patch DTO), (5) Go-only: god factory file vs composition root (false-positive guard: free-function factory files >500 LoC are legitimate composition roots, split by subsystem not by package), (6) typos in exported API (`Exectuor`, `Recieve`, etc.). Each rule has deterministic detection commands, generic examples (User/Order only), structural fixes, and false-positive guards.

## v0.4.2

- Enforce package-prefix convention for all counterfeiter mock filenames and `--fake-name` values across `go-mocking-guide.md`, `go-patterns.md`, `go-architecture-patterns.md`, `go-prometheus-metrics-guide.md`, and `go-kubernetes-crd-controller-guide.md`. Prevents collisions in the flat `mocks/` directory when two packages export interfaces with the same name (e.g. `formatter.Formatter` vs `status.Formatter`).
- Update k8s CRD guide snippet with example showing `controller-k8s-connector.go` / `ControllerK8sConnector` naming.

## v0.4.1

- Scrub `go-kubernetes-crd-controller-guide.md` of employer-internal references (sm-octopus, trading examples); replace with public bborbe repo references (bborbe/alert, bborbe/cqrs) and generic example domains
- Fix invalid Go syntax `XPreserveUnknownFields: &true` → `ptr.To(true)` using `k8s.io/utils/ptr`
- Rename "What to NOT do" heading to "Antipatterns" per guide style

## v0.4.0

- Add `go-kubernetes-crd-controller-guide.md` covering CRD types, generated clientset, self-install, event-handler pattern, and deliberate exclusions (no Lister, no WaitForCacheSync, no separate YAML manifest)
- Add `/coding:audit-guide` command + `guide-auditor` agent for auditing coding guides against style/structure/indexing/self-containment standards; explicit forbidden-term grep blocks work-context leakage (seibert, octopus, trading domain, personal paths)
- Improve `go-time-injection.md`

## v0.3.1

- Fix agent paths to use canonical plugin path `~/.claude/plugins/marketplaces/coding/docs/`
- Clarify definition-of-done to follow all guides, not just language-specific ones

## v0.3.0

- Rewrite README.md per readme-guide.md (add Overview, Requirements, Quick Start, Contributing; CI and license badges; collapse agents into details; reorder commands; fix license to BSD-2-Clause)
- Add GitHub Actions CI workflow running `make precommit` on push and PRs
- Fix Makefile check-links silent-fail bug (pipe subshell swallowed `EXIT=1`) and allow directory links (`-f` → `-e`); strip anchors before check
- Add `check-json` target validating `.claude-plugin/plugin.json`
- Add sentinel error naming convention (`ErrXxx`) and backwards-compat alias pattern to go-error-wrapping-guide.md

## v0.2.2

- commit: Read project CLAUDE.md as step 2 of detection — honors project-specific release checklists (extra files to bump, version-sync rules) that the generic workflow would otherwise miss

## v0.2.1

- Add go-mod dependency fix guide
- Skip license checks for private repos
- Improve factory guide
- Sync plugin version to v0.2.0 and add release checklist to CLAUDE.md
- Improve /commit to detect unreleased commits since last tag on clean working tree

## v0.2.0

- Add readme-guide.md and claude-md-guide.md for README.md vs CLAUDE.md separation
- Update documentation-guide.md with CLAUDE.md overview and links to specific guides

## v0.1.0
- Add finder agents for self-contained check-guides
- Add templates, remove personal paths from agents
- Add vscode and intellij skills, archive old commands
- Add go-write-test, improve-guide, go-version commands with agents
- Remove personal paths from shared plugin docs
- Add 6 metrics patterns to prometheus guide
- Split go-quality-assistant into focused agents aligned with docs
- Add vendor counterfeiter detection to go-test-quality-assistant
- Add file organization rules to go-quality-assistant

## v0.0.3
- Make plugin self-contained: add all agents referenced by commands
- Add coding: prefix to agent references in commands
- Add pre-implementation-assistant, license-assistant, godoc-assistant, go-version-manager, shellcheck-assistant

## v0.0.2
- Trim to 4 essential commands: code-review, pr-review, check-guides, commit
- Trim to 12 agents required by those commands
- Remove 9 non-essential commands and 10 unused agents

## v0.0.1
- Restructure as Claude Code plugin with .claude-plugin/ metadata
- Move all guides into docs/ subdirectory
- Add 12 shareable slash commands (code-review, pr-review, check-guides, etc.)
- Add 22 shareable agents (go-quality-assistant, srp-checker, etc.)
- Add llms.txt index for AI agent discovery
- Add Makefile with link validation
- Rewrite README as human-first reference with tables
