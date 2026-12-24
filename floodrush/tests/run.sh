#!/bin/bash
# Headless checks: game flow and touch gestures, every creature encounter, the three disasters,
# route sweeps (every static obstacle passable for 5 km per seed), placement audits (nothing overlaps) and the camera's view.
cd "$(dirname "$0")/.."; export XDG_DATA_HOME=$(mktemp -d); F=$(mktemp)
g() { timeout 170 godot --headless $X --path . res://tests/test.tscn -- --qa "$@" 2>&1 | grep -E "FAIL|SCRIPT ERROR|crashed|checks,|seed|^view|^storm" | tee -a "$F"; }
g --part=flow &
X="--fixed-fps 60" g --part=wild &
X="--fixed-fps 60" g --part=storm &
g --part=route --seed=1 &
wait
for s in ${SEEDS:-2 3}; do g --part=route --seed=$s & g --part=place --seed=$s & done
wait
X="--fixed-fps 60" g --part=view --only=2:dragon:elder,8:strike:ember_worm &
X="--fixed-fps 60" g --part=view --only=9,10 &
X="--fixed-fps 60" g --part=view --only=11,6 &
X="--fixed-fps 60" g --part=view --only=5:colossus:dune_colossus,0 &
wait
X="--fixed-fps 60" g --part=power &
for z in 8 6 5; do X="--fixed-fps 60" g --part=boss --only=$z & done
wait
! grep -qE "FAIL|SCRIPT ERROR|crashed" "$F" && [ "$(grep -c 'checks,' "$F")" -gt 1 ]
