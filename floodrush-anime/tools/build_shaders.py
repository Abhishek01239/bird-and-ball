"""Writes the shared light into every shader that asks for it: tools/shaders/*.gdshader -> shaders/.
Godot's own #include made start and shutdown hang when several threads load shaders, so the game ships self-contained files. Run after each change in tools/shaders."""
import pathlib
D = pathlib.Path(__file__).parent; inc = (D / "shaders/toon.gdshaderinc").read_text()
for f in sorted((D / "shaders").glob("*.gdshader")):
    s = f.read_text(); own = "#define OWN_LIGHT" in s; t = inc
    a, b = t.index("#ifndef OWN_LIGHT"), t.index("#endif"); t = t[:a] + ("" if own else t[a + 18:b])
    s = s.replace("#define OWN_LIGHT\n", "").replace('#include "res://shaders/toon.gdshaderinc"\n', t); (D.parent / "shaders" / f.name).write_text(s)
