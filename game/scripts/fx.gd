class_name FX
## Scraps of paper, sparks and little stars.
static var _mesh: ArrayMesh
static func scraps(parent: Node3D, at: Vector3, cols: Array, n := 26, power := 4.0, sz := .11, life := 1.1) -> void:
	var p := CPUParticles3D.new()
	if _mesh == null:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)       # a torn scrap, not a square
		var ring := [Vector2(-.5, -.22), Vector2(-.30, -.46), Vector2(.02, -.34), Vector2(.36, -.48), Vector2(.50, -.08), Vector2(.33, .16), Vector2(.42, .45), Vector2(.04, .36), Vector2(-.28, .50), Vector2(-.38, .12)]
		for i in ring.size():
			for q in [Vector2.ZERO, ring[i], ring[(i + 1) % ring.size()]]: st.set_normal(Vector3.BACK); st.add_vertex(Vector3(q.x, q.y, 0))
		_mesh = st.commit()
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.vertex_color_is_srgb = true
		_mesh.surface_set_material(0, m)
	p.mesh = _mesh; p.one_shot = true; p.amount = n; p.lifetime = life; p.explosiveness = .95
	p.direction = Vector3(0, 1, .3); p.spread = 75; p.initial_velocity_min = power * .4; p.initial_velocity_max = power
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; p.emission_sphere_radius = clampf(power * .09, .15, .7)
	p.gravity = Vector3(0, -6.5, 0); p.damping_min = .6; p.damping_max = 1.6
	p.particle_flag_rotate_y = true; p.angular_velocity_min = -500; p.angular_velocity_max = 500; p.angle_max = 360
	p.scale_amount_min = sz * .35; p.scale_amount_max = sz * 1.3
	var c := Curve.new(); c.add_point(Vector2(0, 1)); c.add_point(Vector2(.7, 1)); c.add_point(Vector2(1, 0)); p.scale_amount_curve = c
	var g := Gradient.new(); g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	g.offsets = range(cols.size()).map(func(i): return float(i) / cols.size()); g.colors = PackedColorArray(cols)
	p.color_initial_ramp = g; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p); p.position = at; p.emitting = true
	parent.get_tree().create_timer(life + .4).timeout.connect(p.queue_free)
const PAPER := [Color("fff6e2"), Color("f3b93f"), Color("d8574a"), Color("3f9a9c"), Color("bfb0e0")]
const GOLDS := [Color("ffe08a"), Color("f3b93f"), Color("fff6e2")]
const STORM := [Color("3a1c55"), Color("7b4aa8"), Color("fff6e2"), Color("241033")]
