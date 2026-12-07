# ADR-0010 — Replace the Reasonix worker with OpenCode

- Status: Accepted
- Date: 2026-12-07

## Context

Reasonix, the default worker since the first version, was discontinued. The
user already runs OpenCode, in its desktop app and CLI, and prefers the desktop
app for daily work. OpenCode is already one of the three orchestrators
(ADR-0005), so its agent and permission model is known in this package.

The worker needs three things from its tool: a way to receive the permanent
contract without the user pasting it, guardrails that hold whatever the
approval mode, and a way to open the task's worktree. Reasonix gave the first
by loading `REASONIX.md` on its own and the second through `deny` rules in a
local `reasonix.toml` (ADR-0006, ADR-0008).

OpenCode 2.x covers both through a primary agent defined in a markdown file:
the body becomes the agent's system prompt, and the `permission` block in the
frontmatter holds ordered rules in which the last match wins. The agent's rules
are applied after the `permission` blocks of the project's and global config,
so a broad `allow` there does not reopen them, and auto-approval only covers
what is not denied. The desktop app opens folders through `opencode://` links
(`open-project?directory=…`, and `new-session?directory=…&prompt=…`, which also
types a prompt in without sending it), asking the user before opening.

## Decision

The worker options become **OpenCode** (default) and **Claude Code + Haiku**.

- **Agent.** The package ships `.opencode/agents/implementador.md`, a primary
  agent tracked in git like the planner and the reviewer. Its prompt sends it to
  `WORKER.md` at the start of every session. Its `permission` block denies
  `git commit`, `push`, `merge`, `rebase` and `reset` — each in the four forms
  `git <sub>`, `git <sub> *`, `git * <sub>` and `git * <sub> *`, which also
  cover options before the subcommand — any `aif` call, edits to
  `.ai/review.json`, any path outside the worktree (`external_directory`) and
  the `planejar` and `revisar` skills.
- **Contract file.** `REASONIX.md` becomes `WORKER.md`, with the same role:
  entry contract plus the project's test command. The Claude Code worker
  receives it through `--append-system-prompt-file WORKER.md`. `aif install`
  creates `WORKER.md` from an existing `REASONIX.md`, carrying over the test
  command section, and lists `REASONIX.md` and `reasonix.toml` for the user to
  remove.
- **Launch.** For the OpenCode worker, `aif open` and `aif status` print an
  `xdg-open` (`open` on macOS) of an `opencode://open-project` link to the
  worktree, plus the `opencode <worktree>` alternative for the terminal. The
  link cannot select an agent, so the user picks `implementador` in the session.
- **Orchestrator.** Following the same preference, the OpenCode orchestrator
  also opens in the desktop app, through a `new-session` link with
  `/planejar <task>` already typed in.
- **State.** `--worker` and `AIF_WORKER` accept `opencode` and `claude`. A task
  whose state has `worker: reasonix`, or no worker at all, continues on OpenCode:
  the plan and the verdict do not depend on which worker implements them.
- **Version.** 2.0.0: an installed project needs `aif install` before its next
  task, because the default worker relies on files it does not have yet.

## Consequences

- The guardrails become a tracked package file, like `.claude/aif-worker.json`,
  instead of local state: they apply on any machine that clones the project, and
  `aif open` no longer copies anything for the worker into the worktree.
- The guardrails depend on the user picking the `implementador` agent. On Build,
  OpenCode's default agent, none of them apply. Reasonix had the same kind of
  manual step (Normal mode, Workspace access); `aif` and the documentation
  repeat the instruction wherever the worker is launched.
- OpenCode keeps sessions and "always allow" outside the project. The runtime
  files it writes in `.opencode/` are covered by the `.opencode/.gitignore` it
  creates, so `aif accept` needs no new exclusion. It still excludes `.reasonix/`
  and `reasonix.toml`, which projects from before 2.0 may keep around.
- The worker's model is whatever is selected in the app; it is not part of the
  package. DeepSeek keeps the cost profile of the Reasonix worker.
- `git * <sub> *` keeps the known false positive of ADR-0007: harmless commands
  that contain the word, such as `git log --grep commit`, are denied.
- There is no goal mode to avoid: the turn ends when the worker reports, and
  `.ai/implementer.md` still caps fix attempts at 3.

## Relations

- Supersedes the Reasonix-specific parts of
  [ADR-0006](0006-worker-em-modo-normal-com-contrato-enxuto.md) (Normal mode,
  `reasonix.toml`) and [ADR-0008](0008-barrar-opcoes-do-git-no-deny-do-reasonix.md).
  The lean handoff block from ADR-0006 stays.
- Replaces option 1 of [ADR-0007](0007-escolher-worker-por-tarefa.md); the
  per-task choice stays.
- Keeps [ADR-0009](0009-worker-claude-com-haiku.md) for the Claude Code worker.
- Preserves [ADR-0001](0001-separar-orquestracao-implementacao-e-aceite.md):
  OpenCode as orchestrator and as worker runs as different agents in different
  sessions, and neither approves its own work.
