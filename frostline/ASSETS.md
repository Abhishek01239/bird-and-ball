# Asset manifest

| Asset | Source | Licence |
|---|---|---|
| `assets/tex/snow, rock, forest, moss, sand, sandstone, asphalt, concrete, beach, bark, dirt, planks` (colour + normal) | Poly Haven: snow_02, rock_face_03, forest_leaves_02, mossy_rock, aerial_sand, large_sandstone_blocks, asphalt_02, concrete_wall_006, coast_sand_01, bark_brown_02, brown_mud_leaves_01, weathered_planks (resized by `tools/fetch_textures.py`) | CC0 |
| `assets/fonts/chakra-petch-*` | Chakra Petch | SIL OFL 1.1 (`assets/fonts/LICENSE`) |
| `assets/audio/*` | Synthesised by `tools/make_audio.py` | Original to this project |
| Creatures, riders, boards, buildings, trees, props | Generated in code by `scripts/` (`mesh_kit.gd` and the model scripts) | Original to this project |
| `assets/icon*.png`, `assets/splash.png` | Composed from renders of the in-game models | Original to this project |

## Status of the 3D models

The creatures are skinned, animated meshes modelled in code, with procedural scale, fur and skin shading. They are not sculpted or motion-captured by an artist, and carry no hand-painted textures. To replace one, swap the mesh and rig built in its script; the event director only talks to the creature's pose functions.
