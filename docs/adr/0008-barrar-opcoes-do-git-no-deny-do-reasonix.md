# ADR-0008 — Block Git options before the subcommand in the Reasonix deny rules

- Status: Superseded by [ADR-0010](0010-trocar-reasonix-por-opencode-como-worker.md)
- Date: 2026-09-30

## Context

ADR-0006 turned the worker's prohibitions into `deny` rules in `reasonix.toml`,
in prefix form: `Bash(git commit:*)`. While building the Claude Code worker's
guardrails (ADR-0007), we saw that in Claude Code a prefix rule lets
`git -c user.name=x commit` through. That is exactly the command a model tries
when Git identity is missing.

Reasonix has the same gap. In its code (`internal/permission`, v1.39.5), a rule
ending in `:*` compares the command's leading words one by one, and does not skip
Git's global options. In a real test with `reasonix -p`, where nothing but the
`deny` was holding, `git -c user.name=x commit`, `git -C . commit` and
`git --no-pager commit` created commits, and only `git commit` was denied.

The syntax also differs from Claude Code's. In Reasonix, a pattern ending in
` *` is read as a prefix, not as a wildcard, so the `git * commit *` form from
`.claude/aif-worker.json` does not work here. A pattern that does not end in
`:*` or ` *` becomes a wildcard over the whole command, where `*` matches any
sequence and `?` matches one character.

The same version, v1.39.5 (28/09/2026), changed two things that ADR-0006 stated
as facts:

- A project file only restricts. Its `deny` and `ask` are added to the global
  config's, instead of replacing them, and the project's `mode` and `allow` are ignored.
- An "Always allow" given in a folder is now written to
  `~/.reasonix/project-grants.json`, per folder, and no longer to the project's
  `reasonix.toml`.

Up to v1.39.4, the two facts of ADR-0006 still hold.

## Decision

Each prohibited subcommand — `commit`, `push`, `merge`, `rebase` and `reset` —
keeps its prefix rule and gains two wildcard rules:

- `Bash(git * commit)`, for the subcommand at the end of the command;
- `Bash(git * commit ?*)`, which requires a space after the subcommand and at
  least one more character.

The `?*` avoids the form ending in ` *` and, by requiring the space, does not
block a file whose name starts with the subcommand, such as `commit_notes.txt`.

`reasonix.toml` stays local, outside git and copied into each worktree: versions
before v1.39.5 still write to it. `aif install` only warns about global `deny`
rules when it does not find a Reasonix v1.39.5 or newer on the `PATH`. Without
the CLI, for example with only the desktop app, it warns in the same way, with
the version caveat.

## Consequences

- In a real test with v1.39.5, the following were denied: `git -c … commit`,
  `git -C . commit`, `git --no-pager commit`, `git -c … commit` without
  arguments, the same bypasses for `push`, `merge`, `rebase` and `reset`, and a
  bypass inside a compound command (`cd . && git -C . commit`). These passed:
  `git diff -- commit_notes.txt`, `git log -- reset_utils.txt`,
  `git log --grep=commit`, `git log --no-merges` and `git -C . status`.
- Known false positive: `git log --grep commit`, with a space, is blocked. By the
  same form, `git stash push` is also blocked. These are rare in a worker's work
  and can be avoided with a different phrasing.
- The `install` key-by-key merge does not change. A project that already has a
  `deny` keeps it until `aif install --force` is run, which replaces only that
  key's value and keeps a `.bak`.
- `Bash(aif:*)` still only catches `aif` invoked by name. An explicit path, such
  as `~/.local/bin/aif accept`, is not covered. This stays as it is: `aif accept`
  still revalidates the verdict, and the worker has no reason to call it by path.

## Relations

- Updates [ADR-0006](0006-worker-em-modo-normal-com-contrato-enxuto.md): the
  format of the `deny` rules changes, and the claims that lists do not add up and
  that Reasonix writes each "Always allow" to `reasonix.toml` hold only up to v1.39.4.
- Applies to Reasonix the protection that
  [ADR-0007](0007-escolher-worker-por-tarefa.md) introduced for the Claude Code
  worker, using Reasonix's own syntax.
