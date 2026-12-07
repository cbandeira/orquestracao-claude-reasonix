# Architecture decision records

This folder records the project's structural decisions. `ARQUITETURA.md`
describes the system as it is today; the ADRs explain why it reached this design.

## Convention

- Name: `NNNN-summary-in-kebab-case.md`.
- Status: `Proposed`, `Accepted`, `Deprecated` or `Superseded`.
- Accepted ADRs are not rewritten to look current. A new decision creates
  another ADR and points to the record it replaces.
- The next number is `0011`.

Each ADR contains context, decision, consequences and relations to other
records. A new record should use this minimal structure:

```markdown
# ADR-NNNN — Title

- Status: Proposed
- Date: YYYY-MM-DD

## Context

## Decision

## Consequences
```

## Index

- [ADR-0001 — Separate orchestration, implementation and human acceptance](0001-separar-orquestracao-implementacao-e-aceite.md)
- [ADR-0002 — Isolate each task in a Git worktree](0002-isolar-tarefas-em-git-worktrees.md)
- [ADR-0003 — Use on-disk artifacts as the contract between agents](0003-usar-artefatos-como-contrato.md)
- [ADR-0004 — Keep canonical prompts with per-tool adapters](0004-manter-prompts-canonicos-com-adaptadores.md)
- [ADR-0005 — Choose the orchestrator per task](0005-escolher-orquestrador-por-tarefa.md)
- [ADR-0006 — Run the worker in Normal mode with a lean contract](0006-worker-em-modo-normal-com-contrato-enxuto.md)
- [ADR-0007 — Choose the worker per task](0007-escolher-worker-por-tarefa.md)
- [ADR-0008 — Block Git options before the subcommand in the Reasonix deny rules](0008-barrar-opcoes-do-git-no-deny-do-reasonix.md)
- [ADR-0009 — Use Haiku at medium effort for the Claude Code worker](0009-worker-claude-com-haiku.md)
- [ADR-0010 — Replace the Reasonix worker with OpenCode](0010-trocar-reasonix-por-opencode-como-worker.md)
