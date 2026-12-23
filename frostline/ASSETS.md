# Asset manifest

| Asset | Source | Licence |
|---|---|---|
| `assets/scan/*` (trees, plants, rocks, cliffs, logs, barriers, covered car) | Poly Haven photogrammetry models: boulder_01, coast_rocks_03, coastal_cliff_01, coastal_cliff_02, concrete_road_barrier, concrete_road_barrier_02, covered_car, dead_quiver_trunk, dead_tree_trunk, dead_tree_trunk_02, dry_branches_medium_01, fern_02, fir_sapling_medium, fir_tree_01, grass_medium_01, grass_medium_02, island_tree_01, island_tree_02, jacaranda_tree, moon_rock_01, moon_rock_03, mountainside, namaqualand_boulder_02, namaqualand_boulder_04, namaqualand_boulder_05, namaqualand_cliff_01, namaqualand_cliff_02, nettle_plant, pine_tree_01, quiver_tree_02, rock_face_01, rock_face_02, rock_moss_set_01, rock_moss_set_02, root_cluster_01, searsia_lucida, shrub_03, shrub_04, tree_small_02, tree_stump_01, utility_box_01, wild_rooibos_bush. Reduced and converted by `tools/scan_convert` | CC0 |
| `assets/ground/*` (colour + normal/roughness) | Poly Haven materials: aerial_ground_rock, aerial_rocks_02, aerial_sand, asphalt_02, burned_ground_01, cliff_side, coast_sand_01, concrete_pavement, dark_rock, forest_ground_04, forest_leaves_02, gray_rocks, lichen_rock, mossy_rock, rock_face_03, sand_01, snow_02, snow_03, weathered_planks | CC0 |
| `assets/sky/*` | Poly Haven captured HDR skies: belfast_sunset_puresky, evening_road_01_puresky, industrial_sunset_02_puresky, kloofendal_48d_partly_cloudy_puresky, kloofendal_misty_morning_puresky, kloofendal_overcast_puresky, kloppenheim_06_puresky, mud_road_puresky, qwantani_dusk_2_puresky, qwantani_moonrise_puresky, qwantani_night_puresky, qwantani_sunset_puresky, table_mountain_1_puresky, table_mountain_2_puresky, wasteland_clouds_puresky | CC0 |
| `assets/facade/*` | ambientCG: Facade001, Facade002, Facade005, Facade006, Facade009, Facade012, Facade015, Facade018A, Facade019A, Facade020A, Facade020B, Facade022 | CC0 |
| `assets/far/*`, `far_*_n.jpg`, `water_n.jpg` | Eroded height fields and waves computed by `tools/scan_convert/far.py` | Original to this project |
| `assets/fonts/chakra-petch-*` | Chakra Petch | SIL OFL 1.1 (`assets/fonts/LICENSE`) |
| `assets/audio/*` | Synthesised by `tools/make_audio.py` | Original to this project |
| Creatures, riders, boards, buildings, vehicles, arches, crystals, structures | Generated in code by `scripts/` (`mesh_kit.gd` and the model scripts) | Original to this project |
| `assets/icon*.png`, `assets/splash.png` | Composed from renders of the in-game models | Original to this project |

## Status of the 3D models

The creatures are skinned, animated meshes modelled in code, with procedural scale, fur and skin shading. They are not sculpted or motion-captured by an artist, and carry no hand-painted textures. To replace one, swap the mesh and rig built in its script; the event director only talks to the creature's pose functions.

The environment uses real scanned geometry, but reduced for phones: leaves and needles are clusters baked from the full scans onto folded cards, and each model has a near and a far version.
