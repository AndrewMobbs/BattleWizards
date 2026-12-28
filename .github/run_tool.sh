#!/bin/sh
# Runs Godot on the game with these arguments, and fails if it hits a script
# error. Godot itself only prints those.
set -u
log=$(mktemp)
timeout 300 "$GODOT_BIN" --headless --path game "$@" >"$log" 2>&1
code=$?
tail -n 40 "$log"
if [ "$code" -ne 0 ]; then
  echo "It ended with $code"
  exit 1
fi
if grep -q "SCRIPT ERROR" "$log"; then
  grep -A 4 "SCRIPT ERROR" "$log"
  exit 1
fi
