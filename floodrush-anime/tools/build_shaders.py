"""Builds every shader the game ships: tools/shaders/*.gdshader -> shaders/. Run after each change in tools/shaders.
1. Writes the shared light into each shader that asks for it. Godot's own #include made start and shutdown hang when several threads load shaders, so the game ships self-contained files.
2. Makes the same file right on old phones. Without Vulkan the engine falls back to OpenGL, where shaders get screen colours and must give screen colours back, not amounts of light. There, colours are
   decoded where they come in (LN) and encoded where they go out (enc); the engine itself adds up the lights. Everywhere else the macros do nothing.
   LNG(c, grey): textures with a single channel are never decoded by the engine, on any phone, so with grey = 1 they are left as they are."""
import pathlib, re
D = pathlib.Path(__file__).parent; inc = (D / "shaders/toon.gdshaderinc").read_text()
HEAD = """#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
#define OLD_GL
#endif
#ifdef OLD_GL
vec3 dec(vec3 c){ return c*(c*(c*0.305306011+0.682171111)+0.012522878); }
vec4 dec4(vec4 c){ return vec4(dec(c.rgb),c.a); }
vec3 enc(vec3 c){ return max(1.055*pow(max(c,vec3(0.0)),vec3(0.416666667))-0.055,vec3(0.0)); }
#define LN3(c) dec(c)
#define LN4(c) dec4(c)
#define LNG(c,g) mix(dec4(c),c,g)
#else
#define LN3(c) c
#define LN4(c) c
#define LNG(c,g) c
#endif
"""

def close(s, i):
    """index of the bracket that closes the one at i"""
    o = s[i]; c = {"(": ")", "{": "}"}[o]; n = 0
    for j in range(i, len(s)):
        n += (s[j] == o) - (s[j] == c)
        if n == 0: return j
    raise ValueError("unclosed")

def old_gl(s, name):
    if "shader_type spatial" not in s: return s
    m = re.search(r"render_mode [^;]*;", s); mode = m.group(0); head, body = s[:m.end()], s[m.end():]
    decl = {n: t for t, n in re.findall(r"uniform\s+(\w+)\s+(\w+)\s*:\s*source_color", body)}
    keep = []
    def hold(x): keep.append(x.group(0)); return "\0%d\0" % (len(keep) - 1)
    body = re.sub(r"(global )?uniform [^;]*;|//[^\n]*", hold, body)
    for n, t in decl.items():
        if t == "sampler2D":
            i = 0
            while (x := re.compile(r"\btexture(Lod)?\(\s*%s\b" % n).search(body, i)):
                e = close(body, body.index("(", x.start())) + 1
                if body[:x.start()].endswith("LNG("): i = e; continue
                body = body[:x.start()] + "LN4(" + body[x.start():e] + ")" + body[e:]; i = x.start() + 6
        else: body = re.sub(r"(?<![\w.])%s\b(?!\s*\()" % n, "%s(%s)" % ("LN4" if t == "vec4" else "LN3", n), body)
    lit = "unshaded" not in mode
    f = re.search(r"void fragment\(\)\s*\{", body); e = close(body, f.end() - 1)
    if lit: end = "\n#ifdef OLD_GL\n\tEMISSION = enc(EMISSION); ALBEDO = enc(ALBEDO);\n#endif\n"
    elif "blend_add" in mode: end = ""
    else: end = "\n#ifdef OLD_GL\n\tALBEDO = enc(ALBEDO);\n#endif\n"
    body = body[:e] + end + body[e:]
    head += "\n" + HEAD.rstrip()
    return head + re.sub("\0(\\d+)\0", lambda x: keep[int(x.group(1))], body)

for f in sorted((D / "shaders").glob("*.gdshader")):
    s = f.read_text(); own = "#define OWN_LIGHT" in s; t = inc
    a, b = t.index("#ifndef OWN_LIGHT"), t.index("#endif"); t = t[:a] + ("" if own else t[a + 18:b])
    s = s.replace("#define OWN_LIGHT\n", "").replace('#include "res://shaders/toon.gdshaderinc"\n', t); (D.parent / "shaders" / f.name).write_text(old_gl(s, f.name))
