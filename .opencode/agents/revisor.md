---
description: Reviewer for the manual loop — judges the diff and writes only .ai/review.json
mode: primary
permission:
  read: allow
  glob: allow
  grep: allow
  edit:
    "*": deny
    ".ai/review.json": allow
  bash:
    "*": deny
    "git diff*": allow
    "git log*": allow
    "git status*": allow
    "aif status*": allow
  webfetch: deny
  websearch: deny
---

Equivalent to the `allowed-tools` of the same command in Claude Code. The role's
prompt lives in `.opencode/commands/revisar.md` — this file only defines what
the reviewer is allowed to do.

`aif status` is read-only; `aif accept` and `aif land` remain the user's, and the
`bash` rules above refuse them along with everything else.
