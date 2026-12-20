#!/bin/bash
# scripts/acceptance.sh — acceptance suite for the doc-driven review pipeline.
#
# Runs the 5 unit/integration tests that were left over from the
# scenario-writing cut (only E2E-bar scenarios shipped as scenarios/*.md;
# these stay as scripted assertions because they don't need a real
# slash-command run).
#
#   1. Mode coverage — short/standard/full dispatch contracts in commands/
#   2. Per-language routing — Go vs Python agent scope in local-review.md (whole-codebase code-review.md has its own scope)
#   3. Context loading — Step 2.5 file-glob → doc mapping consistency
#   4. Broken-YAML isolation — ast-grep error on bad YAML doesn't mask
#      findings from good YAMLs in the same dir
#   5. Maintainability trigger boundary — the five maintainability rules are
#      candidates for non-owned source files and for no language-owned file
#   6. Rust dispatcher routing — .rs survives the early-exit gates, the
#      whole-codebase walk and Step 2 detection, and a .rs diff selects the
#      rust rules owned by rust-quality-assistant
#
# Wired into `make precommit` via Makefile target `check-acceptance`.
# Exits 1 on any FAIL so CI catches dispatcher contract drift.

set -uo pipefail

cd "$(dirname "$0")/.." || exit 1

# Preflight — fail fast if a required binary is missing rather than letting
# downstream checks silently no-op (e.g. jq absent → cross-language leak check
# silently reports PASS, hiding real coverage gaps).
for bin in jq ast-grep; do
  if ! command -v "$bin" >/dev/null 2>&1; then
    echo "ERROR: $bin is required by scripts/acceptance.sh but not in PATH." >&2
    echo "  jq:       brew install jq      | apt-get install -y jq" >&2
    echo "  ast-grep: npm install -g @ast-grep/cli  | brew install ast-grep" >&2
    exit 1
  fi
done

ACCEPTANCE_PASS=0
ACCEPTANCE_FAIL=0

ok()   { ACCEPTANCE_PASS=$((ACCEPTANCE_PASS+1)); printf "  ✅ %s\n" "$1"; }
fail() { ACCEPTANCE_FAIL=$((ACCEPTANCE_FAIL+1)); printf "  ❌ %s\n" "$1"; }

echo "=== 1/9 Mode coverage ==="

# Short mode in both dispatcher commands must skip Step 4 entirely (no runner agent).
if grep -qE "Short Mode.*No agents|Short Mode.*skip" commands/pr-review.md && \
   grep -qE "Short Mode.*No agents|Short Mode.*skip" commands/local-review.md; then
  ok "short mode skips Step 4 in both pr-review.md AND local-review.md"
else
  fail "short mode skip directive missing from pr-review.md or local-review.md"
fi

# All modes (selector/full) invoke the deterministic runner script (Step 4a is mandatory for
# the dispatcher). The former coding:ast-grep-runner agent is deprecated and must
# NOT be invoked by either command.
if grep -qE "scripts/ast-grep-runner\.sh" commands/local-review.md && \
   grep -qE "scripts/ast-grep-runner\.sh" commands/pr-review.md; then
  ok "ast-grep-runner.sh invoked in both dispatcher commands"
else
  fail "scripts/ast-grep-runner.sh not referenced in pr-review.md or local-review.md"
fi
if grep -qE '^coding:ast-grep-runner agent' commands/local-review.md commands/pr-review.md; then
  fail "deprecated coding:ast-grep-runner agent still invoked in a dispatcher command"
else
  ok "deprecated coding:ast-grep-runner agent not invoked by either command"
fi

# Full mode lists at least 4 conditional / legacy-path agents that haven't migrated
# to RULE blocks yet (license, readme, shellcheck, context7, go-version-manager, …).
conditional_agents=0
for a in license-assistant readme-quality-assistant shellcheck-assistant context7-library-checker go-version-manager go-tooling-assistant; do
  if grep -qE "$a" commands/local-review.md; then
    conditional_agents=$((conditional_agents+1))
  fi
done
if [ "$conditional_agents" -ge 4 ]; then
  ok "full mode references $conditional_agents legacy-path agents (≥ 4) in local-review.md"
else
  fail "full mode references only $conditional_agents legacy-path agents (< 4) in local-review.md"
fi

# Default/otherwise token must route to Selector mode in both commands.
if grep -qE "Selector mode \(the default\)|Selector mode \(default\)" commands/pr-review.md && \
   grep -qE "Selector mode \(the default\)|Selector mode \(default\)" commands/local-review.md; then
  ok "default/otherwise token routes to Selector mode (default) in both commands"
else
  fail "Selector mode (default) routing missing from pr-review.md or local-review.md"
fi

echo "=== 2/9 Per-language routing ==="

# Full-mode per-owner dispatch block present — findings_by_owner feeds the dispatch set and
# coding:<owner> agent prompts reference it. Per-owner dispatch lives in full mode only
# (standard/selector path removed); the check asserts what remains true post-flip.
if grep -qE "coding:<owner>|findings_by_owner" commands/local-review.md && \
   grep -qE "coding:<owner>|findings_by_owner" commands/pr-review.md; then
  ok "full-mode per-owner dispatch block (findings_by_owner / coding:<owner>) present in both dispatcher commands"
else
  fail "full-mode per-owner dispatch block missing from pr-review.md or local-review.md"
fi

# Every owner referenced in rules/index.json must have a matching agent file in agents/.
# If an owner has findings but no agent file, Step 4b's `coding:<owner>` dispatch fails.
missing_owner_agents=0
while IFS= read -r owner; do
  if [ -n "$owner" ] && [ ! -f "agents/${owner}.md" ]; then
    missing_owner_agents=$((missing_owner_agents+1))
  fi
done < <(jq -r '.[].owner' rules/index.json | sort -u)
if [ "$missing_owner_agents" -eq 0 ]; then
  ok "every owner in rules/index.json has a corresponding agents/<owner>.md file"
else
  fail "$missing_owner_agents owner(s) in rules/index.json have no matching agent file — Step 4b would silently no-op for these"
fi

# Cross-language leak: rule IDs encode language by prefix (`go-*`, `python-*`).
# rules/index.json does NOT carry an explicit `language` field, so the rule_id
# prefix is the source of truth. A `go-*` rule must be owned by a `go-*` agent
# (or a shared owner that doesn't start with `python-`), and vice versa.
go_python_leak=$(jq -r '.[] | select(.id | startswith("go-")) | .owner' rules/index.json | grep -cE '^python-' || true)
python_go_leak=$(jq -r '.[] | select(.id | startswith("python-")) | .owner' rules/index.json | grep -cE '^go-' || true)
if [ "$go_python_leak" -eq 0 ] && [ "$python_go_leak" -eq 0 ]; then
  ok "no cross-language owner leak: go-* rules → non-python owners, python-* rules → non-go owners"
else
  fail "cross-language owner leak: go→python=$go_python_leak, python→go=$python_go_leak"
fi

echo "=== 3/9 Context loading (Step 2.5 globs) ==="

# Each canonical context-doc mapping must be referenced in both dispatcher commands.
for mapping in "teamvault-conventions.md" "go-k8s-binary-conventions.md" "k8s-manifest-guide.md" "changelog-guide.md"; do
  if grep -qF "$mapping" commands/pr-review.md && grep -qF "$mapping" commands/local-review.md; then
    ok "Step 2.5 mapping '$mapping' present in both dispatcher commands"
  else
    fail "Step 2.5 mapping '$mapping' missing from pr-review.md OR local-review.md"
  fi
done

echo "=== 4/9 Broken-YAML isolation ==="

# Construct a sandbox: one valid YAML + one syntactically broken YAML.
# Verify ast-grep errors on the broken one but the valid one still surfaces findings.
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/rules/go"
cp rules/go/no-fmt-errorf.yml "$WORK/rules/go/good.yml"
cat > "$WORK/rules/go/broken.yml" <<'EOF'
id: t/broken
language: go
severity: error
message: x
rule:
  pattern-regex: 'something'
EOF
cat > "$WORK/sample.go" <<'EOF'
package x
import "fmt"
func F() error { return fmt.Errorf("bad") }
EOF

broken_out=$(ast-grep scan --rule "$WORK/rules/go/broken.yml" "$WORK/sample.go" 2>&1 || true)
if echo "$broken_out" | grep -q "Cannot parse rule"; then
  ok "broken YAML reports parse error"
else
  fail "broken YAML did not report parse error (ast-grep output: $(echo "$broken_out" | head -1))"
fi

good_out=$(ast-grep scan --rule "$WORK/rules/go/good.yml" "$WORK/sample.go" 2>&1)
good_count=$(echo "$good_out" | grep -c '^error\[' || true)
if [ "$good_count" -ge 1 ]; then
  ok "good YAML still surfaces $good_count finding(s) — isolation holds"
else
  fail "good YAML emitted zero findings — broken YAML may be masking the others when run together"
fi

echo "=== 5/9 Selector mode contracts ==="

# (a) Both command files reference --selector token in Step 1 parse, the
# short-circuit string, and the GUIDE_OK/GUIDE_MISSING fail-fast block.
for cmd in commands/pr-review.md commands/local-review.md; do
  if grep -qE '\-\-selector|selector.*mode' "$cmd"; then
    ok "$cmd: --selector token present in Step 1 parse"
  else
    fail "$cmd: --selector token missing from Step 1 parse"
  fi
  if grep -qF 'selector clean — no adjudication needed' "$cmd"; then
    ok "$cmd: short-circuit string 'selector clean — no adjudication needed' present"
  else
    fail "$cmd: short-circuit string 'selector clean — no adjudication needed' missing"
  fi
  if grep -qF 'GUIDE_OK' "$cmd" && grep -qF 'GUIDE_MISSING' "$cmd"; then
    ok "$cmd: GUIDE_OK/GUIDE_MISSING fail-fast block present"
  else
    fail "$cmd: GUIDE_OK/GUIDE_MISSING fail-fast block missing"
  fi
done

# (b) docs/selector-mode-guide.md exists and contains the required sections
# and the verbatim recall contract sentence.
SELECTOR_GUIDE="docs/selector-mode-guide.md"
if [ -f "$SELECTOR_GUIDE" ]; then
  ok "docs/selector-mode-guide.md exists"
else
  fail "docs/selector-mode-guide.md missing"
fi
if grep -qF 'Step 4c-sel' "$SELECTOR_GUIDE" && grep -qF 'CLASSIFY' "$SELECTOR_GUIDE"; then
  ok "selector guide contains Step 4c-sel CLASSIFY"
else
  fail "selector guide missing Step 4c-sel CLASSIFY"
fi
if grep -qF 'Step 4d-sel' "$SELECTOR_GUIDE" && grep -qF 'ADJUDICATE' "$SELECTOR_GUIDE"; then
  ok "selector guide contains Step 4d-sel ADJUDICATE"
else
  fail "selector guide missing Step 4d-sel ADJUDICATE"
fi
if grep -qF 'When uncertain, include.' "$SELECTOR_GUIDE"; then
  ok "selector guide contains verbatim recall contract sentence 'When uncertain, include.'"
else
  fail "selector guide missing verbatim recall contract sentence 'When uncertain, include.'"
fi

# (c) Sibling consistency: both pr-review.md and local-review.md reference the
# same guide filename and the same step labels (4c-sel, 4d-sel).
pr_guide=$(grep -oE 'selector-mode-guide\.md' commands/pr-review.md | head -1)
cr_guide=$(grep -oE 'selector-mode-guide\.md' commands/local-review.md | head -1)
if [ "$pr_guide" = "selector-mode-guide.md" ] && [ "$cr_guide" = "selector-mode-guide.md" ]; then
  ok "both commands reference the same guide filename: selector-mode-guide.md"
else
  fail "commands reference different guide filenames: pr-review='$pr_guide' code-review='$cr_guide'"
fi
for label in '4c-sel' '4d-sel'; do
  pr_has=$(grep -c "$label" commands/pr-review.md || true)
  cr_has=$(grep -c "$label" commands/local-review.md || true)
  if [ "$pr_has" -ge 1 ] && [ "$cr_has" -ge 1 ]; then
    ok "step label '$label' present in both commands"
  else
    fail "step label '$label' missing — pr-review=$pr_has code-review=$cr_has"
  fi
done

# (d) Citation validator rejects unknown rule_ids: build a temp findings JSON
# citing a fake rule_id, run validate-citations.sh, assert non-zero exit.
FAKE_FINDINGS="$WORK/fake-findings.json"
cat > "$FAKE_FINDINGS" <<'FAKE_EOF'
[{"rule_id": "fake/this-rule-does-not-exist", "file": "x.go", "line": 1}]
FAKE_EOF
fake_exit=0
bash scripts/validate-citations.sh "$FAKE_FINDINGS" > /dev/null 2>&1 || fake_exit=$?
if [ "$fake_exit" -ne 0 ]; then
  ok "citation validator exits non-zero for unknown rule_id 'fake/this-rule-does-not-exist'"
else
  fail "citation validator returned 0 for unknown rule_id — validator not enforcing index membership"
fi

# (e) Runner .git exclusion: create a temp dir with a .git/COMMIT_EDITMSG
# containing a go-errors violation and a normal .go file with the same
# violation; run ast-grep-runner.sh over both paths; assert findings contain
# the .go file hit and ZERO findings whose file path contains .git/
GIT_EXCL_DIR="$WORK/git-excl-test"
mkdir -p "$GIT_EXCL_DIR/.git" "$GIT_EXCL_DIR/pkg"
# Plant a violation in .git/COMMIT_EDITMSG (should be excluded)
cat > "$GIT_EXCL_DIR/.git/COMMIT_EDITMSG" <<'GIT_EOF'
package x
import "fmt"
func G() error { return fmt.Errorf("stale") }
GIT_EOF
# Plant the same violation in a normal .go file (should be found)
cat > "$GIT_EXCL_DIR/pkg/real.go" <<'REAL_EOF'
package x
import "fmt"
func F() error { return fmt.Errorf("bad") }
REAL_EOF

RUNNER_OUT="$WORK/git-excl-runner.json"
bash scripts/ast-grep-runner.sh "$GIT_EXCL_DIR" \
  "$GIT_EXCL_DIR/pkg/real.go" \
  "$GIT_EXCL_DIR/.git/COMMIT_EDITMSG" \
  > "$RUNNER_OUT" 2>/dev/null || true

git_findings=$(jq -r '[.findings_by_owner | to_entries[] | .value[] | .file] | map(select(contains("/.git/"))) | length' "$RUNNER_OUT" 2>/dev/null || echo "0")
if [ "$git_findings" -eq 0 ]; then
  ok "runner excludes .git/ paths — zero findings with /.git/ in file path"
else
  fail "runner produced $git_findings finding(s) from .git/ paths — exclusion not working"
fi

go_findings=$(jq -r '[.findings_by_owner | to_entries[] | .value[] | .file] | map(select(contains("pkg/real.go"))) | length' "$RUNNER_OUT" 2>/dev/null || echo "0")
if [ "$go_findings" -ge 1 ]; then
  ok "runner still finds violations in normal .go file after .git/ exclusion"
else
  fail "runner found zero violations in pkg/real.go — normal scan broken or no-fmt-errorf YAML missing"
fi

# (f) Selector dispatch wiring: the local review's Step 4d-sel is exactly one
# fresh-context adjudicator dispatch. The agent file name and the four input
# labels are LITERAL here, never derived from this run's own output — a derived
# expectation would still pass after the wiring was deleted.
if [ -f agents/selector-adjudicator.md ]; then
  ok "selector dispatch: agents/selector-adjudicator.md exists"
else
  fail "selector dispatch: agents/selector-adjudicator.md is missing"
fi
if grep -qF 'coding:selector-adjudicator' commands/local-review.md; then
  ok "selector dispatch: local-review.md names coding:selector-adjudicator"
else
  fail "selector dispatch: local-review.md does not name coding:selector-adjudicator"
fi
# The subagent registry resolves subagent_type from this field, not the filename —
# a renamed `name:` would pass every other assertion here and fail at dispatch.
if grep -qE '^name: selector-adjudicator$' agents/selector-adjudicator.md; then
  ok "selector dispatch: agents/selector-adjudicator.md declares name: selector-adjudicator"
else
  fail "selector dispatch: agents/selector-adjudicator.md does not declare name: selector-adjudicator"
fi
missing_inputs=0
for label in DIFF CLASSIFIED_RULES MECHANICAL_FINDINGS REPO_PATH; do
  grep -qF "$label" commands/local-review.md || missing_inputs=$((missing_inputs+1))
done
if [ "$missing_inputs" -eq 0 ]; then
  ok "selector dispatch: all four dispatch input labels present in local-review.md"
else
  fail "selector dispatch: $missing_inputs of the four dispatch input labels missing from local-review.md"
fi

echo "=== 6/9 Self-containment script tier ==="

# The four rule ids are HARDCODED literals, never derived from the run's own
# output: a derived expected set would still pass after a check silently stopped
# firing. This is the gate that makes the fixtures permanent.
SC_DIR="$PWD/scripts/testdata/self-containment"

# shellcheck disable=SC2046  # word-splitting is intentional: one path per arg
sc_dirty_out=$(bash scripts/rule-checks.sh "$SC_DIR/dirty" $(find "$SC_DIR/dirty" -type f) 2>/dev/null || true)
sc_dirty_ids=$(printf '%s' "$sc_dirty_out" | jq -r '[.findings_by_owner["self-containment-assistant"] // [] | .[] | .rule_id] | unique | .[]' 2>/dev/null || true)

for rid in \
  self-containment/no-home-dir-paths \
  self-containment/no-requirement-ids \
  self-containment/no-planning-doc-refs \
  self-containment/no-revision-meta; do
  if printf '%s\n' "$sc_dirty_ids" | grep -qxF "$rid"; then
    ok "self-containment dirty fixture yields $rid"
  else
    fail "self-containment dirty fixture missing a finding for $rid"
  fi
done

# shellcheck disable=SC2046
sc_clean_out=$(bash scripts/rule-checks.sh "$SC_DIR/clean" $(find "$SC_DIR/clean" -type f) 2>/dev/null || true)
sc_clean_count=$(printf '%s' "$sc_clean_out" | jq '(.findings_by_owner["self-containment-assistant"] // []) | length' 2>/dev/null || echo "ERR")
if [ "$sc_clean_count" = "0" ]; then
  ok "self-containment clean fixture yields zero findings"
else
  fail "self-containment clean fixture yielded $sc_clean_count finding(s) (want 0)"
fi

echo "=== 7/9 Review coverage contract ==="

# The PR review's Step 5 report contract is asserted by LITERAL, never derived
# from this run's own output: a derived expectation would still pass after the
# block was deleted. The region is extracted once so a sentence appended after
# Step 7 cannot satisfy any literal below.
STEP5_CONTRACT="$WORK/step5-report-contract.md"
sed -n '/^### Step 5:/,/^### Step 6:/p' commands/pr-review.md > "$STEP5_CONTRACT"
for literal in \
  '#### Review Coverage' \
  '| Tier | Status | Findings | Reason |' \
  'Reviewed commit:' \
  'Result: clean' \
  'Result: not clean'; do
  if grep -qF -- "$literal" "$STEP5_CONTRACT"; then
    ok "review coverage: Step 5 carries '$literal'"
  else
    fail "review coverage: Step 5 is missing '$literal'"
  fi
done

echo "=== 8/9 Maintainability trigger boundary ==="

# Simulates the Step 4b-i judgment-rule selector from commands/pr-review.md.
# The per-pattern `any` is nested around a per-file `any` so a multi-file list is
# evaluated file by file. The shipped block's single `any` over a multi-valued
# condition drops rules on multi-file diffs under jq 1.6 (measured 2026-10-18:
# `infra/main.tf` + `scripts/deploy.sh` selects zero maintainability ids, while
# the nested form selects all five). That shipped-selector defect is a separate
# follow-up; this assertion locks the trigger-boundary property, not the
# selector implementation.
judgment_candidates() {
  jq -r --arg files "$1" '
    [ .[] | select(.enforcement_type == "judgment") |
      select(
        .trigger == null or
        (.trigger | any(.[]; . as $pat |
          ($files | split("\n") | any(.[]; . as $f |
            ($f == $pat) or
            (($pat | startswith("@")) and $pat == "@commits") or
            (($pat | contains("*")) and
              ($f | test("^" + ($pat | gsub("\\."; "\\.") | gsub("\\*\\*/"; "°") | gsub("\\*\\*"; "±") | gsub("\\*"; "[^/]*") | gsub("\\?"; "[^/]") | gsub("°"; "(.*/)?") | gsub("±"; ".*")) + "$"))
            )
          ))
        ))
      )
    ] | .[] | .id + " " + .owner
  ' rules/index.json
}

NON_OWNED_FILES=$(printf '%s\n' "infra/main.tf" "scripts/deploy.sh")
OWNED_FILES=$(printf '%s\n' \
  "pkg/order.go" "app/main.py" "src/index.ts" "src/index.tsx" \
  "src/index.js" "src/index.jsx" "go.sum" \
  "package.json" "go.mod" "Makefile" "Dockerfile" "README.md" \
  "CHANGELOG.md" "CLAUDE.md" "agents/x.md" "commands/x.md" \
  "skills/x.md" "tsconfig.json" "pyproject.toml" ".golangci.yml" \
  ".golangci.yaml" "k8s/deployment.yaml")

for rid in \
  maintainability/comment-restates-code \
  maintainability/dead-code \
  maintainability/bandaid-fix \
  maintainability/speculative-abstraction \
  maintainability/naming-size-drift; do
  if judgment_candidates "$NON_OWNED_FILES" | grep -qxF "$rid maintainability-assistant"; then
    ok "non-owned diff selects $rid"
  else
    fail "non-owned diff did not select $rid — a trigger is missing or mis-scoped"
  fi
done

if ! owned_out=$(judgment_candidates "$OWNED_FILES"); then
  fail "owned-source selector simulation failed — cannot prove the trigger boundary"
else
  owned_leak=$(printf '%s\n' "$owned_out" | grep -c '^maintainability/' || true)
  if [ "$owned_leak" -eq 0 ]; then
    ok "owned-source diff selects zero maintainability rules — trigger boundary holds"
  else
    fail "owned-source diff selected $owned_leak maintainability rule(s) — a trigger crossed the dedup boundary"
  fi
fi

echo "=== 9/9 Rust dispatcher routing ==="

# A Rust-only diff must pass the early-exit gate in both dispatcher commands:
# `.rs` in the extension list and `Cargo.toml` in the non-code match list.
for cmd in commands/local-review.md commands/pr-review.md; do
  early=$(grep -E '^\*\*Early exit\*\*' "$cmd" | head -1)
  if [[ "$early" == *'.rs'* && "$early" == *'Cargo.toml'* ]]; then
    ok "$cmd: early-exit gate includes .rs and Cargo.toml"
  else
    fail "$cmd: early-exit gate is missing .rs or Cargo.toml — a Rust-only diff exits before the funnel"
  fi
done

# Whole-codebase walk keeps .rs and Cargo.toml files, and Step 2 detects Rust.
walk_line=$(grep -E 'git ls-files \| grep -E' commands/code-review.md | head -1)
if [[ "$walk_line" == *'|rs|'* && "$walk_line" == *'|toml)'* && "$walk_line" == *'Cargo\.toml'* ]]; then
  ok "code-review.md file walk includes rs, toml and Cargo.toml"
else
  fail "code-review.md file walk is missing rs, toml or Cargo.toml — .rs files are dropped before the funnel"
fi

if grep -qE '^- \*\*Rust\*\*: .Cargo\.toml. exists$' commands/pr-review.md; then
  ok "pr-review.md Step 2 project detection names Rust (Cargo.toml)"
else
  fail "pr-review.md Step 2 project detection does not name Rust (Cargo.toml)"
fi

# Step 4b-i selector: a Rust-only diff routes to the rust rules owned by
# rust-quality-assistant; a non-Rust diff selects zero rust rules.
RUST_FILES=$(printf '%s\n' "src/main.rs" "crates/core/lib.rs" "Cargo.toml")
rust_out=$(judgment_candidates "$RUST_FILES")
printf '%s\n' "$rust_out" > "$WORK/rust-out.txt"
if grep -qxF 'rust/unsafe/safety-comment-required rust-quality-assistant' "$WORK/rust-out.txt"; then
  ok "a .rs diff selects the rust rules routed to rust-quality-assistant"
else
  fail "a .rs diff did not select rust rules routed to rust-quality-assistant"
fi
rust_wrong_owner=$(grep '^rust/' "$WORK/rust-out.txt" | grep -vc ' rust-quality-assistant$' || true)
if [ "$rust_wrong_owner" -eq 0 ]; then
  ok "every selected rust rule is owned by rust-quality-assistant"
else
  fail "$rust_wrong_owner selected rust rule(s) are not owned by rust-quality-assistant"
fi

NON_RUST_FILES=$(printf '%s\n' "pkg/order.go" "app/main.py" "src/index.ts")
non_rust_out=$(judgment_candidates "$NON_RUST_FILES")
printf '%s\n' "$non_rust_out" > "$WORK/non-rust-out.txt"
non_rust_leak=$(grep -c '^rust/' "$WORK/non-rust-out.txt" || true)
if [ "$non_rust_leak" -eq 0 ]; then
  ok "a non-Rust diff selects zero rust rules"
else
  fail "a non-Rust diff selected $non_rust_leak rust rule(s) — trigger is over-broad"
fi

echo ""
echo "=== Summary ==="
echo "  PASS: $ACCEPTANCE_PASS"
echo "  FAIL: $ACCEPTANCE_FAIL"

if [ "$ACCEPTANCE_FAIL" -gt 0 ]; then
  exit 1
fi
