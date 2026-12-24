# Anime version: visual transformation plan

Separate game in its own folder and with its own app id. The realistic game in `../floodrush` is not touched.
All looks here are original. No characters, places, logos, music or patterns of any existing series are used.

## What was found
- Godot 4.7.2, Mobile renderer (Vulkan, falls back to OpenGL), portrait, Android API 24 to 36. No normal buffer, depth can be read.
- Everything is lit by one sun, one sky picture and shared materials (`scripts/mats.gd`, 21 shaders), so the look can change in one place.
- Worlds are built from code in worker threads, in sections with near and far models. Physics reads the same data and stays as it is.

## What cannot stay
| Now | Anime version |
|---|---|
| Photographed surfaces with bumps and roughness | hand-painted looking surfaces, few tones (`tools/paint_textures.py`, `tools/paint_japan.py`) |
| Photographed skies | painted skies with towering clouds (`tools/paint_sky.py`) |
| Physically based light, film curve | two-tone light with coloured shadows, rim light, no curve so colours stay as painted (`shaders/toon.gdshaderinc`) |
| Real-looking water | layered blue and turquoise tones, flowing light bands, foam lines, glints |
| Furry animals | modelled anime riders with painted, moving faces; hair and scarf that swing |
| British terraces and chimneys | flooded Japanese town: tiled roofs, timber fronts, shops, lanterns, shrine gates, pagoda, cherry trees |

## Order
1. Light, materials, water, sky.
2. Rider with all animations.
3. The flooded Japanese city, complete, with effects and camera. **Shown for approval.**
4. Then the other worlds: river forest, snow, canyon, tropics, crystal world, volcano, storm, tunnels; the other riders; creatures; icon and store pictures.

## Quality levels
- Low: two-tone light, no shadows from the sun, fewer particles, no ink lines on scenery.
- Medium: adds shadows, soft bloom, ink on rider, cars and creatures.
- High: adds fine ink lines on scenery, mirror images in the water, speed blur.
