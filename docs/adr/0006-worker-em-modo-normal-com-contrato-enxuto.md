# ADR-0006 — Run the worker in Normal mode with a lean contract

- Status: Accepted (the Reasonix-specific parts were superseded by
  [ADR-0010](0010-trocar-reasonix-por-opencode-como-worker.md))
- Date: 2026-09-27

## Context

Up to version 1.2.0, the orchestrator ended planning, and the rejected review,
with a `/goal` block to paste into Reasonix: a complete *task contract* — Context,
Request, Output format, Constraints and Pause policy — wrapped in frame lines.

In practice, the worker sometimes looped in Goal. The Reasonix documentation
confirms the cause: Goal has no default limit on rounds, turns, time or rounds
without progress, and it continues until the model itself judges the task
complete or stuck. A ceiling exists only if someone configures
`[agent] goal_token_budget`. The user began deleting the `/goal` and the frame
lines before pasting, and pasting only what was necessary.

Much of the block also repeated what the worker already receives: Reasonix loads
the project's `REASONIX.md` on its own every turn, and that file points to
`.ai/implementer.md`, which already defines the output format, the pause policy
and the prohibitions on commit, push and editing the verdict. Those prohibitions,
in turn, were only text: with Full access permission, nothing enforced them.

Finally, Reasonix scans the project's `.agents/` and `.claude/` folders for
skills and commands, and therefore sees the `planejar` and `revisar` files
installed for the orchestrators.

## Decision

The worker runs in Normal mode, with neither Goal nor Plan, and with the
permission set to Workspace access.

The handoff from the orchestrator to the worker is a status line outside a code
block and, inside it, only what gets pasted: the contract in
`.ai/current-task.md`, the Request, the plan's own Constraints and the closing
line `PRONTO → devolva ao orquestrador.` Permanent worker rules live in
`REASONIX.md` and `.ai/implementer.md`, not in the pasted block.

The worker's prohibitions are now enforced by the tool. `aif install` merges into
the project root's `reasonix.toml` `[permissions] deny` rules for `git commit`,
`push`, `merge`, `rebase`, `reset`, any `aif` call and writes to
`.ai/review.json`, plus `[skills] disable_implicit_invocation = true`.

This file is local state, not history: Reasonix writes each "Always allow" into
it, with an absolute path, and creates it if it does not exist. That is why it
goes in `.gitignore`, `aif open` copies it into each worktree — as it already
does with `.ai/implementer.md` — and `aif accept` never commits it. The merge is
done key by key, to preserve the `allow` rules Reasonix has already written.

## Consequences

- The worker's turn ends when it reports; the attempt limit comes from
  `.ai/implementer.md`, not from a Goal budget.
- The pasted block is short and does not need editing before pasting.
- The `deny` rules apply in any permission mode, including Full access, and to
  every part of a compound command.
- In Reasonix, lists do not add up across config files: the project's `deny`
  replaces the global config's. `install` warns when there are global rules to copy.
- The guardrails apply only on the machine where `install` ran; they do not
  travel through the repository to other people. This is the price of the file
  also being where Reasonix stores local approvals.
- The model does not invoke skills on its own in the project; the user still
  calls them with `/skill`. This replaces the old reminder to disable, in the
  global config, Reasonix's review skills.
- ADR-0001 remains valid; only the format of the block the user transfers
  between interfaces changes.

## Relations

- Complements [ADR-0001](0001-separar-orquestracao-implementacao-e-aceite.md)
  and [ADR-0003](0003-usar-artefatos-como-contrato.md).
