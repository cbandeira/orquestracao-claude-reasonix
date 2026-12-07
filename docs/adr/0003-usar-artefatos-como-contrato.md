# ADR-0003 — Use on-disk artifacts as the contract between agents

- Status: Accepted
- Date: 2026-08-27

## Context

The agents run in independent applications and share no session memory. The
framework needs to transfer intent and verdicts without depending on an SDK, a
proprietary protocol, or one model having access to the other's conversation.

## Decision

Use two ephemeral artifacts in the worktree:

- `.ai/current-task.md` contains the analysis, plan, files, tests, criteria,
  risks, constraints and assumptions;
- `.ai/review.json` contains the status, summary and issues with severity.

`aif` validates the minimum structure of the plan and the schema of the verdict.
`CRITICAL`, `HIGH` or `MEDIUM` issues always block `accept`. Both files are
ignored by Git and excluded from the commit.

## Consequences

- Any orchestrator capable of following the contract can take part in the flow.
- The state stays inspectable and editable by the user.
- Compatibility depends on the stability of the mandatory headings and the JSON schema.
- Changes to the contract require coordinated updates of the CLI, prompts,
  adapters and documentation.
