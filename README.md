# Coding

[![CI](https://github.com/bborbe/coding/actions/workflows/ci.yml/badge.svg)](https://github.com/bborbe/coding/actions/workflows/ci.yml)
[![License: BSD-2-Clause](https://img.shields.io/badge/License-BSD--2--Clause-blue.svg)](LICENSE)

Opinionated coding guidelines, quality review agents, and slash commands for Go and Python — packaged as a [Claude Code](https://docs.claude.com/claude-code) plugin.

## Overview

Writing consistent, idiomatic code across a large codebase is hard. This plugin bundles 50+ opinionated guides (Go architecture, error handling, testing, HTTP handlers, Python structure, Git workflow, documentation) together with specialized Claude Code agents that enforce them on your code. Install once, then run `/coding:local-review` or `/coding:pr-review` to review your work against the full ruleset.

## Requirements

- [Claude Code](https://docs.claude.com/claude-code) CLI installed

## Install

```bash
claude plugin marketplace add bborbe/coding
claude plugin install coding
```

Update:

```bash
claude plugin marketplace update coding
claude plugin update coding@coding
```

## Quick Start

Review your current branch against all guidelines:

```
/coding:pr-review
/coding:pr-review --security        # security review mode: derived model + six trait groups + verifier gate + Security Findings report
```

Review local uncommitted changes in selector mode (default — in-session classify, then one fresh-context adjudicator dispatch) or full mode (per-owner dispatch, concurrent agents):

```
/coding:local-review            # selector mode (default)
/coding:local-review full       # per-owner dispatch
```

Audit the whole codebase (severity-filtered, baseline-aware):

```
/coding:code-review              # whole codebase, Must Fix + Should Fix only
/coding:code-review --include-optional         # add Nice to Have
/coding:code-review --refresh-baseline         # write current findings to .code-review-baseline.yaml
```

Find relevant guides before starting work:

```
/coding:check-guides "add Prometheus metrics to HTTP handler"
```

Commit with changelog and version bump:

```
/coding:commit
```

## Commands

| Command | Description |
|---------|-------------|
| `/coding:pr-review` | Branch diff vs target — selector mode default; full mode = per-owner dispatch; add `--security` to run the security review pipeline |
| `/coding:local-review [short\|selector\|full]` | Local uncommitted/recent diff vs `HEAD~1` — selector mode default; add `--security` for the security review pipeline |
| `/coding:code-review [--include-optional] [--refresh-baseline]` | Whole-codebase audit — severity-filtered (Must + Should) + baseline-aware (`.code-review-baseline.yaml`); add `--security` for the security review pipeline |
| `/coding:architecture-review [directory]` | Deep whole-codebase architectural review — top-down + dimensions, consolidated Must/Should/Could |
| `/coding:check-guides "task"` | Find relevant guides before implementation |
| `/coding:commit` | Git commit with changelog and versioning |
| `/coding:go-write-test [basic\|standard\|integration]` | Generate Go tests for changed files |
| `/coding:github-release [target] [--dry-run]` | Release a git repo (cwd, dir, or `owner/repo` clone-to-tmp) — classify bump, rewrite header, commit, tag, push, PR fallback |
| `/coding:go-version [check\|update]` | Check/update Go version across project files |
| `/coding:improve-guide [file]` | Refactor guide into structured rule sets |
| `/coding:audit-guide [file]` | Audit guide against style, structure, and indexing |
| `/coding:audit-agent [file]` | Audit agent against Agent & Command Development Guide |
| `/coding:audit-skill [path]` | Audit skill directory against Claude Code Skill Writing Guide |
| `/coding:audit-slash-command [file]` | Audit slash command against Agent & Command Development Guide |
| `/coding:self-improve` | Review THIS session; propose ≤2 durable improvements to memory/commands/agents/skills (inline, two-phase) |
| `/coding:vscode [dir]` | Open VS Code in directory |
| `/coding:intellij [dir]` | Open IntelliJ IDEA in directory |

## Guides

All guides live in [`docs/`](docs/) and can be read standalone without the plugin.

### Go — Architecture & Patterns

| Guide | Description |
|-------|-------------|
| [Architecture Patterns](docs/go-architecture-patterns.md) | Interface → Constructor → Struct → Method |
| [Service Implementation](docs/go-service-implementation-patterns.md) | Decision frameworks, type design |
| [Factory Pattern](docs/go-factory-pattern.md) | Dependency composition |
| [Functional Options](docs/go-functional-options-pattern.md) | Flexible constructors |
| [Functional Composition](docs/go-functional-composition-pattern.md) | Composable function types |
| [Enum Pattern](docs/go-enum-type-pattern.md) | String-based enums |
| [Filter Pattern](docs/go-filter-pattern.md) | Composable predicates |
| [Boolean Combinator Pattern](docs/go-boolean-combinator-pattern.md) | And / Or / Not for predicate interfaces |
| [Parse Pattern](docs/go-parse-pattern.md) | Custom type conversion |
| [CQRS](docs/go-cqrs.md) | Command Query Separation |
| [Composition](docs/go-composition.md) | Struct embedding |
| [Concurrency](docs/go-concurrency-patterns.md) | Goroutines, channels |
| [Efficient Service](docs/go-efficient-service-guide.md) | Low idle CPU and memory: push over poll, GOMEMLIMIT, bounded caches, K8s sizing, budgets |
| [State Machine](docs/go-state-machine-pattern.md) | Phase-dispatched workflows, resumable multi-step processes |
| [Package Layout](docs/go-package-layout-guide.md) | Flat `pkg/` default; subpackage split triggers |

### Go — Code Quality

| Guide | Description |
|-------|-------------|
| [Error Wrapping](docs/go-error-wrapping-guide.md) | bborbe/errors patterns |
| [Context Cancellation](docs/go-context-cancellation-in-loops.md) | ctx.Done() in loops |
| [Time Injection](docs/go-time-injection.md) | bborbe/time, CurrentDateTimeGetter |
| [GoDoc](docs/go-doc-best-practices.md) | Documentation standards |
| [Logging](docs/go-logging-guide.md) | Structured logging |
| [glog Levels](docs/go-glog-guide.md) | glog verbosity-level discipline (legacy projects) |
| [Design Patterns](docs/go-patterns.md) | Common Go patterns |

### Go — Testing

| Guide | Description |
|-------|-------------|
| [Testing Guide](docs/go-testing-guide.md) | Ginkgo v2 + Gomega |
| [Test Types](docs/go-test-types-guide.md) | Unit vs integration vs e2e |
| [Mocking Guide](docs/go-mocking-guide.md) | Counterfeiter patterns |
| [TDD Guide](docs/tdd-guide.md) | Red-green-refactor |

### Go — Infrastructure

| Guide | Description |
|-------|-------------|
| [Makefile Commands](docs/go-makefile-commands.md) | Build targets |
| [Build Args](docs/go-build-args-guide.md) | BUILD_GIT_VERSION / BUILD_GIT_COMMIT / BUILD_DATE injection + Prometheus `build_info` |
| [Dockerfile](docs/go-dockerfile-guide.md) | Multi-stage Dockerfile + Makefile.docker buca block, scratch vs tooling runtime |
| [Tools Versioning](docs/go-tools-versioning-guide.md) | `tools.env` + Makefile `@version` pattern, discriminating-stderr vulncheck |
| [Library Guide](docs/go-library-guide.md) | Library structure |
| [CLI Guide](docs/go-cli-guide.md) | CLI patterns |
| [Validation](docs/go-validation-framework-guide.md) | Input validation |
| [Prometheus Metrics](docs/go-prometheus-metrics-guide.md) | Metrics implementation |
| [Licensing](docs/go-licensing-guide.md) | License management |
| [Precommit](docs/go-precommit.md) | Pre-commit workflow |
| [Replace Directive](docs/go-mod-replace-guide.md) | When to use `replace` in go.mod |
| [Linting](docs/go-linting-guide.md) | Static analysis |
| [Security Linting](docs/go-security-linting.md) | Security analysis |
| [Security Review Guide](docs/security/security-review-guide.md) | Comprehensive security rule base (mechanical, judgment, invariant tiers) |
| [Security Review Pipeline](docs/security/security-review-pipeline.md) | Per-review evidence-pointered security model derivation (entry points, resources, invariants) |
| [Kubernetes CRD Controller](docs/go-kubernetes-crd-controller-guide.md) | CRD types, informer, self-install |
| [Kubernetes Manifest Layout](docs/k8s-manifest-guide.md) | `k8s/` folder, filename suffixes, templating |

### Go — HTTP & APIs

| Guide | Description |
|-------|-------------|
| [HTTP Service](docs/go-http-service-guide.md) | Canonical admin endpoint block, port 9090, gateway annotations |
| [HTTP Handlers](docs/go-http-handler-refactoring-guide.md) | Handler organization |
| [REST API Naming](docs/rest-api-naming-guide.md) | Plural collections, singular singletons, kebab-case, query params, actions |
| [JSON Error Handler](docs/go-json-error-handler-guide.md) | Structured error responses |

### Python

| Guide | Description |
|-------|-------------|
| [Project Structure](docs/python-project-structure.md) | src/ layout, pyproject.toml |
| [Architecture](docs/python-architecture-patterns.md) | Constructor injection |
| [Factory Pattern](docs/python-factory-pattern.md) | Dependency composition |
| [IoC / DI](docs/python-ioc-guide.md) | Protocol vs ABC |
| [Pydantic](docs/python-pydantic-guide.md) | Data validation |
| [Logging](docs/python-logging-guide.md) | Structured logging |
| [CLI Arguments](docs/python-cli-arguments-guide.md) | argparse, BaseSettings |
| [Makefile Commands](docs/python-makefile-commands.md) | Build targets |

### Node.js

| Guide | Description |
|-------|-------------|
| [Service Guide](docs/node-service-guide.md) | Config, logging, health, metrics, shutdown, k8s couplings |
| [Makefile Commands](docs/node-makefile-commands.md) | Build targets |

### Rust

| Guide | Description |
|-------|-------------|
| [Quality Guide](docs/rust-quality-guide.md) | Errors and panics, ownership and API design, unsafe and FFI, concurrency and UI, persistence |

### Workflows & Documentation

| Guide | Description |
|-------|-------------|
| [Git Commit](docs/git-commit-guide.md) | Commit workflow |
| [Git Workflow](docs/git-workflow.md) | Branching strategy |
| [Changelog](docs/changelog-guide.md) | CHANGELOG.md format |
| [Definition of Done](docs/definition-of-done.md) | Completion checklist |
| [Documentation Guide](docs/documentation-guide.md) | README, docs/, PRDs |
| [README Guide](docs/readme-guide.md) | README.md standards |
| [PRD Guide](docs/prd-guide.md) | Product Requirements |
| [ADR Guide](docs/adr-guide.md) | Architecture Decisions |
| [Architecture Dimensions](docs/architecture-dimensions-guide.md) | Whole-codebase behavioral review — 8 dimensions (data flow, failure, concurrency, observability, drift) |
| [Code Smell Vocabulary](docs/code-smell-vocabulary.md) | Fowler's 12 structural smells, language-agnostic — shared by the Go/Python/Node review passes |
| [Maintainability Review](docs/maintainability-review-guide.md) | Language-agnostic maintainability smells in changed files outside the language rule families — comments restating code, dead code, bandaids, speculative abstraction, naming/size drift |
| [Markdown & Todos](docs/markdown-todo-guide.md) | Formatting standards |

### Claude Code Authoring

| Guide | Description |
|-------|-------------|
| [Agent & Command Development](docs/agent-command-development-guide.md) | Agent + slash-command authoring standards |
| [Skill Writing](docs/claude-code-skill-writing-guide.md) | Claude Code skill directory structure |
| [Rule Block Schema](docs/rule-block-schema.md) | `### RULE` block contract and index schema |
| [ast-grep Rule Writing Guide](docs/ast-grep-rule-writing-guide.md) | ast-grep YAML conventions for mechanical rule enforcement |
| [Selector Mode Guide](docs/selector-mode-guide.md) | In-session classify + adjudicate procedure for `--selector` mode |
| [Self-Containment](docs/self-containment-guide.md) | Keep an agent-authored diff free of leaked planning context |

### Frontend

| Guide | Description |
|-------|-------------|
| [Vue 3 + TypeScript](docs/vue3-typescript-frontend-guide.md) | Composition API, Vite |
| [Astro](docs/astro-development-guide.md) | Astro framework |
| [Go Web UI (React + Vite)](docs/go-react-web-ui-guide.md) | Go service UI: React, TypeScript, Vite, `go:embed`, SSE |

## Agents

Agents are invoked by commands — you rarely call them directly. Each reads its matching guide as source of truth.

<details>
<summary><b>Go Quality (standard mode, 7 agents)</b></summary>

| Agent | Doc | Checks |
|-------|-----|--------|
| `go-quality-assistant` | `go-architecture-patterns.md` | Naming, file layout, logging, concurrency, transactions |
| `go-context-assistant` | `go-context-cancellation-in-loops.md` | context.Background(), missing ctx.Done() in loops |
| `go-error-assistant` | `go-error-wrapping-guide.md` | fmt.Errorf, bare return err, missing wrapping |
| `go-time-assistant` | `go-time-injection.md` | time.Time in structs, time.Now() in production |
| `go-factory-pattern-assistant` | `go-factory-pattern.md` | Factory compliance, zero-business-logic |
| `go-http-handler-assistant` | `go-http-handler-refactoring-guide.md` | Handler organization, inline detection |
| `go-test-coverage-assistant` | `go-testing-guide.md` | Test coverage gaps |

</details>

<details>
<summary><b>Go Quality (full mode adds 8 more)</b></summary>

| Agent | Doc | Checks |
|-------|-----|--------|
| `go-metrics-assistant` | `go-prometheus-metrics-guide.md` | Metric types, naming, labels, pre-init |
| `godoc-assistant` | `go-doc-best-practices.md` | GoDoc completeness and format |
| `go-test-quality-assistant` | `go-testing-guide.md` | Ginkgo/Gomega patterns, mock usage |
| `go-security-specialist` | `go-security-linting.md` | Vulnerabilities, OWASP |
| `srp-checker` | — | Single Responsibility Principle (unit-level) |
| `go-architecture-assistant` | — | Cross-unit architecture, naive extractions, layering, boundaries |
| `architecture-dimensions-assistant` | `architecture-dimensions-guide.md` | Whole-codebase behavioral review — data flow, failure, concurrency, observability, drift |
| `go-version-manager` | — | Go version currency |
| `go-tooling-assistant` | `go-makefile-commands.md` | Makefile, tools.go |

</details>

<details>
<summary><b>Other agents</b></summary>

| Agent | Description |
|-------|-------------|
| `license-assistant` | LICENSE file, headers, README section |
| `readme-quality-assistant` | README.md completeness |
| `shellcheck-assistant` | Shell script quality |
| `python-quality-assistant` | Python code quality |
| `node-quality-assistant` | Node.js service quality |
| `rust-quality-assistant` | Rust code quality — errors, ownership, unsafe, concurrency, persistence |
| `python-architecture-assistant` | Cross-module architecture, naive extractions, layering, boundaries |
| `context7-library-checker` | Library API currency |
| `go-test-writer-assistant` | Generate Go tests |
| `guide-improvement-assistant` | Refactor guides |
| `guide-auditor` | Audit guides against style/structure/indexing |
| `agent-auditor` | Audit agent files against Agent & Command Development Guide |
| `slash-command-auditor` | Audit slash commands against Agent & Command Development Guide |
| `skill-auditor` | Audit skills against Claude Code Skill Writing Guide |
| `simple-bash-runner` | Run build commands |
| `pre-implementation-assistant` | Find relevant guides |
| `coding-guidelines-finder` | Search docs/ |
| `release-changelog-assistant` | Classify semver bump from `## Unreleased` + optionally rewrite to conventional-prefix style; invoked by `/coding:commit` Workflow B, `/coding:github-release`, and K8s `agent/github-releaser` |
| `project-docs-finder` | Search project docs/ |
| `security-verifier` | Security-mode post-adjudication falsification gate — attempts to falsify high-severity findings before they emit (precision vs the judge's recall) |
| `self-containment-assistant` | Adjudicates the self-containment rule family over a diff's changed files — steering-echo judgment rule + script-tier severity grading |
| `maintainability-assistant` | Adjudicates the maintainability rule family over a diff's changed non-owned files — comments restating code, dead code, bandaids, speculative abstraction, naming/size drift |
| `selector-adjudicator` | Read-only fresh-context adjudicator for selector-mode reviews — judges the applicable rules over the diff in a context that never saw the authoring conversation |

</details>

## Acceptance Scenarios

End-to-end acceptance walks for the doc-driven review pipeline, following the [dark-factory scenario writing guide](https://github.com/bborbe/dark-factory/blob/master/docs/rules/scenario-writing.md). Each scenario file under [`scenarios/`](scenarios/) is a manually-walked checklist; promote `draft → active` after the first successful walk.

| # | Scenario | Validates |
|---|---|---|
| 001 | [toolchain-preflight](scenarios/001-toolchain-preflight.md) | Step 4.0 / Step 0 preflight blocks exit 1 with documented stderr when `ast-grep` / `sg` is absent from PATH |
| 002 | [clean-pr-zero-findings](scenarios/002-clean-pr-zero-findings.md) | `/coding:local-review master` against a zero-violation diff produces empty Must Fix / Should Fix / Nice to Have (no LLM hallucination) |
| 003 | [scaling-funnel-100-files](scenarios/003-scaling-funnel-100-files.md) | 100-file synthetic fixture: mechanical funnel ≤30s, distinct Owners ≤30 (structural ceiling on Step 4b LLM calls) |
| 004 | [findings-exist-path](scenarios/004-findings-exist-path.md) | `/coding:pr-review` against the stable test PR [bborbe/maintainer#2](https://github.com/bborbe/maintainer/pull/2): Step 4a surfaces ≥4 findings, every Owner has an agent file, citation discipline holds |
| 007 | [security-idor-confirmed](scenarios/007-security-idor-confirmed.md) | `--security` review of an order app with a seeded ownership-check bypass: verifier confirms the invariant IDOR finding (counterevidence_checked populated) and blocking holds |
| 008 | [security-idor-rejected-by-verifier](scenarios/008-security-idor-rejected-by-verifier.md) | `--security` review of an order app guarded by a service-layer ownership check: verifier rejects the naive IDOR claim (reject_reason recorded), no finding, no blocking |
| 009 | [security-toolchain-fail-closed](scenarios/009-security-toolchain-fail-closed.md) | toolchain findings pass citation validation; invariant findings fail closed without a model; a `--security` deps pass surfaces a vulnerable dependency as Must-Fix, never a silent skip |
| 010 | [security-zero-findings](scenarios/010-security-zero-findings.md) | `--security` review of a clean generic Go app: Security Findings section with zero findings + Security Model provenance block, no blocking |

## Contributing

Issues and pull requests welcome at [github.com/bborbe/coding](https://github.com/bborbe/coding).

Guides are the source of truth — agents enforce them. To propose a rule change, edit the relevant file in `docs/` and open a PR.

## License

BSD-2-Clause. See [LICENSE](LICENSE).
