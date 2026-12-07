# orquestracao

A development loop with two models and you in the middle. One agent plans and
reviews, another implements, and a script — `aif` — acts as the registry office:
it handles git, validates what the agents wrote, and tells you the next step.

Nothing runs behind your back. Both models run in their own GUIs, in front of
you, and you see every turn happen. `aif` does not invoke any model.

## Why it works this way

The point of the setup is that **the one who writes is not the one who
approves**. The worker implements, the orchestrator reviews and writes a verdict
to `.ai/review.json`, and the commit only happens when `aif accept` revalidates
that verdict on its own — including refusing an `approved` verdict that lists a
blocking issue. A gate that the reviewed party can open is not a gate.

And `accept` is not `tested`: the review read the diff, it did not run the code.
The worktree stays up precisely so you can exercise the change before integrating it.

## Installation

```bash
mkdir -p ~/.local/bin && cp aif ~/.local/bin/aif && chmod +x ~/.local/bin/aif
```

```bash
aif install /path/to/your/project
```

Then adjust the test command in `WORKER.md` and commit — the worktree only
sees what is committed. In OpenCode, every worker session runs on the
**implementador** agent: pick it in the agent selector before pasting the
planner's block. Build, the default agent, has none of the worker's guardrails.

Upgrading a project that used Reasonix: `aif install --force` creates
`WORKER.md` from `REASONIX.md`, keeping your test command, and lists the
leftovers (`REASONIX.md`, `reasonix.toml`) to remove.

Dependencies: `git`, `bash` and `python3`. Runs on Linux and macOS: it uses no
bash 4+ features and no tool whose behavior differs between GNU and BSD. On
macOS, `python3` comes with the Command Line Tools; `jq` is only needed if you
want the statusline.

## The cycle

```bash
aif open "Add rate limiting on the login endpoint"
cd "$(aif cd)"
```

| Step | Who | What |
|---|---|---|
| 1 | orchestrator | `/planejar <task>` or `$planejar <task>` → writes `.ai/current-task.md` |
| 2 | worker | pastes the orchestrator's block → implements and runs the tests |
| 3 | orchestrator | `/revisar` or `$revisar` → writes `.ai/review.json` |
| 4 | you | `aif accept` → validates the verdict and commits |
| 5 | you | tests for real, then `aif land` → merges and cleans up |

Lost track? `aif status` tells you where you are and what the next step is.

> The slash commands `/planejar` and `/revisar` (and the `$` Skills) keep their
> Portuguese names because they are the command identifiers the tooling uses.

## The three orchestrators

The orchestrator role — planning and reviewing — can be played by **Claude
Code**, **Codex** or **OpenCode**. Each role's prompt remains a single file in
`.claude/commands/`: OpenCode reaches it through a symlink, and the Codex Skills
load it as the canonical protocol.

```bash
aif open "Add rate limiting"
# choose: 1 Claude Code, 2 Codex or 3 OpenCode
```

The choice applies only to the open task, is stored in `.aif/current.json` and
is reused by `aif status`. It does not change `.bashrc` and requires no
`export`. For automation, use `aif open --orchestrator codex "<task>"`.

The guardrails are specific to each tool: `allowed-tools` in Claude Code, a
permissions profile in `.codex/config.toml` for Codex, and
`.opencode/agents/*.md` for OpenCode. The planner only writes the contract, the
reviewer only writes the verdict, and the Git state stays read-only. Claude Code
and Codex have notifications; the package's statusline is exclusive to Claude Code.

## The two workers

`aif open` also asks who implements. Both read `WORKER.md` →
`.ai/implementer.md` → `.ai/current-task.md`, receive the same block and never
commit:

- **OpenCode** (default): in the desktop app, on the `implementador` agent.
  `aif` prints an `opencode://` link that opens the worktree in the app (it
  asks before opening the folder). The agent's `permission` rules, in
  `.opencode/agents/implementador.md`, block commit, push, merge, rebase,
  reset, `aif`, writes to `.ai/review.json` and to paths outside the worktree.
  The model is the one you pick in the app — DeepSeek keeps the cost of the
  old Reasonix worker.
- **Claude Code + Haiku**: in a second Claude session, with Haiku 5.5 at medium
  effort, opened with the command that `aif` prints. The same `deny` rules come
  from `.claude/aif-worker.json`, loaded only in that session.

In both cases the rules apply even when the tool auto-approves everything else.
The Claude worker costs nothing beyond the subscription, but it spends the same
quota as the orchestrator; OpenCode with a cheap model saves that quota. For
automation: `aif open --worker claude "<task>"`. The OpenCode orchestrator also
opens in the desktop app, with `/planejar <task>` already typed in.

## Files

| Path | Role |
|---|---|
| `aif` | the registry office: worktree, traffic light, validation, commit, merge |
| `.claude/commands/` | the prompts for `/planejar` and `/revisar` |
| `.agents/skills/` | the `$planejar` and `$revisar` Codex Skills |
| `.codex/` | write profile restricted to `.ai/` and Codex notifications |
| `.opencode/` | symlinks to the same prompts, the orchestrator guardrails and the `implementador` worker agent |
| `.ai/implementer.md` | the worker's permanent contract |
| `WORKER.md` | the worker's entry contract and test command: the OpenCode agent reads it first, Claude gets it through the system prompt |
| `.claude/aif-worker.json` | `deny` rules for the Claude Code worker, loaded only in its session |
| `.claude/settings.json` | statusline and notifications (Claude Code) |
| `ARQUITETURA.md` | components, boundaries, state and system flow |
| `docs/adr/` | architectural decisions and their rationale |
| `CHANGELOG.md` | what changed in each package version |

## Version

The whole package — script, prompts and contracts — has a single number, because
the parts evolve together.

```bash
aif version
```

[CHANGELOG.md](CHANGELOG.md) describes what changed in each version and when to
reinstall the package in projects that already use the loop.

## Documentation

- [PASSO-A-PASSO.md](PASSO-A-PASSO.md) — full installation and usage manual.
- [ARQUITETURA.md](ARQUITETURA.md) — components, contracts, state, boundaries
  and system flow.
- [docs/adr/](docs/adr/) — architectural decisions and their historical rationale.
- [CHANGELOG.md](CHANGELOG.md) — changes in each package version.
