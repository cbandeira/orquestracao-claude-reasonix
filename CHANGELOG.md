# Changelog

Versions of the whole package — the `aif` script, the prompts in `.claude/` and
`.opencode/`, `.agents/`, `.codex/`, `WORKER.md` and `settings.json`. They
evolve together: a new contract usually requires new validation, so it makes no
sense to version each piece separately.

The version that is running: `aif version`. The one a project received is shown
in the footer of `aif install`.

Semantics:

- **MAJOR** — breaks the flow or the format of the artifacts in `.ai/`. An
  installed package must be updated by hand before the next task.
- **MINOR** — adds a command, field or validation without invalidating what
  exists. Reinstalling is optional.
- **PATCH** — fixes behavior, messages or portability.

## 2.0.0 — 2026-12-07

- **The Reasonix worker was dropped; OpenCode replaces it** as the default
  worker. `aif open` offers `OpenCode (desktop app, implementador agent)` and
  `Claude Code + claude-haiku-5-5`. `--worker` and `AIF_WORKER` accept
  `opencode` and `claude`; `reasonix` is refused with an explanation. See
  ADR-0010.
- New `.opencode/agents/implementador.md`: the OpenCode worker agent. Its prompt
  sends it to `WORKER.md`, and its `permission` rules deny commit, push, merge,
  rebase and reset (also with options before the subcommand), any `aif` call,
  edits to `.ai/review.json`, paths outside the worktree and the `planejar` and
  `revisar` skills. The rules hold under auto-approval and over a broad `allow`
  in the project or global OpenCode config.
- `REASONIX.md` is now `WORKER.md`. The Claude Code worker command uses
  `--append-system-prompt-file WORKER.md`.
- `reasonix.toml` is gone from the package, and `install` no longer merges it or
  ignores it in `.gitignore`; `open` no longer copies it into the worktree.
- For the OpenCode worker, `open` and `status` print an `xdg-open` (`open` on
  macOS) of an `opencode://open-project` link that opens the worktree in the
  desktop app, plus the `opencode <worktree>` alternative. The OpenCode
  orchestrator also opens in the desktop app, through a link that types
  `/planejar <task>` in.
- Tasks opened with the Reasonix worker, or before the worker choice, continue
  on OpenCode. `accept` still leaves `.reasonix/` and `reasonix.toml` out of the
  commit for projects that have them.
- **Upgrade (required before the next task):** run `aif install --force`. It
  creates `WORKER.md` from `REASONIX.md`, keeping your test command, installs the
  `implementador` agent and lists `REASONIX.md` and `reasonix.toml` for you to
  remove. Then commit: `git add WORKER.md .opencode && git rm REASONIX.md`.

## 1.5.1 — 2026-12-07

- `aif` messages are now in English: help, menus, `status`, validator errors, the
  `install` checklist and warnings, and the `land`/`drop` messages. Code comments
  were translated too. Confirmations show `[y/N]` and still accept `s`.
- The Claude Code and Codex notifications are now in English ("Finished — check
  the handoff", "Needs your attention").
- The documentation, prompts and worker contract are in English (PR #4). The worker
  status lines are now `READY`, `PLAN CONFLICT` and `BLOCKED`, and the reviewer
  prints `APPROVED` or `REJECTED`. `aif` does not parse these lines.
- `aif install` recognizes the notification hooks of earlier versions, with the
  Portuguese text, as already installed and does not add duplicates next to them.
  `aif install --force` replaces only those hooks with the English ones.
- To receive everything in an already installed project, run `aif install --force`
  and reapply the test command from `REASONIX.md.bak`.

## 1.5.0 — 2026-10-10

- The Claude Code worker now uses **Haiku 5.5 at medium effort**, instead of
  Sonnet. The `aif open` menu shows `Claude Code + claude-haiku-5-5
  (esforço medium)`. `AIF_WORKER_MODEL` and `AIF_WORKER_EFFORT` still override
  both; with `AIF_WORKER_MODEL=sonnet` the previous behavior returns. See ADR-0009.
- The command printed by `open` and `status` passes the effort through
  `CLAUDE_CODE_EFFORT_LEVEL=medium` instead of `--effort medium`: the variable,
  if exported in the shell, used to override the flag. The model goes by its full
  ID `claude-haiku-5-5`, because in an old Claude Code the `haiku` alias opens
  Haiku 4.5, which ignores the effort.
- Tasks already opened with the Claude worker store only `worker: claude`; their
  `aif status` now prints the new command.

## 1.4.1 — 2026-09-30

- The `deny` in `reasonix.toml` let Git options through before the subcommand:
  `git -c user.name=x commit`, `git -C . commit` and `git --no-pager commit`
  created commits, because `Bash(git commit:*)` compares the command's leading
  words. Each prohibited subcommand — `commit`, `push`, `merge`, `rebase` and
  `reset` — gained the rules `Bash(git * <sub>)` and `Bash(git * <sub> ?*)`. The
  form `git * <sub> *` does not work in Reasonix, which reads a pattern ending in
  " *" as a prefix. Known false positive: `git log --grep commit` is also blocked;
  `--grep=commit` passes. See ADR-0008.
- The documentation and `install` now account for Reasonix v1.39.5, in which a
  project file only restricts: its `deny` is added to the global config's, and
  "Always allow" is written to `~/.reasonix/project-grants.json`. The warning about
  global `deny` rules only appears when `install` does not find a Reasonix v1.39.5
  or newer on the `PATH`.
- To receive the new rules in an already installed project, run
  `aif install --force`: without it, the existing `deny` is kept. `--force` also
  replaces `REASONIX.md`, so reapply the test command from the `.bak`.

## 1.4.0 — 2026-09-30

- `aif open` also asks for the worker: **Reasonix + DeepSeek** (default) or
  **Claude Code + Sonnet**. The choice is stored in the `worker` field of
  `.aif/current.json`; old tasks without it are read as Reasonix. `--worker
  reasonix|claude` skips the question, and `AIF_WORKER` changes the menu's
  default. See ADR-0007.
- For the Claude Code worker, `open` and `status` print the command that opens its
  session in the worktree: model and effort from `AIF_WORKER_MODEL` and
  `AIF_WORKER_EFFORT` (default `sonnet` and `medium`), permission `acceptEdits`,
  `REASONIX.md` in the system prompt, and the guardrails from `.claude/aif-worker.json`.
- New `.claude/aif-worker.json`, installed by `aif install`: `permissions.deny`
  rules for `git commit`, `push`, `merge`, `rebase` and `reset` — including with
  options before the subcommand, such as `git -c … commit` — any `aif` call, writes
  to `.ai/review.json`, and the `planejar` and `revisar` skills. It lives outside
  `settings.json` so it does not block `/revisar` for a Claude Code orchestrator in
  the same worktree.
- `aif accept` does not commit, and `aif status` does not count as a code change,
  the `.claude/settings.local.json` that Claude Code writes to the worktree on each
  "always allow". `aif open` puts it in `.gitignore`.
- The handoff from `/planejar` and `/revisar` says "paste into the worker session"
  instead of "paste into Reasonix", across all three orchestrators.
- To update a project, run `aif install` again. `.claude/aif-worker.json` arrives
  without `--force`. The new prompts require `--force`, which also replaces
  `REASONIX.md`: reapply the test command from the `.bak`. Then commit, because the
  worktree only sees what is committed.

## 1.3.0 — 2026-09-27

- The handoff to Reasonix stops using `/goal`. In Reasonix, Goal has no default
  limit on rounds, turns, time or rounds without progress, and it already trapped
  the worker in a loop. `/planejar` and `/revisar` now print a status line and,
  inside a code block, only what gets pasted: the request, the plan's own
  constraints and the line `PRONTO → devolva ao orquestrador.` No frame lines and
  no repetition of the permanent rules, which the worker already receives from
  `REASONIX.md`. See ADR-0006.
- `aif install` merges into the project root's `reasonix.toml` the rules
  `[permissions] deny` for `git commit`, `push`, `merge`, `rebase`, `reset`, any
  `aif` call and writes to `.ai/review.json`. The "never do" list in `REASONIX.md`
  is now enforced by Reasonix in any permission mode, including Full access. The
  merge is key by key: a file that Reasonix itself wrote, containing only `allow`,
  gets what is missing and keeps the rest; an existing key is only replaced with
  `--force`, with a `.bak` backup. `install` warns when the global config has
  `deny` rules, because the project's `deny` replaces them.
- The same file enables `[skills] disable_implicit_invocation = true`, which stops
  the model from invoking skills on its own — including the `planejar`/`revisar`
  in `.agents/skills/`, which Reasonix also sees. The checklist item that told the
  user to disable the review skills in the global config is removed.
- `reasonix.toml` is treated as local state, like `.reasonix/`: Reasonix writes each
  "Always allow" into it, with an absolute path. `install` and `open` put it in
  `.gitignore`, `open` copies it into the worktree, `accept` never commits it, and
  `status` does not count it as a code change. Before, an "Always allow" given by
  the worker could end up in the task's commit.
- `aif install` warns when the project's `.gitignore` covers package files (an
  `.agents/`, for example), and, after a `--force`, reminds you to unstage the `*.bak` files.
- The `install` checklist follows Reasonix's current mode bar: under the **+**, do
  not select Goal or Plan (stay on Normal); permission set to Workspace access, not
  Full access. The mentions of Standard, Auto, YOLO and Delivery are removed.
- `aif status` says "in Normal mode: paste the block" instead of "paste the /goal block".

To receive the new prompts in an already installed project, run
`aif install --force` and reapply the test command from `REASONIX.md.bak`.

## 1.2.0 — 2026-09-11

- Codex becomes a first-class orchestrator, with the `$planejar` and `$revisar`
  Skills, a permissions profile that restricts writes to `.ai/`, and a notification
  hook when the task finishes.
- `aif install` installs and merges the Codex artifacts without overwriting the
  project's existing settings or hooks.
- `aif open` asks, for each task, between Claude Code, Codex and OpenCode. The
  choice lives only in the task's state, works across terminals and does not change
  any persistent shell configuration.
- `aif open --orchestrator <name>` allows non-interactive selection, and
  `AIF_ORCHESTRATOR` still sets the initial default for compatibility.
- `aif status` now recovers the saved orchestrator and shows the right syntax:
  `/planejar`/`/revisar` or `$planejar`/`$revisar`.

## 1.1.0 — 2026-09-05

- `aif install` gains `--force`: updates files that already exist in the
  destination instead of keeping them, saving the previous version as `*.bak` —
  including the custom test command in the last section of `REASONIX.md`, which
  must be reapplied afterward. Without `--force`, the behavior is unchanged (it
  keeps what exists).
- `.ai/implementer.md`: the worker stops after 3 consecutive attempts to fix a red
  test and reports `BLOCKED`, instead of trying indefinitely. Without a ceiling, a
  bad plan or a stuck worker spent tokens without limit.

## 1.0.3 — 2026-09-01

- `aif install` gains a fourth item in the "You still need to" checklist: adjust
  Reasonix's mode bar — execution in Standard (not Goal), tool approval in Auto
  (not YOLO), work profile in Standard. YOLO turns off tool approval entirely,
  leaving the "never do" list in `REASONIX.md` without a technical guardrail; Goal
  and Delivery push the model to continue or review beyond the plan's scope.

## 1.0.2 — 2026-09-01

- `aif install` gains a third item in the "You still need to" checklist: disable
  Reasonix's review skills (`~/.reasonix/config.toml` → `disabled_skills`). It is a
  reminder about machine configuration, not about a task — which is why it lives in
  `install`, which runs once per project, and not in `open`, which runs once per task.

## 1.0.1 — 2026-09-01

- Fixes the worker's status line: it read `PRONTO → peça a revisão ao
  orquestrador` ("ask the orchestrator for the review"), and Reasonix read it as an
  instruction to run its built-in review skill (spending tokens on work that
  `/revisar` already does). It now reads `PRONTO → devolva ao orquestrador`
  ("hand back to the orchestrator") in `.ai/implementer.md`,
  `.claude/commands/planejar.md` and `.claude/commands/revisar.md`. `aif` does not
  validate this text — it reads `.ai/review.json` — so no command changes behavior.

## 1.0.0 — 2026-08-27

First numbered version. Consolidates the complete manual loop, already in use:

- `aif open` creates the branch, the worktree and the contract skeleton, and warns
  when the package is not yet committed on the base.
- `aif status` as the single traffic light of the flow; `aif verify` and
  `aif accept` validate `.ai/review.json`.
- `aif land` integrates the task in one command: merges, removes the worktree and
  deletes the branch. `aif drop` discards.
- `aif install` copies the package into a project without overwriting anything.
- Pluggable orchestrator via `AIF_ORCHESTRATOR` (Claude Code or OpenCode), with
  both reading the same prompt.
- macOS portability: slug computed in `python3` (independent of locale and iconv)
  and dispatch tolerant of bash 3.2.
