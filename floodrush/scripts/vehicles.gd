class_name Vehicles
## Cars sculpted by tools/make_cars.py: [detailed mesh, mesh for further away].
static func car(k: int) -> Array:
	var R: RiderMesh = load("res://assets/rider/car%d.res" % k)
	var o := []
	for q in ["hi", "lo"]:
		var m: ArrayMesh = R.parts[q][1]
		for i in m.get_surface_count():
			m.surface_set_material(i, RiderModel.material(m.surface_get_name(i)))
		o.append(m)
	return o
