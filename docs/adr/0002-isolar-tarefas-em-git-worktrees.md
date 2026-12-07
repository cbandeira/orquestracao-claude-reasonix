# ADR-0002 — Isolate each task in a Git worktree

- Status: Accepted
- Date: 2026-08-27

## Context

The orchestrator and the worker need to operate on the same tree without mixing
an in-progress task with the main checkout. A worktree inside the repository
itself would also make tools that walk the tree see a second copy of the project.

## Decision

Each `aif open` creates a branch `ai/<slug>` and an external worktree at
`../.ai-flow-worktrees/<project>/<slug>/`. Only one task may remain active per
main repository.

The state that locates this worktree lives in `.aif/current.json` in the main
checkout. `land` integrates and cleans up; `drop` discards and cleans up.

## Consequences

- The base stays separate from the agents' work.
- All agents need to open exactly the worktree path.
- Package files the session needs must be committed before `open`, because the
  new worktree is created from the base branch.
- The project name in the path avoids collisions between sibling repositories.
- `land` and `drop` cannot run from inside the worktree they will remove.
