#!/bin/bash
# Headless checks: game flow and touch gestures, every creature encounter, the three disasters, power-ups, daily goals, boss chases, upgrades, riders, second chance,
# graphics levels, every shape of screen, ads and consent rules, the ring on every dragon's back,
# route sweeps (every static obstacle passable for 5 km per seed), placement audits (nothing overlaps) and the camera's view.
cd "$(dirname "$0")/.."; export XDG_DATA_HOME=$(mktemp -d); F=$(mktemp)
g() { timeout 170 godot --headless $X --path . res://tests/test.tscn -- --qa "$@" 2>&1 | grep -E "FAIL|SCRIPT ERROR|SHADER ERROR|crashed|checks,|^seed|^view|^storm" | tee -a "$F"; }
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
for h in 0 1; do X="--fixed-fps 60" g --part=power --half=$h & done
for z in 8 6; do X="--fixed-fps 60" g --part=boss --only=$z & done
wait
for z in 5 2; do X="--fixed-fps 60" g --part=boss --only=$z & done
X="--fixed-fps 60" g --part=gear &
X="--fixed-fps 60" g --part=rescue &
g --part=speed &
X="--fixed-fps 60" g --part=screens &
X="--fixed-fps 60" g --part=ads &
wait
for k in fire ice storm elder aurora; do X="--fixed-fps 60" g --part=seat --only=$k & done
wait
! grep -qE "FAIL|SCRIPT ERROR|SHADER ERROR|crashed" "$F" && [ "$(grep -c 'checks,' "$F")" -eq $((24 + 2 * $(wc -w <<< "${SEEDS:-2 3}"))) ] # every part reported back
