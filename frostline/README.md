# Frostline: Wild Dimension

Endless 3D creature-surfing survival for Android, portrait only. Godot 4.4.1, GDScript, no plugins.

There are no levels. A run lasts until the board breaks: distance, speed, creatures met and dimensions reached are the score.

## Controls

| Gesture | Action |
|---|---|
| Drag left / right | Steer (1:1 with the finger, also in the air) |
| Flick up / down | Jump / slide (fast-fall while airborne) |
| Hold | Boost |
| Double tap | Interact with a creature (mount, catch the swell) |

On-screen buttons and steering sensitivity are in Settings. The Android back button pauses, then resumes.

## Dimensions and encounters

Frozen Mountains, Neon Metropolis, Ancient Forest, Shifting Dunes, Leviathan Sea, Xeno Planet, Ember Rift.

Ridable: dragons, the Tidemother's swell, worm tunnels, Gravity Bloom low gravity.
Hazards: dragon breath, avalanche, colossus footfalls, stalkers, sea serpent, shoals, Void Manta, falling trees and towers, meteors, trains, traffic, sandstorms, collapsing bridges.

## Code map (`scripts/`)

| File | Responsibility |
|---|---|
| `main.gd` | Menu / run / pause / death flow, Android lifecycle, wiring |
| `player.gd`, `touch_input.gd`, `follow_camera.gd` | Movement and collision, gestures, camera |
| `world.gd`, `biomes.gd`, `props.gd` | Seeded planner, threaded 60 m chunks, pooling, scenery |
| `city.gd`, `looks.gd`, `scan_index.gd` | Building construction, 18 lighting and weather looks, generated index of converted scans |
| `event_director.gd` | Chooses, spaces, telegraphs and runs encounters |
| `creature.gd` + `dragon`, `beasts`, `serpents`, `drifters`, `rider` | Skinned rigs and procedural animation |
| `mesh_kit.gd` | Mesh builder with bone weights |
| `atmosphere.gd`, `fx.gd`, `audio_manager.gd`, `performance_manager.gd` | Sky and light, particles, sound, quality presets and adaptive resolution |
| `save_system.gd`, `game_ui.gd` | Profile with backup file, all screens |
| `qa.gd`, `zoo.gd` | Test and preview tools (`zoo` is excluded from exports) |

## Test

```bash
tests/run.sh
```

Autopilot soak (prints deaths, frame times and errors):

```bash
godot --headless --fixed-fps 60 -- --qa --bot --secs=200 --seed=1
```

Add `--look=storm` (names in `looks.gd`), `--quality=0..2`, `--event=dragon`, `--biome=0..6` or `--start=15000` to target something specific.

## Rebuild the scanned assets

Only needed to change them; the converted files are in the repository. Put Poly Haven sources (listed in ASSETS.md) under `$SCAN_WORK/src`, then run the scripts in `tools/scan_convert` (`stat.py`, `tree.py`, `ground.py`, `sky.py`, `far.py`, then `place.py`) and `tools/import_scans.gd`. They need numpy, scipy, Pillow and meshoptimizer.

## Build

Needs the Godot 4.4.1 Android export templates, an Android SDK and a debug keystore configured in the Godot editor settings.

```bash
godot --headless --export-debug "Android APK"
```

The `Android AAB` preset uses the Gradle build: JDK 17 and *Project > Install Android Build Template* first. Google Play needs your own release keystore; keystores are git-ignored on purpose.

Assets and licences: [ASSETS.md](ASSETS.md)
