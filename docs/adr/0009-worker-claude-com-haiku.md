# ADR-0009 — Use Haiku at medium effort for the Claude Code worker

- Status: Accepted
- Date: 2026-10-10

## Context

ADR-0007 put the Claude Code worker on Sonnet at medium effort. The argument
against the Claude worker was quota: it is the role that consumes the most
tokens, and the quota is the same as the orchestrator's. Haiku 5.5 costs a
fraction of Sonnet per token, accepts effort levels from `low` to `max`, and
defaults to `medium`. The plan arrives ready from the orchestrator, and the
reviewer checks the result. So the worker does not need the most capable model.

While verifying the command, we found that `--effort medium` does not always
take effect. In tests, we captured the real Claude Code request with a local server:

- With Claude Code 2.1.285, the alias `haiku` opens Haiku 4.5. That model has no
  effort setting, and the request goes out with a `budget_tokens` of 32k, with no
  warning. In 2.1.295, the same alias already opens Haiku 5.5.
- With the full ID `claude-haiku-5-5`, both versions send Haiku 5.5 with
  `effort: medium`. The older one only warns `unrecognized_model`.
- `CLAUDE_CODE_EFFORT_LEVEL`, if exported in the shell, overrides `--effort`: with
  `CLAUDE_CODE_EFFORT_LEVEL=high`, the request went out with `effort: high` despite
  `--effort medium`.

## Decision

The Claude Code worker now uses Haiku 5.5 at medium effort, and the command
printed by `aif` looks like this:

```bash
CLAUDE_CODE_EFFORT_LEVEL="${AIF_WORKER_EFFORT:-medium}" \
  claude --model "${AIF_WORKER_MODEL:-claude-haiku-5-5}" \
  --permission-mode acceptEdits \
  --settings .claude/aif-worker.json \
  --append-system-prompt-file REASONIX.md
```

- **Model by full ID.** The alias depends on the Claude Code version. The full ID
  works the same in every version tested. Switching generations becomes an
  explicit edit in the package.
- **Effort through the variable, without `--effort`.** The variable at the start
  of the command applies only to the worker's session and overrides any value
  exported in the shell. With it, the flag is redundant. The `VAR=value command`
  syntax works in bash and zsh, on macOS and Linux.
- **Medium, not high.** `high` reduces the cases where Haiku calls a change done
  without running the tests, but costs more. The worker's contract already says to
  run the test command and forbids reporting success with failing tests, and the
  reviewer catches what slips through. Whoever wants another level uses `AIF_WORKER_EFFORT`.

The menu keeps two options. The second becomes `Claude Code +
claude-haiku-5-5 (esforço medium)`. Sonnet remains available through
`AIF_WORKER_MODEL=sonnet`.

## Consequences

- The Claude worker spends much less quota per task. ADR-0007's argument in favor
  of Reasonix, saving quota, gets weaker, but Reasonix remains the default and is
  still the worker from another model family.
- A `changes_required` review costs one `/revisar` from the orchestrator. If
  Haiku at `medium` generates too many rejections, the fix is to raise
  `AIF_WORKER_EFFORT` or change the default, without touching the flow.
- A `maxEffortLevel` in the settings, or an organization-wide cap, can still lower
  the effort. It never goes above `medium`.
- Tasks already opened with the Claude worker store only `worker: claude`. Their
  `aif status` now prints the new command.
- An old Claude Code version warns `unrecognized_model`. The warning is harmless,
  but it is worth keeping the CLI up to date.

## Relations

- Replaces the "Model and effort" item of
  [ADR-0007](0007-escolher-worker-por-tarefa.md). The rest of that record still applies.
