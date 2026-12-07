---
description: Planner for the manual loop — reads the code and writes only .ai/current-task.md
mode: primary
permission:
  read: allow
  glob: allow
  grep: allow
  edit:
    "*": deny
    ".ai/current-task.md": allow
  bash:
    "*": deny
    "git diff*": allow
    "git log*": allow
    "git status*": allow
    "ls*": allow
  webfetch: deny
  websearch: deny
---

Equivalent to the `allowed-tools` of the same command in Claude Code. The role's
prompt lives in `.opencode/commands/planejar.md` — this file only defines what
the planner is allowed to do.

The rule that matters is the one in the `edit` section: the planner writes the
contract and nothing else. `bash` denies everything by default and reopens only
the four read-only commands, because in OpenCode the last matching rule is the one that applies.
