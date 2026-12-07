#!/usr/bin/env bash

if command -v notify-send >/dev/null 2>&1; then
  notify-send -u normal "Codex" "Finished — check the handoff"
elif command -v osascript >/dev/null 2>&1; then
  osascript -e 'display notification "Finished — check the handoff" with title "Codex"'
fi 2>/dev/null || true
