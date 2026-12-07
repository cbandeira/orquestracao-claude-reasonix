# aif architecture

This document describes the architecture in force for the framework as of
version 2.0.0. The step-by-step operating guide is in `PASSO-A-PASSO.md`; the
reasons behind the structural decisions are recorded in `docs/adr/`.

## Goal and boundaries

`aif` coordinates a development cycle with a human in the loop: an orchestrator
plans and reviews, a worker — OpenCode or Claude Code — implements, and the user
controls the commit and integration gates.

The framework deliberately does not:

- invoke models or manage their sessions;
- push to the remote repository;
- treat static review as equivalent to real tests;
- allow more than one active task per main repository.

## Principles

1. **Whoever implements does not approve.** The worker modifies the code; the
   orchestrator produces the verdict.
2. **The user opens the irreversible gates.** Only the user runs `aif accept`,
   tests the change, and decides between `aif land` or `aif drop`.
3. **Different tools share the same contract.** Claude Code, Codex and OpenCode
   produce the same artifacts in `.ai/`.
4. **Each task is isolated.** Code, plan, review and the worker's local state
   live in a dedicated worktree.
5. **The registry verifies; it does not rely only on the agent's text.** `aif`
   revalidates the schema and severities of `.ai/review.json` before the commit.

## Components

### User

Chooses the orchestrator and the worker, transfers the worker's blocks between
the interfaces, triggers `accept`, runs the real tests, and decides whether to
integrate or discard. This presence is a security boundary, not merely an
interface step.

### `aif`

A deterministic Bash CLI. It maintains the task state, creates and removes
worktrees, validates the artifacts, creates the approved commit and integrates
the branch. It contains no SDK and no model subprocess.

Responsibilities by command:

- `install`: distributes contracts and adapters into the consuming project;
- `open`: chooses the orchestrator and the worker and creates the branch, worktree and state;
- `status`: derives the current phase from the artifacts and the diff;
- `verify`: validates the plan and the verdict without changing Git;
- `accept`: revalidates and commits the approved implementation;
- `land`: integrates into the base and removes the worktree and branch;
- `drop`: discards the isolated task.

### Orchestrator

The orchestrator has two roles in the same session:

- **planner:** reads the repository and writes only `.ai/current-task.md`;
- **reviewer:** compares the implementation with the plan and writes only
  `.ai/review.json`.

Canonical prompts live in `.claude/commands/`. Each surface adapts discovery and
invocation without duplicating the protocol:

- Claude Code: `/planejar` and `/revisar` directly;
- OpenCode: commands in `.opencode/commands/` point to the canonical prompts,
  with permissions in `.opencode/agents/`;
- Codex: Skills in `.agents/skills/` load the canonical prompts, with the
  `aif-orchestrator` profile defined in `.codex/config.toml`.

### Worker

The worker is chosen per task, just like the orchestrator. Both workers fulfill
the same contract — `WORKER.md` → `.ai/implementer.md` → active plan — and
receive the same pasted block. They differ in the transport of the contract and
the mechanism of the guardrails.

#### OpenCode

OpenCode runs as the `implementador` agent, defined in
`.opencode/agents/implementador.md`, which belongs to the package and is tracked
in git. The agent's prompt sends it to `WORKER.md` at the start of every
session; from there it reads `.ai/implementer.md`, the active plan and the
optional permanent decisions. It implements only the contract it received, runs
the configured suite, and does not review, commit, push or integrate.

The agent's `permission` rules are the guardrails: `deny` for commit, push,
merge, rebase and reset — with and without options before the subcommand — for
`aif`, for edits to `.ai/review.json`, for paths outside the worktree
(`external_directory`) and for the `planejar` and `revisar` skills. OpenCode
evaluates the rules after the project's and global `permission` blocks, and the
last matching rule wins, so a broad `allow` there does not reopen them, and
auto-approval only covers what is not denied. A compound command is denied when
any of its parts is.

The user prefers the desktop app: `aif` prints an `opencode://open-project`
link to the worktree, and the app asks before opening the folder. The link
cannot choose the agent, so the user picks `implementador` in the session; the
default agent, Build, has no guardrails. OpenCode keeps sessions and "always
allow" outside the project; the runtime files it creates in `.opencode/`
(`node_modules`, `package.json`) are covered by the `.opencode/.gitignore` it
writes itself. The model is the one chosen in the app.

#### Claude Code

A Claude Code session separate from the orchestrator's, opened in the worktree
with the command `aif` prints: model from `AIF_WORKER_MODEL` (default
`claude-haiku-5-5`, always by full ID) and effort from `AIF_WORKER_EFFORT`
(default `medium`), passed through `CLAUDE_CODE_EFFORT_LEVEL` in the command
itself so that a shell variable cannot override it; permission `acceptEdits`;
`WORKER.md` in the system prompt via `--append-system-prompt-file`; and the
guardrails from `.claude/aif-worker.json` via `--settings`. That file belongs to
the package and is tracked in git. It is not merged into `.claude/settings.json`,
because the write deny on `.ai/review.json` would also block `/revisar` for a
Claude Code orchestrator in the same worktree. "Always allow" writes
`.claude/settings.local.json` in the worktree, which is local state.

### Git and worktrees

The task branch uses `ai/<slug>`. By default the worktree lives outside the
repository, at `../.ai-flow-worktrees/<project>/<slug>/`. The global task state
lives in the main worktree, at `.aif/current.json`.

This design separates four things:

- the base, which stays stable during implementation;
- the task branch, which contains only the accepted change;
- the ephemeral artifacts, which stay out of the history;
- the registry state, which survives a change of terminal or interface.

## Execution flow

```mermaid
sequenceDiagram
    actor H as User
    participant A as aif
    participant O as Orchestrator
    participant R as Worker
    participant G as Git/worktree

    H->>A: open + choice of orchestrator and worker
    A->>G: creates branch and worktree
    H->>O: planejar
    O->>G: writes current-task.md
    O-->>H: delivers worker block
    H->>R: pastes the block
    R->>G: implements and tests
    H->>O: revisar
    O->>G: writes review.json
    alt changes required
        O-->>H: delivers correction block
        H->>R: pastes corrections
        R->>G: corrects and tests
    else approved
        H->>A: accept
        A->>G: revalidates and commits
        H->>G: tests for real
        H->>A: land
        A->>G: integrates and cleans up
    end
```

The correction loop may repeat. `aif` does not store a phase enumeration:
`status` derives the state by observing the plan, the diff, the review and the
accepted SHA.

## State and contracts

### Persistent task state

`.aif/current.json` lives only in the main worktree and records:

- slug, branch and worktree path;
- description and base branch;
- chosen orchestrator and worker (tasks without a `worker`, or with the
  dropped `reasonix`, continue on OpenCode);
- accepted SHA, when there is one.

The file is local and ignored by Git. `land` and `drop` end the task and remove it.

### Plan

`.ai/current-task.md` is the human-readable contract for the work. The
`## Plan` and `## Acceptance criteria` sections are mandatory because the
validator uses them as the structural minimum. The file is ephemeral and does
not enter the change's commit.

### Verdict

`.ai/review.json` is the machine-readable gate. Its status is `approved` or
`changes_required`; issues use the severities `CRITICAL`, `HIGH`, `MEDIUM` or
`LOW`. Any issue of the first three severities blocks acceptance, even if the
agent wrote `approved`.

### Implementation

The diff outside `.ai/` is the worker's product. `aif accept` excludes from the
commit `.ai/current-task.md`, `.ai/review.json` and `.claude/settings.local.json`,
plus `.reasonix/` and `reasonix.toml`, left by the Reasonix worker in projects
from before 2.0; `aif status` does not count the last three as code changes.

## Security boundaries

The interfaces offer different mechanisms, but they all respect the same role
limit:

- Claude Code restricts tools through the frontmatter of the commands;
- OpenCode restricts tools and paths through the project agents;
- Codex uses a profile with read access to the worktree, network disabled, and
  writes limited to `.ai/`;
- the OpenCode worker receives `deny` rules from the `implementador` agent for
  commit, push, merge, rebase, reset, `aif`, `.ai/review.json`, paths outside the
  worktree and the `planejar` and `revisar` skills, valid even under
  auto-approval. Each Git subcommand also has wildcard rules for the variants
  with options before it, such as `git -c … commit`;
- the Claude Code worker receives the same prohibitions as `permissions.deny` from
  `.claude/aif-worker.json` — including variants such as `git -c … commit`, plus
  the `planejar` and `revisar` skills — valid in any permission mode;
- `aif` applies the final independent check before creating the commit.

These layers are complementary. Tool permission reduces the agent's reach;
`aif` validation protects the gate; human review and tests cover what no
structural validation can prove.

## Installation and sources of truth

This framework's repository is the origin of the package. `aif install` copies or
merges its files into a consuming project. Without `--force`, the destination
wins; with `--force`, replaced files get a `.bak` backup. Shared settings and
hooks are merged to preserve the project's content.

The sources of truth are:

- registry behavior: `aif`;
- planning and review protocol: `.claude/commands/`;
- worker contract: `.ai/implementer.md` and `WORKER.md`;
- worker guardrails: `.opencode/agents/implementador.md` and
  `.claude/aif-worker.json`;
- adapters: `.opencode/`, `.agents/skills/` and `.codex/`;
- operation: `PASSO-A-PASSO.md`;
- architectural decisions: `docs/adr/`.

## Compatibility and evolution

The CLI must remain compatible with Bash 3.2, Linux and macOS. Changes to one
orchestrator adapter must preserve the same plan, review schema and worker
handoff across the other two.

A change that alters artifact formats or flow invariants requires a coordinated
update of `aif`, the prompts, the adapters, the documentation and the package
version. New structural decisions must get an ADR before or together with the
implementation.

## Related decisions

- [ADR-0001 — Separate orchestration, implementation and human acceptance](docs/adr/0001-separar-orquestracao-implementacao-e-aceite.md)
- [ADR-0002 — Isolate each task in a Git worktree](docs/adr/0002-isolar-tarefas-em-git-worktrees.md)
- [ADR-0003 — Use on-disk artifacts as the contract between agents](docs/adr/0003-usar-artefatos-como-contrato.md)
- [ADR-0004 — Keep canonical prompts with per-tool adapters](docs/adr/0004-manter-prompts-canonicos-com-adaptadores.md)
- [ADR-0005 — Choose the orchestrator per task](docs/adr/0005-escolher-orquestrador-por-tarefa.md)
- [ADR-0006 — Run the worker in Normal mode with a lean contract](docs/adr/0006-worker-em-modo-normal-com-contrato-enxuto.md)
- [ADR-0007 — Choose the worker per task](docs/adr/0007-escolher-worker-por-tarefa.md)
- [ADR-0008 — Block Git options before the subcommand in the Reasonix deny rules](docs/adr/0008-barrar-opcoes-do-git-no-deny-do-reasonix.md)
- [ADR-0009 — Use Haiku at medium effort for the Claude Code worker](docs/adr/0009-worker-claude-com-haiku.md)
- [ADR-0010 — Replace the Reasonix worker with OpenCode](docs/adr/0010-trocar-reasonix-por-opencode-como-worker.md)
