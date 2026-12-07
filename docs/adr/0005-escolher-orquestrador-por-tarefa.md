# ADR-0005 — Choose the orchestrator per task

- Status: Accepted
- Date: 2026-09-11

## Context

The user may prefer Claude Code, Codex or OpenCode depending on the task. A
persistent shell variable creates hidden state and makes it easy to start a new
task with the orchestrator chosen in a previous session.

A child process also cannot export a variable to its parent shell. Therefore,
`aif open` cannot set a global `export` without asking the user to evaluate its
output or without modifying persistent configuration files.

## Decision

`aif open` asks which orchestrator will be used and writes the answer to the
task's local state in `.aif/current.json`. All later commands read this value
and show the correct syntax.

`--orchestrator <name>` provides non-interactive selection. The variable
`AIF_ORCHESTRATOR` remains only as an initial default for backward compatibility.
For Codex, the opening command activates the permissions profile only for that session.

## Consequences

- The choice does not change `.bashrc`, global configuration or future tasks.
- Another terminal recovers the correct orchestrator from the repository state.
- Automation remains possible without answering the menu.
- The state must stay compatible with old tasks that lack the `orchestrator` field.
