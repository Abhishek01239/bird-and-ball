# Flood Rush Anime

Endless water-riding adventure for Android, portrait. This is the anime version of Flood Rush: its own game with its own app id, installed beside the realistic one in `../floodrush`. A rider in an inflatable tube is carried over flooded rooftops, through houses, drains, mountain rapids, an abandoned ironworks, a frozen valley, red canyons, tide islands, an alien reach, ember fields, an avalanche pass, a live railway and a desert under a sandstorm, with the dragons, giants, serpents and whale of Frostline: Wild Dimension living in them. Godot 4.7.2, GDScript. On Android a small plugin of its own connects Google's ads and consent SDKs; the game is complete and playable offline without them.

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

## Power-ups (`scripts/powers.gd`)

| Pick-up | Effect |
|---|---|
| Duck magnet | Pulls in ducks from up to 8 m for 11 s |
| Bubble shield | Takes the next blow instead of an air chamber |
| Slow time | The world runs at about 60% speed for 6 s |
| Double score | All points count twice for 13 s |

They float every 150 to 230 m, only over water with nothing in the way.

## Boss chases (`scripts/boss.gd`)

The first comes after about 1.5 km, the next about 2.6 km after the last one ends, in Spring Melt, Red Canyon, Alien Reach and Ember Fields (Storm Tyrant) or Tide Isles (Leviathan). Collect the drifting sparks: each one strikes the boss, nine bring it down. Every third hit starts a harder stage. Win for 5,000 points, a trail of ducks and a power-up. After 72 seconds it gives up and leaves.

## Daily goals (`scripts/goals.gd`)

Three goals a day pay 80, 180 and 350 ducks, and 200 more for all three. A daily gift grows from 50 to 500 ducks over seven days in a row. Everything works offline and uses the date of the device.

## Upgrades, riders, second chance (`scripts/gear.gd`)

| Upgrade | Levels | Ducks | Effect |
|---|---|---|---|
| Longer magnet | 5 | 100 to 800 | 1.5 s more pull per level, up to 18.5 s |
| Stronger boost | 5 | 120 to 900 | 0.5 s longer and a little faster per level, up to 5.5 s |
| Starting shield | 1 | 700 | Every run starts in a bubble |
| Fourth air chamber | 1 | 1,500 | One more crash before the tube pops |

| Rider | Good at |
|---|---|
| Pip, otter | Steers faster |
| Moss, tree frog | Hops higher |
| Ember, red panda | Power-ups last 25% longer |
| Dot, seal pup | Boost lasts 40% longer |
| Rascal, raccoon | Every fifth duck counts twice |
| Kai, river runner (first rider) | Steers faster |
| Suzu, wave dancer (600 ducks) | Hops higher |

Once per run, after a pop or a fall, the ride can go on for 100 ducks plus 50 per full kilometre (500 at most). The rider returns on the nearest clear water with two chambers and three safe seconds. A boss fight continues; other dangers leave. Quitting from the pause screen keeps the ducks collected so far.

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
| `quality.gd` | Auto / Low / Medium / High / Ultra, see Devices |
| `audio_manager.gd`, `save_system.gd`, `game_ui.gd` | Sound, profile, screens |
| `disaster.gd`, `guard.gd` | Disasters and native hazards; spawn checks |
| `powers.gd`, `goals.gd`, `boss.gd` | Power-ups, daily goals and gifts, boss chases |
| `ads.gd`, `../release.cfg` | When ads may appear, rewards, consent, audience; the owner's IDs and choices |
| `../addons/frost_ads/`, `../android_plugin/` | The compiled Android plugin with its export settings, and its source |
| `gear.gd` | Upgrades, rider abilities, price of the second chance |
| `zone_storm.gd` | Sections of the pass, the railway and the dunes |
| `wild.gd` | Creature encounters, rides, telegraphs, distant life |
| `creature.gd`, `dragon.gd`, `beasts.gd`, `serpents.gd`, `drifters.gd` | Creature bodies and animation |
| `zone_far.gd` | Scenery of the canyon, isles, alien and ember places |
| `bot.gd`, `qa.gd` | Autopilot and screenshot tools, active only with command-line arguments |

The section data a builder writes is the same data the physics reads, so what you see is what you hit.

## Anime look

| Part | Where |
|---|---|
| Light in steps, coloured shadows, rim light | `tools/shaders/toon.gdshaderinc` and the shaders beside it. After an edit run `python3 tools/build_shaders.py`, which writes `shaders/` |
| Contours on riders, tubes, cars, ducks | `tools/shaders/ink.gdshader`; fine scenery lines on High: `shaders/lines.gdshader` |
| Painted skies, plaster, tiles, timber, signs, foam | `tools/paint_sky.py`, `tools/paint_textures.py`, `tools/paint_japan.py` |
| Flooded Japanese city | `scripts/japan.gd` (houses, shops, bridges, gates, trees) |
| Kai and Suzu | `tools/make_kids.py`, then `tools/import_riders.gd` |
| Speed lines, impact star, petals | `scripts/speed_lines.gd`, `scripts/water_fx.gd` |

All twelve places have the full treatment: `scripts/scenery.gd` builds the trees, plants, farmhouses, shrines, gates, lanterns and floating islands for every place after the Rooftops, and `ON` in that file says what stands where.

## Devices

- Android 7 or newer with OpenGL ES 3.0. Phones with Vulkan use it; all others fall back to OpenGL by themselves and always start on the Low level.
- The APK runs on 32-bit and 64-bit ARM phones. The store bundle also covers 64-bit Intel devices (some Chromebooks); the store sends each device only its own part.
- Any screen shape. Up to 9:16 the picture keeps its width. On tablets, unfolded phones and wide windows it keeps its height, menus stay a column in the middle, and a finger moves as far as on a phone.
- Four graphics levels. Auto starts from the graphics chip and memory (`Perf.rate`), then follows the measured frame rate: too slow lowers the resolution, then the level; 25 seconds of steady full speed tries the next level when the next ride is built, and goes straight back if the phone cannot hold it (tried again ten rides later). Memory sets the highest level Auto may try (`Perf.room`). After unfolding, the resolution is worked out again.
- Ultra: full resolution up to 1440p-class screens, longer water reflections, farther and softer shadows, detailed models further away, more plants.
- On Low, distant buildings are part of their section's own mesh (`WorldGen._soften`): about a quarter fewer draw calls in the city.
- Without Vulkan there are no sun shadows, glow or fine scenery lines on any level.
- `tools/build_shaders.py` writes the colour conversion OpenGL needs into every shader. Look at a change in both: add `--rendering-method gl_compatibility`.
- Checks: `--part=screens` (ten screen shapes, every menu). iPhone and iPad need a Mac to build and are not covered.

## Test

```bash
tests/run.sh
```

Autopilot soak:

```bash
godot --headless --fixed-fps 60 --path . -- --qa --bot --seed=21 --secs=170
```

Useful arguments: `--zone=0..11`, `--ev=dragon:fire` (which creature appears), `--perf` (script time per frame; run with `--max-fps 60`), `--force=street` (repeat one rooftop piece), `--god`, `--q=0..3`, `--log`.

## Build

Needs Godot 4.7.2 with Android export templates, Android SDK platform 36 with build tools 36.1.0, JDK 17 and a debug keystore set in the editor settings.

A test build. It always shows Google's test ads:

```bash
godot --headless --path . --install-android-build-template --export-debug "Android APK" build/FloodRushAnime.apk
```

The store build needs your own signing key and settings: `docs/google-play-release-checklist.md`.

After changing `android_plugin/`:

```bash
tools/build_ads_plugin.sh
```

## Ads, privacy and publishing

| Document | About |
|---|---|
| `docs/google-play-release-checklist.md` | Everything between this repository and the store |
| `docs/admob-setup-guide.md` | Your AdMob account, IDs and safe testing |
| `docs/target-audience-checklist.md` | A decision only the owner can make |
| `docs/privacy-policy.md`, `.html` | Prepared policy with placeholders |
| `docs/google-play-data-safety.md` | Prepared answers for the Data safety form |
| `docs/third-party-sdk-audit.md` | What is inside the build |
