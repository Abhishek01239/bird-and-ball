# Frostline Dash: Flood Rush

Endless water-riding adventure for Android, portrait. A small animal in an inflatable tube is carried over flooded rooftops, through houses, drains, mountain rapids, an abandoned ironworks and a frozen valley. Godot 4.4.1, GDScript, no plugins.

## Controls

| Gesture | Action |
|---|---|
| Drag left / right | Steer (follows the finger) |
| Flick up, or tap | Hop |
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

Useful arguments: `--zone=0..4`, `--force=street` (repeat one rooftop piece), `--god`, `--q=0..2`, `--log`.

## Build

Needs the Godot 4.4.1 Android export templates, an Android SDK, JDK 17 and a debug keystore set in the editor settings.

```bash
godot --headless --path . --export-debug "Android APK" build/FrostlineFloodRush.apk
```
