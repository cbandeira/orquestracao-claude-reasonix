# ADR-0007 — Choose the worker per task

- Status: Accepted (the Claude worker's model and effort were replaced by
  [ADR-0009](0009-worker-claude-com-haiku.md); the Reasonix option was replaced
  by OpenCode in [ADR-0010](0010-trocar-reasonix-por-opencode-como-worker.md))
- Date: 2026-09-30

## Context

Until now the worker was always Reasonix with DeepSeek. It is a small cost, but
it is extra money for someone who already pays for a Claude subscription. Under
the subscription, a Claude Code worker with Sonnet costs nothing extra in money.
It spends quota instead.

That quota is the same as the orchestrator's. The worker is the role that
consumes the most tokens: it reads code, edits, runs tests, reads the output and
tries again. A Claude worker that exhausts the usage window in the middle of a
task also stalls the Opus `/revisar`. DeepSeek has the opposite effect: it takes
the heavy part off the quota. It is also from another model family, so the
orchestrator is more likely to catch an error from an author with different
biases from its own.

Neither worker is better in every situation. The choice depends on the available
quota and the size of the task, and that changes from one task to another. It is
the same situation ADR-0005 resolved for the orchestrator.

## Decision

`aif open` asks for the worker right after the orchestrator, with two options:

1. **Reasonix + DeepSeek**: the default, with the current behavior.
2. **Claude Code + Sonnet**.

The answer goes into the `worker` field of `.aif/current.json`. `--worker
reasonix|claude` makes the selection without a menu. `AIF_WORKER` only changes
the menu's initial default. Old tasks without this field are read as `reasonix`.

The Claude worker runs in a separate Claude Code session, opened in the worktree
with the command that `aif` prints:

```bash
claude --model "${AIF_WORKER_MODEL:-sonnet}" --effort "${AIF_WORKER_EFFORT:-medium}" \
  --permission-mode acceptEdits \
  --settings .claude/aif-worker.json \
  --append-system-prompt-file REASONIX.md
```

- **Contract.** Both workers use the same contract. Reasonix reads `REASONIX.md`
  on its own, and Claude receives it through `--append-system-prompt-file`. In
  both cases the file points to `.ai/implementer.md`. The name stays
  `REASONIX.md` so as not to break projects already installed, where it holds
  the test command the user edited.
- **Guardrails.** The prohibitions from ADR-0006 become `permissions.deny` rules
  in `.claude/aif-worker.json`: `git commit`, `push`, `merge`, `rebase`, `reset`,
  any `aif` call, writes to `.ai/review.json`, and invocation of `planejar` and
  `revisar`. A rule `Bash(git commit *)` matches from the start of the command
  and lets `git -c user.name=x commit` through — exactly what a model tries when
  Git identity is missing. That is why each subcommand also gets the form
  `Bash(git * commit *)`. An `Edit(...)` rule covers all file-writing tools. The
  rules do not go in `.claude/settings.json`: that file also applies to the Claude
  Code orchestrator in the same worktree, and a write deny on `.ai/review.json`
  there would block its own `/revisar`. With `--settings`, the rules apply only
  in the worker's session.
- **Permission mode.** `acceptEdits`: edits pass straight through, and shell
  commands, such as the tests, ask for approval. The deny rules apply in any mode.
- **Model and effort.** Sonnet at medium effort by default. `AIF_WORKER_MODEL`
  and `AIF_WORKER_EFFORT` override them without editing the package.
- **Handoff.** The block the orchestrator prints is the same for both workers and
  now says "paste into the worker session". The orchestrator does not know which
  worker was chosen, because the state lives in the main checkout. `aif status`
  is what tells the user where to paste.

## Consequences

- With the Claude worker, a task generates no spending outside the subscription,
  but it uses more quota. That is why Reasonix remains the default, and Claude is
  kept for when there is quota to spare.
- Unlike `reasonix.toml`, `.claude/aif-worker.json` holds no local state. It is a
  package file: `install` copies it, it is committed, and the Claude worker's
  guardrails apply on any machine that clones the project.
- An "Always allow" in the Claude worker session writes
  `.claude/settings.local.json` inside the worktree. That file is local state,
  like `.reasonix/`. `aif open` puts it in `.gitignore` and `aif accept` never
  commits it.
- With Claude orchestrating and Claude implementing, both sessions use the same
  project `.claude/` folder. The notification hooks fire in both, which is
  desirable. The statusline appears in both as well.
- Any orchestrator works with any worker. The worker instructions in `/planejar`
  and `/revisar` need neutral wording across the three adapters (Claude Code,
  Codex and OpenCode).
- The state must accept old tasks without the `worker` field.
- The `Bash(git * <subcommand> *)` forms also block harmless commands that contain
  the word, such as `git log --grep commit` or `git stash push`. It is a rare
  false positive in a worker's work, and it can be avoided with a different phrasing.

## Relations

- Applies to the worker the same design as
  [ADR-0005](0005-escolher-orquestrador-por-tarefa.md).
- Keeps [ADR-0006](0006-worker-em-modo-normal-com-contrato-enxuto.md) for
  Reasonix. For the Claude worker, the equivalent of the `reasonix.toml`
  guardrails is `.claude/aif-worker.json`.
- Preserves [ADR-0001](0001-separar-orquestracao-implementacao-e-aceite.md): there
  is still no single agent that both implements and approves, even when both
  belong to the same model family.
