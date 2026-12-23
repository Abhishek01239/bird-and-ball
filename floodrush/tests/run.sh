#!/bin/bash
# Headless checks: game flow and touch gestures, then route sweeps (every static obstacle passable for 5 km per seed).
cd "$(dirname "$0")/.."; export XDG_DATA_HOME=$(mktemp -d); F=$(mktemp)
g() { timeout 170 godot --headless --path . res://tests/test.tscn -- --qa "$@" 2>&1 | grep -E "FAIL|SCRIPT ERROR|checks,|seed" | tee -a "$F"; }
g --part=flow &
for s in ${SEEDS:-1 2 3}; do g --part=route --seed=$s & done
wait
! grep -qE "FAIL|SCRIPT ERROR" "$F" && [ "$(grep -c 'checks,' "$F")" -gt 1 ]
