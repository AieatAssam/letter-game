extends RefCounted
## Unit quads: centred for puppets, standing on their bottom edge for scenery.
static var cache := {}
static func grid(nx: int, ny: int, standing := false) -> ArrayMesh:
	var key := [nx, ny, standing]
	if cache.has(key): return cache[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in ny + 1:
		for i in nx + 1:
			var u := float(i) / nx
			var v := float(j) / ny
			st.set_uv(Vector2(u, v)); st.set_normal(Vector3.BACK)
			st.add_vertex(Vector3(u - 0.5, (1.0 - v) if standing else 0.5 - v, 0))
	for j in ny:
		for i in nx:
			var a := j * (nx + 1) + i
			for k in [a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1]: st.add_index(k)
	cache[key] = st.commit()
	return cache[key]
