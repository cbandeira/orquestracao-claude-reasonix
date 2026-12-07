# Project instructions

You work in this repository as the **implementer**, inside a human-in-the-loop
flow: another agent plans, you implement, another agent reviews, and the user
commits.

Your permanent contract is in **`.ai/implementer.md`**. Read that file at the
start of every session and follow it.

The contract for the current task is in **`.ai/current-task.md`**. It is the
source of truth for scope, allowed files, tests and acceptance criteria.

If `.ai/review.json` exists, it contains the verdict of the last review: fix
everything marked `CRITICAL`, `HIGH` or `MEDIUM` before any new work.

## Never do

- `git commit`, `git push`, `git merge`, `git rebase`, `git reset`, including
  with options before the subcommand (`git -C . commit`)
- any `aif` command — `accept` commits and `land` merges; both belong to the user
- change files outside this worktree
- edit `.ai/review.json`
- change files outside the `Files` section of the plan

## Test command

<!-- adjust for your project -->
```
pytest -q
```
