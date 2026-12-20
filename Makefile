SHELL := /bin/bash

.PHONY: precommit
precommit: check-links check-changelog-fold test-changelog-unreleased-fold test-changelog-fold-stall test-changelog-from-commits test-commit-conventional-subject test-ast-grep-runner-truncation test-rule-checks-argv check-json check-index check-coverage check-acceptance check-rule-tests check-rust-scan-fixtures bench-test check-manifests

.PHONY: bench
bench:
	@python3 bench/run.py $(BENCH_ARGS)

.PHONY: bench-test
bench-test:
	@echo "bench-test: running bench unit tests..."
	@python3 -m unittest discover -s bench -p 'test_*.py' 2>&1

.PHONY: check-acceptance
check-acceptance:
	@bash scripts/acceptance.sh

.PHONY: check-rule-tests
check-rule-tests:
	@ast-grep test -c sgconfig.yml

.PHONY: check-rust-scan-fixtures
check-rust-scan-fixtures:
	@bash scripts/check-rust-scan-fixtures.sh

.PHONY: release-check
release-check: precommit check-versions
	@echo "ready to release"

.PHONY: check-links
check-links:
	@bash scripts/check-links.sh

.PHONY: check-changelog-fold
check-changelog-fold:
	@bash scripts/check-changelog-fold.sh

# The PR-time half of the pair. The guard itself is deliberately NOT in
# `precommit`: it compares the branch against a base ref (default origin/master)
# and fails when that ref is unresolvable, which is the default state of a
# shallow CI checkout — so it runs from the reusable workflow, and here only on
# demand.
.PHONY: check-changelog-unreleased-fold
check-changelog-unreleased-fold:
	@bash scripts/check-changelog-unreleased-fold.sh

# Its FIXTURE tests, by contrast, belong in `precommit`: each case builds its own
# throwaway repository, so they need no history, tags or network, and they cover
# the four verdict branches plus the awk-escape regression.
.PHONY: test-changelog-unreleased-fold
test-changelog-unreleased-fold:
	@bash scripts/tests/test-changelog-unreleased-fold.sh

.PHONY: test-changelog-fold-stall
test-changelog-fold-stall:
	@bash scripts/tests/test-changelog-fold-stall.sh

# Fixture tests for scripts/changelog-from-commits.py: the filter, the
# one-bullet-per-(PR,type) grouping, the `Changelog: skip` escape hatch, and
# the last-tag range.
.PHONY: test-changelog-from-commits
test-changelog-from-commits:
	@bash scripts/tests/test-changelog-from-commits.sh

# Fixture tests for the git-commit/conventional-subject-required rule: a
# non-conventional subject fails, a conventional one passes, a `Changelog:
# skip` trailer passes, and a hand-written opt-out is not checked.
.PHONY: test-commit-conventional-subject
test-commit-conventional-subject:
	@bash scripts/tests/test-commit-conventional-subject.sh

# Fixture tests for the bounded, argv-free finding construction in
# scripts/ast-grep-runner.sh: a 131072-byte match, an interpolated message over
# its bound, the exact-bound and split-rune helper cases, and a two-match run.
.PHONY: test-ast-grep-runner-truncation
test-ast-grep-runner-truncation:
	@bash scripts/tests/test-ast-grep-runner-truncation.sh

# Fixture tests for the bounded, argv-free finding construction and aggregate in
# scripts/rule-checks.sh: a 200-finding fixture whose combined map exceeds
# 131072 bytes, the pre-fix exit-126 baseline, and the argv greps.
.PHONY: test-rule-checks-argv
test-rule-checks-argv:
	@bash scripts/tests/test-rule-checks-argv.sh

.PHONY: check-json
check-json:
	@echo "Validating plugin JSON..."
	@python3 -m json.tool .claude-plugin/plugin.json > /dev/null
	@python3 -m json.tool .claude-plugin/marketplace.json > /dev/null
	@echo "plugin.json + marketplace.json OK"

.PHONY: check-versions
check-versions:
	@bash scripts/check-versions.sh

.PHONY: check-manifests
check-manifests:
	@echo "Testing bump-plugin-manifests.py..."
	@python3 scripts/test_bump_plugin_manifests.py 2>&1

.PHONY: build-index
build-index:
	@python3 scripts/build-index.py > rules/index.json
	@echo "rules/index.json updated"

.PHONY: check-coverage
check-coverage:
	@bash scripts/check-coverage.sh

.PHONY: check-index
check-index:
	@python3 scripts/build-index.py > /tmp/coding-rules-index-check.json
	@if ! diff -q rules/index.json /tmp/coding-rules-index-check.json > /dev/null 2>&1; then \
		echo "ERROR: rules/index.json is stale. Run 'make build-index' and commit the result."; \
		diff -u rules/index.json /tmp/coding-rules-index-check.json | head -40; \
		rm -f /tmp/coding-rules-index-check.json; \
		exit 1; \
	fi
	@rm -f /tmp/coding-rules-index-check.json
	@echo "rules/index.json up-to-date"
