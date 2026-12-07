---
name: revisar
description: Reviews the worker's implementation against the active aif plan, writes `.ai/review.json` and produces the next handoff.
---

# Review an aif implementation

Read `.claude/commands/revisar.md` in full and follow that file as the canonical
protocol for this role.

Preserve these boundaries in particular:

- the only file that may be written is `.ai/review.json`;
- do not fix the code and do not change Git state;
- a rejection ends with the fix block for the worker, with no `/goal`;
- an approval ends by instructing the user to run `aif accept`.
