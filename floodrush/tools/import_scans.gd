extends SceneTree
## godot --headless --path . -s res://tools/import_scans.gd -- <folder with *.bin> res://assets/prop
## Turns the converted scan geometry into compressed ArrayMesh resources (surface name = material key).
func _v3(b: PackedByteArray) -> PackedVector3Array:
	var f := b.to_float32_array()
	var o := PackedVector3Array()
	for i in f.size() / 3:
		o.append(Vector3(f[i * 3], f[i * 3 + 1], f[i * 3 + 2]))
	return o

func _init() -> void:
	var dir := OS.get_cmdline_user_args()[0]
	var n := 0
	for f in DirAccess.get_files_at(dir):
		if not f.ends_with(".bin"):
			continue
		var h := FileAccess.open(dir + "/" + f, FileAccess.READ)
		var m := ArrayMesh.new()
		for s in h.get_32():
			var nv := h.get_32()
			var ni := h.get_32()
			var P := _v3(h.get_buffer(nv * 12))
			var N := _v3(h.get_buffer(nv * 12))
			var uf := h.get_buffer(nv * 8).to_float32_array()
			var U := PackedVector2Array()
			for i in nv:
				U.append(Vector2(uf[i * 2], uf[i * 2 + 1]))
			var cf := h.get_buffer(nv * 16).to_float32_array()
			var C := PackedColorArray()
			for i in nv:
				C.append(Color(cf[i * 4], cf[i * 4 + 1], cf[i * 4 + 2], cf[i * 4 + 3]))
			var I = h.get_buffer(ni * 4).to_int32_array()
			var A := []
			A.resize(Mesh.ARRAY_MAX)
			A[Mesh.ARRAY_VERTEX] = P
			A[Mesh.ARRAY_NORMAL] = N
			A[Mesh.ARRAY_TEX_UV] = U
			A[Mesh.ARRAY_COLOR] = C
			A[Mesh.ARRAY_INDEX] = I
			var st := SurfaceTool.new()
			st.create_from_arrays(A)
			st.generate_tangents()
			st.optimize_indices_for_cache()
			st.commit(m, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		ResourceSaver.save(m, "%s/%s.res" % [OS.get_cmdline_user_args()[1], f.trim_suffix(".bin")], ResourceSaver.FLAG_COMPRESS)
		n += 1
	print("meshes ", n)
	quit()
