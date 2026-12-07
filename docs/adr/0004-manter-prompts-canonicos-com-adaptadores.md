# ADR-0004 — Keep canonical prompts with per-tool adapters

- Status: Accepted
- Date: 2026-09-11

## Context

Claude Code, Codex and OpenCode discover commands, Skills and permissions in
different formats. Copying the prompts in full into each integration would make
the behavior diverge over time.

## Decision

Keep the full planning and review protocol in `.claude/commands/`. The other
integrations are adapters:

- `.opencode/commands/` uses relative symlinks to the canonical prompts, and
  `.opencode/agents/` defines the permissions;
- `.agents/skills/` contains short Codex Skills that load the canonical prompts;
- `.codex/config.toml` and `.codex/hooks.json` handle permissions and
  notification, without duplicating the role protocol.

## Consequences

- A behavior change is made in a single prompt body.
- The adapters must stay small and aligned.
- `aif install` distributes all adapters, even when a project uses only one orchestrator.
- Tool-specific fields remain in their integration layers.
