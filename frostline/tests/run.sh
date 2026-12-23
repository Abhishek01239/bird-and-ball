#!/bin/bash
# Runs the functional tests against a throwaway profile directory.
cd "$(dirname "$0")/.."; export XDG_DATA_HOME=$(mktemp -d); r=0
g() { timeout 60 godot --headless --path . --fixed-fps 60 res://tests/test_game.tscn -- "$@" 2>&1 | grep -E "PASS|FAIL|SCRIPT ERROR|at: .*res://"; }
g; g --phase=2
f=$(find "$XDG_DATA_HOME" -name profile.json); echo '{"broken' > "$f"; g --phase=3
