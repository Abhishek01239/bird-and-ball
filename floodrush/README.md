# Frostline Dash: Flood Rush

Endless water-riding adventure for Android, portrait. A small animal in an inflatable tube is carried over flooded rooftops, through houses, drains, mountain rapids, an abandoned ironworks, a frozen valley, red canyons, tide islands, an alien reach, ember fields, an avalanche pass, a live railway and a desert under a sandstorm, with the dragons, giants, serpents and whale of Frostline: Wild Dimension living in them. Godot 4.4.1, GDScript, no plugins.

## Controls

| Gesture | Action |
|---|---|
| Drag left / right | Steer (follows the finger) |
| Flick up, or tap | Hop; with a creature's prompt on screen, tap to mount, surf or float |
| Flick down | Duck (drop faster while airborne) |
| Hold, or press the round gauge | Boost |

The gauge shows the three air chambers and the boost charge. Losing all three chambers, or falling off an edge, ends the run. Steering buttons, sensitivity, camera shake, vibration, volume and graphics level are in Settings. Android back pauses.

## Places

| Place | Pieces |
|---|---|
| Rooftops | flat roofs, slate ridges, jumps between buildings, a ride through a house window into a drain, flooded streets with cars, arch passages |
| The Undercroft | brick tunnels, a fork (calm side or fast side), columned cisterns, sudden drops, round drains |
| Spring Melt | rapids, a gorge with rockfall, waterfalls, trestle bridges, fallen trunks |
| Ironworks | canals, flooded mill halls with turning machinery and falling beams, big pipes, a water wheel |
| Frost Valley | meltwater and ice, fences, hay bales, ride-through barns, snowy gorge |
| Red Canyon | rapids between sandstone walls, natural arches, mesas on the horizon |
| Tide Isles | open sea with islands, stacks, a marked channel |
| Alien Reach | glowing water, crystals, veined rock, aurora |
| Ember Fields | basalt columns, lava veins and lava falls |
| White Pass | snow slopes, pine stands, narrows, icicle roofs, ice falls |
| Iron Line | three tracks, stations, truss bridges, tunnels, a level crossing |
| Dune Sea | dune crests, drifts, buried ruins, rock pillars |

The menu's place picker sets where a run starts; the route then tours the others.

## Creatures (`scripts/wild.gd`)

| Encounter | What happens |
|---|---|
| Five dragons | Dodge marked lanes of breath, then tap to ride the tired dragon over the route |
| Four colossi | Ride between the walking legs |
| Two worms, sea serpent | Dodge the ringed strikes |
| Two stalkers | Dodge the pounce lane |
| Whale | It breaches; tap to surf its swell |
| Gravity bloom | Tap to float in its field |
| Falling fire | Read the rings |

## Disasters (`scripts/disaster.gd`)

| Disaster | What happens |
|---|---|
| Avalanche | The snow front chases and gains; mistakes let it closer. Dodge rolling snowballs, falling ice and snow bursts |
| Trains | Oncoming trains on marked tracks, trains overtaking alongside, one across the level crossing |
| Sandstorm | The storm closes in, sight drops, gusts push sideways; hop sand waves, dodge debris and collapsing rock |

Four older places have a hazard of their own between encounters: breaking waves (Tide Isles), lava bombs (Ember Fields), boulders (Red Canyon) and drums (Spring Melt). `scripts/guard.gd` checks every spawn: nothing starts in or directly ahead of the player, and a way past must stay open.

## Code map (`scripts/`)

| File | Responsibility |
|---|---|
| `game_manager.gd` | Menu / run / pause / game over, scoring, wiring |
| `track.gd` | The route as a curve; converts (distance, across, height) to world space, with a floating origin |
| `planner.gd` | Chains sections by rules, zone changes, difficulty |
| `world_gen.gd` | Section data, threaded building, water surface and current queries, moving solids |
| `zones.gd`, `zone_city.gd`, `zone_wild.gd` | Section builders: geometry, obstacles, collectibles |
| `geo.gd`, `kit.gd`, `mats.gd`, `vehicles.gd` | Mesh building, building kit, material tables |
| `player_tube.gd`, `rider_model.gd` | Tube physics and collisions; riders and tubes |
| `follow_cam.gd`, `touch_input.gd` | Camera, gestures |
| `water_fx.gd`, `fx.gd` | Wake, spray, splashes, glass, debris |
| `sky_light.gd` | Skies, sun, fog, exposure per zone |
| `quality.gd` | Low / Medium / High and automatic resolution |
| `audio_manager.gd`, `save_system.gd`, `game_ui.gd` | Sound, profile, screens |
| `disaster.gd`, `guard.gd` | Disasters and native hazards; spawn checks |
| `zone_storm.gd` | Sections of the pass, the railway and the dunes |
| `wild.gd` | Creature encounters, rides, telegraphs, distant life |
| `creature.gd`, `dragon.gd`, `beasts.gd`, `serpents.gd`, `drifters.gd` | Creature bodies and animation |
| `zone_far.gd` | Scenery of the canyon, isles, alien and ember places |
| `bot.gd`, `qa.gd` | Autopilot and screenshot tools, active only with command-line arguments |

The section data a builder writes is the same data the physics reads, so what you see is what you hit.

## Test

```bash
tests/run.sh
```

Autopilot soak:

```bash
godot --headless --fixed-fps 60 --path . -- --qa --bot --seed=21 --secs=170
```

Useful arguments: `--zone=0..11`, `--ev=dragon:fire` (which creature appears), `--perf` (script time per frame; run with `--max-fps 60`), `--force=street` (repeat one rooftop piece), `--god`, `--q=0..2`, `--log`.

## Build

Needs the Godot 4.4.1 Android export templates, an Android SDK, JDK 17 and a debug keystore set in the editor settings.

```bash
godot --headless --path . --export-debug "Android APK" build/FrostlineFloodRush.apk
```
