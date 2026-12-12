# PR Review Summary

This review was performed against the diff. The following findings were identified.

#### Must Fix (Critical)
- `agent-cmd/agent-frontmatter`: The agent file `agents/my-agent.md:3` is missing required frontmatter fields. Every agent must have `description`, `allowed_tools`, and `trigger` fields defined.
- `agent-cmd/command-thin`: The slash command handler directly implements business logic instead of delegating to a specialist agent. Move the implementation to a dedicated agent.

#### Should Fix (Important)
- `git-commit/conventional-subject-required`: This PR introduces a user-facing change but no commit subject is conventional, so the release would emit no entry.
  Write a `feat:` / `fix:` / `perf:` / `revert:` commit subject, or add a `Changelog: skip` trailer.

#### Nice to Have (Optional)
None.

#### Selector Mode: Classify Traceability
- `agent-cmd/gap-driven-feedback`: Consider adding a feedback loop to capture agent performance metrics.
- `agent-cmd/single-source-of-truth`: The information about agent capabilities is duplicated in two places.
