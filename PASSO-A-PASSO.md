# Orchestrator ⇄ worker manual loop — step by step

`ai-flow` still exists and still works. What changes here is who drives: the
models run in their GUIs, in front of you, and `aif` plays the registry office —
git, validation, commit and integration. Nothing runs hidden in a `subprocess`.

For the component map and its boundaries, see `ARQUITETURA.md`. For the historical
reasons behind the decisions, see `docs/adr/`.

There are three roles and two agents. The **orchestrator** plans and reviews; the
**worker** implements; you commit and integrate. The orchestrator can be Claude
Code, Codex or OpenCode — all three follow the same protocol. The worker can be
Reasonix, with DeepSeek, or a second Claude Code session, with Haiku.

---

## What is in this package

| File | Where it goes | What it is for |
|---|---|---|
| `aif` | `~/.local/bin/aif` | the registry office: worktree, traffic light, validation, commit, merge |
| `.claude/commands/planejar.md` | project root | the planner role's prompt |
| `.claude/commands/revisar.md` | project root | the reviewer role's prompt |
| `.agents/skills/planejar/SKILL.md` | project root | the Codex `$planejar` Skill |
| `.agents/skills/revisar/SKILL.md` | project root | the Codex `$revisar` Skill |
| `.codex/config.toml` | project root | orchestrator profile: read-only repository and writable `.ai/` |
| `.codex/hooks.json` | project root | notification when Codex finishes |
| `.codex/hooks/aif-notify.sh` | project root | portable implementation of the notification |
| `.opencode/commands/*.md` | project root | symlinks to the two files above |
| `.opencode/agents/planejador.md` | project root | OpenCode tool guardrails for the planner |
| `.opencode/agents/revisor.md` | project root | same, for the reviewer |
| `.claude/settings.json` | project root | statusline with tokens + notifications — **merge, do not overwrite** |
| `.claude/aif-worker.json` | project root | Claude Code worker `deny` for commit/merge/`aif`/verdict, loaded only in its session |
| `.ai/implementer.md` | project root | the worker's permanent contract |
| `REASONIX.md` | project root | worker instructions: Reasonix loads them on its own; the Claude Code worker receives them in its system prompt |
| `reasonix.toml` | project root, **outside git** | local Reasonix config: `deny` for commit/merge/`aif` and skills only via `/skill` |

The body of each command is **one single file**. Claude Code reads
`.claude/commands/`, OpenCode reaches the same file through `.opencode/commands/`,
and the Codex Skills are short adapters that tell Codex to load that canonical
protocol. You edit `.claude/commands/planejar.md` and all three pick up the change.

The `agents/` files exist because OpenCode does not have Claude Code's
`allowed-tools` field: there, the tool restriction lives in the agent, and the
command points to it through the `agent:` field. The effect is the same — the
planner only writes `.ai/current-task.md`, the reviewer only writes
`.ai/review.json`, and the `bash` of both denies everything except the read-only
commands. In Codex, the `aif-orchestrator` profile reads the worktree and allows
writes only to the `.ai/` directory; the prompts restrict those writes to the two
contract artifacts.

---

## 1. Installation, once per machine

```bash
mkdir -p ~/.local/bin
cp aif ~/.local/bin/aif
chmod +x ~/.local/bin/aif
aif --help
```

If `aif` is not found, `~/.local/bin` is missing from your `PATH`.

Dependencies: `git`, `bash` and `python3`. `jq` is only needed for the Claude Code
statusline, and notifications use whatever is available — `notify-send` (package
`libnotify-bin`) on Linux, `osascript` on macOS.

**Linux and macOS.** `aif` runs on both. It uses nothing from bash 4+, so the
bash 3.2 that ships with macOS is enough, and it deliberately avoids tools whose
behavior differs between GNU and BSD: no `sed -i`, `readlink -f` or
`iconv //TRANSLIT`. Where the difference would show — normalizing the branch slug —
the work is done in `python3`, which gives the same result on both systems and in
any locale.

Two things on macOS do not come by default and you install separately: `python3`
(it comes with the Xcode Command Line Tools) and `jq`, if you want the statusline.

## 2. Installation, once per project

```bash
aif install /path/to/your/project
```

Run it from the root of this package — or from anywhere, passing `--from <package
root>`. It installs the files in the table above and **never overwrites**: what
already exists in the destination stays as it is, and it tells you on screen what
it skipped. It creates the two `.opencode/commands/` as relative symlinks; if the
filesystem does not accept symlinks, it falls back to copying and warns you.

The `.opencode/`, `.agents/` and `.codex/` folders are always installed. They are
small and inert for tools that do not read them. That is deliberate: switching
orchestrators on the next task requires no reinstall.

If `.codex/config.toml` already exists, the installer only adds the
`aif-orchestrator` profile; an existing profile with that name is preserved. In
`.codex/hooks.json`, hooks are merged by content and not duplicated. The profile
does not become the project default: the command `open` prints activates it only
in that Codex session.

`reasonix.toml` is different from the others: it is local state, like `.reasonix/`,
and it stays outside git. Reasonix reads it on top of `~/.reasonix/config.toml`
and, up to v1.39.4, **also writes to it** — each "Always allow" you click becomes an
`allow` rule there, with an absolute path, and the file is created if it does not
exist. Committed, it would pollute the diff of every task. From v1.39.5, Reasonix
writes those "Always allow" entries to `~/.reasonix/project-grants.json`, per folder,
and ignores `mode` and `allow` in a project file: `reasonix.toml` can only restrict.
`aif` still keeps it out of git because earlier versions keep writing to it. That is
why `install` adds it to `.gitignore` (and warns if it is already committed),
`aif open` copies it from the root into each worktree, as it does with
`.ai/implementer.md`, and `aif accept` never commits it. The package's version has
two keys:

- `[permissions] deny` blocks `git commit`, `push`, `merge`, `rebase`, `reset`, any
  `aif` call and writes to `.ai/review.json`. It is the "never do" list of
  `REASONIX.md` enforced by the tool, not merely requested from the model: `deny`
  wins in any permission mode, including Full access, and is checked on every part of
  a compound command. A rule like `git commit:*` compares the leading words of the
  command and would let `git -c user.name=x commit`, `git -C . commit` or
  `git --no-pager commit` through. That is why each subcommand also gets
  `git * commit` and `git * commit ?*`, which Reasonix reads as wildcards. The `?*`
  requires a space after the subcommand, so a file like `commit_notes.txt` is not
  blocked. The rare side effect: `git log --grep commit` is also blocked, while
  `--grep=commit` passes.
- `[skills] disable_implicit_invocation = true` stops the model from discovering and
  invoking skills on its own — you can still call them with `/skill`. This removes
  from the worker Reasonix's built-in review skills, which would duplicate `/revisar`
  without having the plan, and also the `planejar`/`revisar` in `.agents/skills/`:
  Reasonix scans the project's `.agents/` and `.claude/` folders for skills and commands.

If the project already has a `reasonix.toml` — the common case is one that Reasonix
itself wrote, containing only `allow` — `install` adds the missing `deny` and
`disable_implicit_invocation` and leaves the rest alone. If one of those keys already
exists, it stays as it is, with a warning; with `--force`, it replaces only that key's
value and keeps the previous file in `.bak`. A project installed before package
version 1.4.1 keeps the old `deny`, without the wildcards: run `aif install --force`
to replace it.

Pay attention to a detail that depends on the Reasonix version. Up to v1.39.4, lists
do not add up across files: the project's `deny` **replaces** the global config's
inside that project. If you keep `deny` rules there, `install` warns you, and you copy
them into `reasonix.toml`. From v1.39.5, the two lists add up, and `install` does not
warn when it finds that version on the `PATH`.

`.claude/settings.json` gets special handling, because it is the only file in the
package that often competes with something already there. A project that already uses
Claude Code keeps its permissions in that file, and copying over it silently erases
them — you only find out when Claude Code starts asking for confirmation for
everything again. If there is no conflict, `install` copies and moves on. If the
statusline and hooks are already installed — in `settings.json` or
`settings.local.json`, it makes no difference, because Claude Code merges both — it
tells you where they are and does not touch anything. Only when something is left to
install and the file already exists does it stop and ask:

- **1 — `.claude/settings.local.json`**, which is not versioned. It is the default, and
  it avoids imposing your notifications on anyone else working in the repository. If
  `.gitignore` does not yet ignore that file, `install` adds the line.
- **2 — merge into the existing `settings.json`.** The merge is additive and only that:
  it removes no key, replaces no value that is already there, and running it twice
  does not duplicate a hook.
- **3 — skip**, and you resolve it by hand.

This check is by content, not by whether the file exists. That prevents the annoying
case: installing again and choosing the other file would not overwrite anything — it
would duplicate, and every Claude Code stop would become two notifications.

Package versions up to 1.5.0 installed these hooks with Portuguese notification text.
`install` recognizes them as installed and keeps them; `aif install --force` replaces
only those hooks with the English ones, in whichever of the two files they live.

Then **adjust two things**:

- in `REASONIX.md`, the project's test command. It is the last section, and the
  `pytest -q` there is only an example. The command must run from the root of the
  worktree without a `cd` beforehand, finish on its own (no watch mode) and return the
  right exit code — that is how the worker knows whether it can report `READY`. Do not
  point it at a suite that needs a running database or container: it fails for lack of
  infrastructure and the worker reports `BLOCKED` even though nothing is broken.
- in `.ai/implementer.md`, nothing — it is generic on purpose. A permanent project rule
  goes in `.ai/decisions.md`, which all three roles read; `implementer.md` only changes
  if the rule is about how the *worker* behaves.

Finally, **commit**. It is not a courtesy, it is a requirement: `aif open` builds the
worktree with `git worktree add`, so the worktree contains only what is committed on
the base branch. `.ai/implementer.md` and `.ai/decisions.md` are copied into the
worktree by `aif` by hand, which is why they survive without a commit — and so does
`reasonix.toml`, which should not be committed anyway. `REASONIX.md`,
`.claude/commands/`, `.agents/`, `.codex/` and `.opencode/` do not — without a commit,
the worktree opens without the instructions and the planning command does not appear
in the orchestrator.

```bash
cd /path/to/your/project && git add REASONIX.md .ai .claude .agents .codex .opencode; git status --short
```

If you ran `install` with `--force`, the `*.bak` files it left next to the updated
files get swept into `git add`. They do not belong to the project: unstage them with
`git reset -q -- '*.bak'` before committing. And if the project's `.gitignore` covers
a package folder — an `.agents/`, for example — `git add` complains about it; `install`
warns when that happens, because a new file there would never reach the worktree.

Read that `git status` before committing. Everything that came from the package is a
new file, and new files show as `A`. An `M` there means something in the project
changed — `install` does not do that on its own, but your manual merge may have. Undo
it with `git checkout HEAD -- <file>` if it is not what you wanted.

If you forget, `aif open` warns before creating the worktree and asks whether you want
to proceed anyway. It lists what was left out and distinguishes the two cases — a file
never committed and a committed file with pending changes. Pay attention to that
warning: the symptom appears far from the cause. The worktree is born without the
commands, and what you see is the orchestrator opening without finding the planning
command, with nothing pointing to the commit that was missing.

If the project already has a `.ai/decisions.md` from `ai-flow`, it is reused: `aif`
copies that file into each worktree, and all three roles read it.

## 3. Choosing the orchestrator, and preparing the two windows

The orchestrator is the one who plans and reviews. All three write the same
`.ai/current-task.md` and `.ai/review.json`, and `aif` validates all of them the same
way. The choice happens when you open each task:

```bash
aif open "Add rate limiting on the login endpoint"

Which orchestrator will this task use?

  1  Claude Code
  2  Codex
  3  OpenCode
```

The value is stored in `.aif/current.json` until `land` or `drop`, so another terminal
still sees the correct choice. Nothing changes in `.bashrc` and there is no persistent
`export`. `AIF_ORCHESTRATOR` is still accepted as the default for the selection; for
scripts, skip the question explicitly:

```bash
aif open --orchestrator codex "Add rate limiting on the login endpoint"
```

Right after comes the worker question:

```
Which worker will implement?

  1  Reasonix + DeepSeek
  2  Claude Code + claude-haiku-5-5 (effort medium)
```

The default is Reasonix. Both fulfill the same contract, and the difference is cost and
bias. Reasonix charges separately, but little, and takes the part that consumes the most
tokens off your Claude quota. The Claude Code worker costs nothing beyond the
subscription, but it spends the same quota as the orchestrator: if it exhausts the usage
window in the middle of a task, `/revisar` waits along with it. And a reviewer catches
more errors from an author of a different model family. Use Claude when you have quota
to spare and Reasonix for long tasks. `AIF_WORKER` changes the menu's default,
`--worker claude` skips the question, and `AIF_WORKER_MODEL` and `AIF_WORKER_EFFORT`
change the model and effort of the Claude worker (defaults `claude-haiku-5-5` and
`medium`). See ADR-0007 and ADR-0009.

Real differences between the orchestrators, so you choose with your eyes open:

- **Tool guardrails.** In Claude Code they come from the `allowed-tools` of the command
  itself; in OpenCode, from the agent in `.opencode/agents/`. OpenCode's is tighter in one
  respect: it restricts *which paths* can be written, so the planner literally cannot
  touch code. Claude Code's `allowed-tools` grants `Write` without restriction on the
  target — the "don't write code" rule there is the prompt asking. In Codex, the
  `aif-orchestrator` profile blocks code and Git and allows writes only to `.ai/`.
- **The invocation.** Claude Code and OpenCode use `/planejar` and `/revisar`; Codex uses
  `$planejar` and `$revisar`.
- **Status and notifications.** Claude Code has a statusline and notifications. Codex
  receives a notification through the `Stop` hook. OpenCode reads none of these files.

With that chosen, the idea is not to hunt for windows. Two setups:

With the Claude Code worker, there are two Claude sessions in the same folder: open the
worker in a separate terminal, with the command that `aif open` prints (step 6). With
Reasonix:

**A — everything in a single VS Code (recommended).** Install the extension of the
orchestrator you chose and the Reasonix extension (`SivanLiu.reasonix-agent`, which starts
the local `reasonix acp` backend — the CLI must be installed first). Open the worktree as
a folder and keep the two panels side by side.

**B — two desktop apps.** The orchestrator in its app and Reasonix in its app. Alt-tab
comes back, but the notifications tell you when it is time in Claude Code and in Codex.

## 4. Opening a task

```bash
aif open "Add rate limiting on the login endpoint"
```

After the selection, `aif` prints the exact command to open the orchestrator and, with the
Claude Code worker, also the one for the worker. For Codex, it will be:

```bash
codex -c 'default_permissions="aif-orchestrator"'
```

On the first opening of each worktree, confirm that you trust the project; without that
trust Codex deliberately does not load local configuration and Skills. The profile requires
Codex 0.138.0 or newer.

The `aif` commands work from anywhere in the repository, **including from inside the task's
worktree** — it always resolves the main worktree, which is where the state lives. The two
exceptions are `land` and `drop`, which refuse to run from inside the worktree they would
remove.

This creates the branch `ai/add-rate-limiting-on-the-login-endpoint`, the worktree at
`../.ai-flow-worktrees/<project>/<slug>/`, and prints the path. Same branch convention as
`ai-flow` — the two coexist without fighting, as long as you do not have an active task in
both at the same time.

The `<project>` in the middle of the path is not decoration. The directory lives **outside**
the repository, because a worktree inside it is a second copy of the project inside itself,
and everything that walks the tree ends up walking both — an `eslint .`, the context of a
`docker build`, a script that inventories dependencies. But living outside means that sibling
projects under the same parent directory share the same `.ai-flow-worktrees/`. Without the
project name in the path, two tasks with the same description in different repositories
would fight over the same directory — and `git worktree add` fails *after* creating the
branch, leaving an orphan branch that makes the next attempt complain about the wrong thing.

If you prefer another place, `AIF_WORKTREE_DIR` accepts any path, relative to the repository
root or absolute.

```bash
cd "$(aif cd)"
```

Open both agents **in this folder**. It matters: the worktree is what isolates the task, and
that is where the artifacts live.

## 5. Planning (orchestrator)

In Claude Code or OpenCode, inside the worktree:

```
/planejar Add rate limiting on the login endpoint
```

In Codex:

```
$planejar Add rate limiting on the login endpoint
```

It reads the code, writes `.ai/current-task.md`, and finishes by printing a status line and a
block ready to paste into the worker. **Read the plan before moving on** — it is the cheapest
moment to correct course. Editing `current-task.md` by hand is an intended use; the validator
only requires the `## Plan` and `## Acceptance criteria` sections to remain there, with those
exact names.

Check whenever you like:

```bash
aif status
```

## 6. Implementing (worker)

`aif status` says which worker this task uses. The block the orchestrator prints is the same
for both.

### With the Claude Code worker

In a separate terminal, inside the worktree, open the worker with the command that `aif open`
printed — `aif status` repeats that command while it is the worker's turn:

```bash
CLAUDE_CODE_EFFORT_LEVEL=medium claude --model claude-haiku-5-5 \
  --permission-mode acceptEdits --settings .claude/aif-worker.json \
  --append-system-prompt-file REASONIX.md
```

Each part has a reason:

- `CLAUDE_CODE_EFFORT_LEVEL=medium` fixes the effort only for this session. It is not
  `--effort` because that variable, if exported in your shell, overrides the flag.
- `--model claude-haiku-5-5` uses the full ID. In an old Claude Code, the `haiku` alias
  opens Haiku 4.5, which has no effort setting and silently ignores `medium`. Keep `claude`
  up to date (`claude update`): a version that does not yet know Haiku 5.5 warns
  `unrecognized_model`, but still uses the right model and effort.
- `--append-system-prompt-file REASONIX.md` gives Claude the same contract that Reasonix reads
  on its own, and it tells it to read `.ai/implementer.md`.
- `--settings .claude/aif-worker.json` loads the guardrails only in this session: `deny` for
  commit, push, merge, rebase, reset — including with options before the subcommand, such as
  `git -c … commit` —, any `aif` call, writes to `.ai/review.json`, and the `planejar` and
  `revisar` skills. If they lived in the project's `settings.json`, they would also block
  `/revisar` for a Claude Code orchestrator in the same worktree.
- `--permission-mode acceptEdits` lets edits pass straight through and asks for your approval
  for shell commands, such as the tests. An "always allow" writes `.claude/settings.local.json`
  in the worktree, which `aif accept` never commits.

Paste the block and let it run. When the worker finishes with `READY`, go back to the
orchestrator. When correcting a rejection, paste the new block into the same session.

### With Reasonix

Before pasting, check Reasonix's bar:

- under the **+**, do not select Goal or Plan — with nothing selected, the mode is Normal;
- for permission, **Workspace access**, not Full access or Read only.

Then copy the block the orchestrator printed — only what is inside the code block — and paste
it into Reasonix. It is a lean *task contract*: the request, the plan's own constraints and the
closing line. The rest — not committing, staying inside `Files`, the report format, when to
pause — the worker already receives from `REASONIX.md`, which Reasonix loads on its own every turn.

Why not Goal: in Reasonix, Goal has no default limit on rounds, turns, time or rounds without
progress. It continues until the model itself judges the task complete or stuck — and it has
already trapped the worker in a loop. In Normal mode, the turn ends when the worker reports, and
`.ai/implementer.md` caps fix attempts on a red test at 3. If you ever use Goal anyway, put a
ceiling in the global config:

```toml
# ~/.reasonix/config.toml
[agent]
goal_token_budget = 20000000
```

Plan is also left out: it makes Reasonix write and confirm a plan of its own, and this task's plan
already exists and has been read by you.

Why Workspace access: Full access skips tool approval, and then the only guardrail left is the
`deny` in `reasonix.toml`. Read only does not let the worker write.

Let it run. It reads `REASONIX.md` → `.ai/implementer.md` → `.ai/current-task.md`, implements,
runs the tests and ends with:

```
READY → hand back to the orchestrator.
```

If `PLAN CONFLICT` appears, do not force it: go back to the orchestrator and replan. It is the
worker saying the map does not match the territory.

## 7. Reviewing (orchestrator)

Back in Claude Code or OpenCode, in the same session:

```
/revisar
```

In Codex:

```
$revisar
```

It reads the diff against the plan, writes `.ai/review.json` and finishes in one of two ways:

- **REJECTED** — prints a fix block. Paste it into the worker, back to step 6. The worker will
  address only the `CRITICAL`, `HIGH` and `MEDIUM` items.
- **APPROVED** — tells you to run `aif accept`.

## 8. Committing (you)

```bash
aif accept
```

`aif` revalidates `review.json` from scratch — schema, required fields, severities — and applies
the rule `ai-flow` already applied: **an `approved` verdict that lists a blocking issue counts as
`changes_required`**. Only after that does it commit, on the task branch. No push, no merge, no
touching the base. Left out of the commit are `.ai/current-task.md`, `.ai/review.json`, `.reasonix/`,
`reasonix.toml` and `.claude/settings.local.json`: the plan, the verdict and the apps' local state
are ephemeral and per worktree — committing them would make the next task start with the previous
task's plan and `approved`.

Why not let the orchestrator commit on its own? Because it is the one who wrote the verdict. A gate
that the reviewed party opens is not a gate — it is decoration. `aif accept` is one keystroke; the
independence is what matters.

## 9. Testing (you, for real)

`accept` is not `tested`. The review **read the diff**; it did not run the code, start the service
or touch the database. All the gate guarantees is that a second model looked at the change and found
nothing blocking — which is not nothing, but it is not execution either.

The worktree stays up precisely for this. Go to it and exercise the change the way it will run in
production: same configuration, same data, same external services.

```bash
cd "$(aif cd)"
git diff main...ai/<slug>   # exactly what is going to land
<the project's test suite>
<the system actually running>
```

## 10. Integrating (you)

```bash
aif land
```

One command, three things: it merges the task branch into the base, removes the worktree and
deletes the branch. Run it from the repository root — `aif` refuses if you are *inside* the worktree
that would disappear from under your feet.

It does not require a clean tree: git itself already refuses a `checkout` or a `merge` that would
trample local work. If there is a conflict, `land` **undoes the merge and changes nothing**, showing
the reason and suggesting a rebase:

```bash
git -C "$(aif cd)" rebase main   # resolve the conflicts there
aif land                         # and try again
```

None of this pushes to `origin`. `land` finishes by printing the suggested `git push` and stops there
— the last door before the code leaves your machine remains yours.

If instead of integrating you want to throw it away, `aif drop` removes the worktree and branch (with
a warning, if the task had already been accepted).

---

## Seeing tokens and getting notified

Claude Code and Codex receive notifications when they finish. OpenCode does not read the package's
hook files and has to be watched in its own window.

The package's `.claude/settings.json` does two things:

**Statusline** with model, project, accumulated cost and session tokens — something like
`[Opus] tap-list | $0.42 | 53k tok`. The field names the statusline receives can change between
versions; if the line comes out empty, check the reference at `code.claude.com/docs/en/hooks`. For a
one-off check, `/context` and `/cost` work without any configuration.

**`Stop` and `Notification` hooks** tell you when Claude finishes or needs you. Each hook looks first
for Linux's `notify-send` and falls back to macOS's `osascript`, so the same `settings.json` works on
both; if neither is found, it does nothing and gets out of the way. The hooks fire the same way in the
terminal, in IDE extensions, in the desktop app and on the web — so they work in either setup from
step 3. `.codex/hooks.json` gives Codex an equivalent `Stop` notification, without the cost/token
statusline.

On the Reasonix side, the desktop app already shows the tool loop, the approvals and the per-turn
checkpoints. Workspace access approves ordinary work inside the worktree on its own, and what matters
stays locked: the `deny` in `reasonix.toml` blocks commit, merge and `aif` in any mode, and the sandbox
limits writes to the worktree. In the CLI, the equivalent is `reasonix --permission-mode auto`.

---

## The traffic light, for when you lose the thread

```bash
aif status
```

| State | Next step |
|---|---|
| plan missing or invalid | orchestrator: `/planejar` or `$planejar` |
| plan ok, no code changes | worker (Reasonix in Normal mode, or Claude Code): paste the block |
| code changes, no review | orchestrator: `/revisar` or `$revisar` |
| review requires changes | worker: paste the fix block |
| review approved | `aif accept` |
| accepted, integration pending | test for real, then `aif land` |

Full commands: `install`, `open`, `cd`, `status`, `verify`, `accept`, `land`, `drop`.

Environment variables: `AIF_BRANCH_PREFIX` (default `ai`), `AIF_WORKTREE_DIR` (default
`../.ai-flow-worktrees`), `AIF_COMMIT_PREFIX` (default `feat`) and `AIF_ORCHESTRATOR` (initial
default `claude`; accepts `codex` and `opencode`), `AIF_WORKER` (initial default `reasonix`; accepts
`claude`), `AIF_WORKER_MODEL` (default `claude-haiku-5-5`) and `AIF_WORKER_EFFORT` (default `medium`).
The effective orchestrator and worker are chosen and saved by `aif open`.

While there is an accepted task that has not been integrated, `aif open` refuses to open another —
close the cycle with `land` or `drop` first.

---

## If you want to bring this into ai-flow itself

Today `ai-flow` does not serve as the registry office for this loop, for a specific reason:
`step_review()` calls `artifacts.clear_review()` **before** invoking the reviewer, so it erases the
`review.json` the GUI has just written. `step_plan()` already does the right thing — it checks
`has_valid_plan()` and reuses the existing plan without calling the planner.

The change is symmetric and small: a `has_valid_review()` in `ArtifactStore` and a short-circuit at the
start of `step_review()`, just like the plan's. Once that is done, `ai-flow resume` starts closing the
task by reading what the GUIs produced, and `aif` becomes redundant.

It is, by the way, the first perfect task to run through this loop.
