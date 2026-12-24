extends SceneTree
## godot --headless --path . -s tools/import_riders.gd : build/riders/rider<k>.bin (from make_riders.py and make_cars.py; car<k> alike) -> rider<k>.res
func _init() -> void:
	for k: String in ["rider0", "rider1", "rider2", "rider3", "rider4", "rider5", "rider6", "car0", "car1", "car2", "car3", "car4"]:
		var f := FileAccess.open("res://build/riders/%s.bin" % k, FileAccess.READ)
		if f == null: # not sculpted this time
			continue
		var R := RiderMesh.new()
		for i in f.get_32():
			var nm := f.get_buffer(16).get_string_from_ascii()
			var at := Vector3(f.get_float(), f.get_float(), f.get_float())
			var am := ArrayMesh.new()
			var sh := ArrayMesh.new()
			var join := {}
			for s in f.get_32():
				var mat := f.get_buffer(16).get_string_from_ascii()
				var nv := f.get_32()
				var nf := f.get_32()
				var d := f.get_buffer(nv * 44).to_float32_array()
				var ix := f.get_buffer(nf * 12).to_int32_array()
				if not join.has(mat):
					join[mat] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedInt32Array()]
				var J: Array = join[mat]
				var o: int = J[0].size()
				for v in nv:
					var a := v * 11
					J[0].append(Vector3(d[a], d[a + 1], d[a + 2]))
					J[1].append(Vector3(d[a + 3], d[a + 4], d[a + 5]))
					J[2].append(Color(d[a + 6], d[a + 7], d[a + 8], d[a + 9]))
					J[3].append(Vector2(d[a + 10], 0.))
				for t in nf:
					# Godot's front faces run clockwise
					J[4].append_array([o + ix[t * 3], o + ix[t * 3 + 2], o + ix[t * 3 + 1]])
			for mat: String in join:
				var J: Array = join[mat]
				var A := []
				A.resize(Mesh.ARRAY_MAX)
				A[Mesh.ARRAY_VERTEX] = J[0]
				A[Mesh.ARRAY_NORMAL] = J[1]
				A[Mesh.ARRAY_COLOR] = J[2]
				A[Mesh.ARRAY_TEX_UV] = J[3]
				A[Mesh.ARRAY_INDEX] = J[4]
				var m := sh if mat == "shell" else am
				m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
				m.surface_set_name(m.get_surface_count() - 1, mat)
				R.tris[nm + ":" + mat] = J[4].size() / 3
			R.parts[nm] = [at, am, sh if sh.get_surface_count() > 0 else null]
		print(k, " ", R.tris, " ", ResourceSaver.save(R, "res://assets/rider/%s.res" % k, ResourceSaver.FLAG_COMPRESS))
	quit()
