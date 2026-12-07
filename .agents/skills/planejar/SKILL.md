---
name: planejar
description: Plans a task in the aif flow and writes the contract that the worker (Reasonix or Claude Code) will implement. Use inside a worktree opened by `aif open`.
---

# Plan an aif task

Read `.claude/commands/planejar.md` in full and follow that file as the canonical
protocol for this role.

Treat the text that accompanies the `$planejar` invocation as `$ARGUMENTS` of the
protocol. Use the description shown by `aif status` if the invocation does not
include enough text.

Preserve these boundaries in particular:

- the only file that may be written is `.ai/current-task.md`;
- source code and Git state are read-only;
- the final output on screen is the status line and the block to paste into the
  worker, with no `/goal`.
