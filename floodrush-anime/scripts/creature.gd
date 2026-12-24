class_name Creature extends Node3D
## Base for every skinned model: bone creation, smooth skin binding, pose blending.
var sk := Skeleton3D.new()
var mat: ShaderMaterial
var mi := MeshInstance3D.new()
var ids := {}
var rest := {}
var tgt := {}
var cur := {}
var t := 0.0
var species := ""
var blend := 9.0

static var cache := {}
static var lock := Mutex.new()

func _init() -> void:
	add_child(sk)
	t = randf() * 10.

## Builds every species once so that no encounter has to generate geometry mid-run (runs on a worker thread).
static var turn_ := Mutex.new() ## one creature is built at a time, whichever thread asks

static func make(k: String) -> Creature:
	turn_.lock()
	var q: Creature
	if Beast.KINDS.has(k):
		q = Beast.new().build(k)
	elif Serpent.KINDS.has(k) or k == "leviathan":
		q = Serpent.new().build(k)
	elif Drifter.KINDS.has(k):
		q = Drifter.new().build(k)
	else:
		q = Dragon.new().build(k)
	turn_.unlock()
	return q

static func prebuild() -> void:
	for k: String in Dragon.KINDS.keys() + ["tyrant"] + Beast.KINDS.keys() + Serpent.KINDS.keys() + ["leviathan"] + Drifter.KINDS.keys():
		make(k).free()

func bone(n: String, par: String, p: Vector3) -> int:
	var i := sk.add_bone(n)
	ids[n] = i
	rest[n] = p
	if par != "":
		sk.set_bone_parent(i, ids[par])
		sk.set_bone_rest(i, Transform3D(Basis.IDENTITY, p - rest[par]))
	else:
		sk.set_bone_rest(i, Transform3D(Basis.IDENTITY, p))
	return i

func new_mb() -> MB:
	var b := MB.new()
	b.skinned = true
	lock.lock()
	b.dry = species != "rider" and cache.has(species)
	lock.unlock()
	return b

func finish(b: MB, params := {}) -> void:
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/creature.gdshader")
	for k in [["scales", "scales_n"], ["fur", "fur_n"], ["foam_t", "foam"]]:
		mat.set_shader_parameter(k[0], load("res://assets/tex/%s.jpg" % k[1]))
	for k in params:
		mat.set_shader_parameter(k, params[k])
	if b.dry:
		lock.lock()
		mi.mesh = cache[species]
		lock.unlock()
		mi.material_override = mat
	else:
		mi.mesh = b.commit(ArrayMesh.new(), mat)
		if species != "rider":
			lock.lock()
			cache[species] = mi.mesh
			lock.unlock()
	sk.add_child(mi)
	sk.reset_bone_poses()
	mi.skin = sk.create_skin_from_rest_transforms()
	mi.skeleton = NodePath("..")
	mi.extra_cull_margin = 60.

func param(k: String, v: Variant) -> void:
	mat.set_shader_parameter(k, v)

## intervals: [[z_from, z_to, bone name], ...] sorted; returns [bone, neighbour, weight]
func chain(z: float, iv: Array) -> Array:
	for i in iv.size():
		var a: Array = iv[i]
		if z <= a[1] or i == iv.size() - 1:
			var L: float = a[1] - a[0]
			var q := clampf((z - a[0]) / L, 0, 1)
			if q < .4 and i > 0:
				return [ids[a[2]], ids[iv[i - 1][2]], .5 * (1. - q / .4)]
			if q > .6 and i < iv.size() - 1:
				return [ids[a[2]], ids[iv[i + 1][2]], .5 * (q - .6) / .4]
			return [ids[a[2]], 0, 0.]
	return [0, 0, 0.]

func limb(b: MB, pts: Array, radii: Array, cols: Array, bones: Array, seg := 8, flat := 1.) -> void:
	var rings := []
	for i in pts.size():
		var d: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var r := d.cross(Vector3.UP if absf(d.y) < .9 else Vector3.BACK).normalized()
		var u := r.cross(d).normalized()
		var bn: Array = bones[i]
		rings.append({p = pts[i], r = r, u = u, x = radii[i], y = radii[i] * flat, c = cols[i] if cols.size() > 1 else cols[0], b0 = ids[bn[0]], b1 = ids[bn[1]] if bn.size() > 1 else 0, w = .5 if bn.size() > 1 else 0.})
	b.loft(rings, seg, true, 1.5, 2.)

func cone(b: MB, a: Vector3, m: Vector3, e: Vector3, r: float, col: Color, bn: String, col2 = null, seg := 6) -> void:
	b.bind(ids[bn])
	b.tube([a, a.lerp(m, .5) + (m - a.lerp(e, .5)) * .3, m, e], [r, r * .85, r * .6, .005], col, seg, col2)

func pose(n: String, e: Vector3) -> void:
	tgt[n] = e

func apply(dt: float) -> void:
	var k := 1. - exp(-blend * dt)
	for n in tgt:
		var c: Vector3 = cur.get(n, tgt[n])
		c = c.lerp(tgt[n], k)
		cur[n] = c
		sk.set_bone_pose_rotation(ids[n], Quaternion.from_euler(c))

func snap(n: String, e: Vector3) -> void:
	cur[n] = e
	tgt[n] = e
	sk.set_bone_pose_rotation(ids[n], Quaternion.from_euler(e))

func bone_pos(n: String, off := Vector3.ZERO) -> Vector3:
	return sk.global_transform * (sk.get_bone_global_pose(ids[n]) * off)

## rough solid shape for sight checks: capsules [from, to, radius]
func shape() -> Array:
	var out := []
	var k := scale.x
	var prev := Vector3.INF
	for n in ["head", "n2", "n1", "chest", "hip", "t0", "t2"]:
		if ids.has(n):
			var p := bone_pos(n)
			if prev != Vector3.INF:
				out.append([prev, p, (.75 if n == "hip" else .35) * k * (get("info").get("body", 1.) if get("info") else 1.)])
			prev = p
	for s in ["L", "R"]:
		for l in ["f", "h"]:
			if ids.has(l + "1" + s):
				for i in 2:
					out.append([bone_pos("%s%d%s" % [l, i + 1, s]), bone_pos("%s%d%s" % [l, i + 2, s]), .22 * k])
	return out

## does the line a-b pass through it?
func hides(a: Vector3, b: Vector3, S: Array) -> bool:
	for q in S:
		if q.size() == 3 and q[2] is float:
			var r := Geometry3D.get_closest_points_between_segments(a, b, q[0], q[1])
			if r[0].distance_to(r[1]) < q[2]:
				return true
		elif Geometry3D.segment_intersects_triangle(a, b, q[0], q[1], q[2]) != null:
			return true
	return false
