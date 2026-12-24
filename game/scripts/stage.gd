class_name Stage extends Node3D
## The pop-up book: camera, sun, paper ground, and scenery cards that fold up out of the page as you run.
const QUAD := preload("res://scripts/quads.gd")
const CARD := preload("res://shaders/card.gdshader")
const GROUND := preload("res://shaders/ground.gdshader")
const WATER := preload("res://shaders/water.gdshader")
const BLOB := preload("res://shaders/blob.gdshader")
const BACK := preload("res://shaders/back.gdshader")
const TEAR := preload("res://shaders/tear.gdshader")
const AHEAD := 92.0
const BEHIND := 9.0
var world := "paper"
var cfg := {}
var cam := Camera3D.new()
var sun := DirectionalLight3D.new()
var root := Node3D.new()      # everything that travels
var back: MeshInstance3D
var travel := 0.0
var mats := {}
var items: Array = []         # [z_world, node]
var next := {near = 0.0, mid = 0.0, far = 0.0, hills = 0.0, water = 0.0}
var rng := RandomNumberGenerator.new()
var cam_shake := 0.0
var cam_x := 0.0
var cam_home := Vector3.ZERO
var time := 0.0
var arena := false            # boss page: painted stage set instead of scenery
var stolen := {}              # category -> true while Rift holds that word
var level_c := 1.0
var blob_mat := ShaderMaterial.new()
var tear_mat := ShaderMaterial.new()
var plane: PlaneMesh
var low := -1.0               # boss layout: where the hero's feet sit on screen (ndc), set by resize

func setup(w: String, sd := 7, is_arena := false) -> void:
	world = w; cfg = Data.w(w); rng.seed = sd; arena = is_arena
	blob_mat.shader = BLOB; tear_mat.shader = TEAR
	blob_mat.render_priority = 1; tear_mat.render_priority = 2
	plane = PlaneMesh.new(); plane.size = Vector2.ONE; plane.subdivide_depth = 3
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = cfg.fog
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy = 0.0
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	add_child(cam); cam.current = true; cam.near = 0.3; cam.far = 260
	sun.shadow_enabled = true
	sun.rotation = Vector3(deg_to_rad(-48), deg_to_rad(180 - 24), 0)
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 32
	sun.shadow_blur = 1.3; sun.shadow_bias = 0.0; sun.shadow_normal_bias = 0.0
	add_child(sun)
	RenderingServer.global_shader_parameter_set("fog_col", cfg.fog)
	RenderingServer.global_shader_parameter_set("bend", cfg.curve); RenderingServer.global_shader_parameter_set("page", cfg.get("page", Color(.985, .962, .918))); RenderingServer.global_shader_parameter_set("dusk", cfg.get("dusk", 0.0)); RenderingServer.global_shader_parameter_set("lead", cfg.get("lead", Color(.33, .29, .36)))
	RenderingServer.global_shader_parameter_set("rob_g", cfg.get("rob_g", 1.0))
	if not arena: _ground("side", cfg.side_tile, 0.0, 60.0, -0.02, 0)
	_ground("path", cfg.path_tile, cfg.half, 5.0, 0.0, 1.45)
	add_child(root)
	_backdrop()
	resize()
	set_colour(1.0)
	_fill()

func set_colour(v: float) -> void:
	level_c = v
	RenderingServer.global_shader_parameter_set("colour_a", v)
	RenderingServer.global_shader_parameter_set("colour_b", v)
	RenderingServer.global_shader_parameter_set("colour_wave", 1000.0)
## A ring of colour (or of blank page) rolls out from the hero.
## Paint coming back floods in richer than life, then settles.
func wave_to(v: float, secs := 2.2) -> void:
	var rich := v > level_c + .01 and v > .5; var from := level_c; level_c = v
	var peak := v + (.22 if rich else 0.0)
	RenderingServer.global_shader_parameter_set("colour_a", from)
	RenderingServer.global_shader_parameter_set("colour_b", peak)
	if _wt: _wt.kill()
	_wt = create_tween()
	_wt.tween_method(func(r: float): RenderingServer.global_shader_parameter_set("colour_wave", r), 0.0, 105.0, secs).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_wt.tween_callback(func(): set_colour(peak))
	if rich: _wt.tween_method(set_colour, peak, v, 1.6).set_trans(Tween.TRANS_SINE)
	_wt.tween_callback(func(): set_colour(v))
var _wt: Tween
func steal(cat: String) -> void:
	stolen[cat] = true
	for it in items:
		if it.size() > 2 and it[2] == cat and is_instance_valid(it[1]):
			var n: Node3D = it[1]
			var tw := create_tween()
			tw.tween_interval(maxf(0.0, it[0] - travel) * .012)
			tw.tween_property(n, "scale:y", 0.001, .45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			tw.tween_callback(n.hide)
func restore(cat: String) -> void:
	stolen.erase(cat)
	for it in items:
		if it.size() > 2 and it[2] == cat and is_instance_valid(it[1]) and not it[1].visible:
			var n: Node3D = it[1]
			n.show()
			var h: float = it[3]
			var tw := create_tween()
			tw.tween_interval(.15 + maxf(0.0, it[0] - travel) * .022)
			tw.tween_property(n, "scale:y", h, .7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

## Soft contact shadow lying on the page.
func blob(w: float, d: float, k := .34) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = plane; mi.material_override = blob_mat
	mi.scale = Vector3(w, 1, d); mi.extra_cull_margin = 20
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_instance_shader_parameter("strength", k)
	return mi
func tear(w: float, d: float, sd: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = plane; mi.material_override = tear_mat
	mi.scale = Vector3(w, 1, d); mi.extra_cull_margin = 20; mi.position.y = .012
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_instance_shader_parameter("seed", sd)
	return mi

func _ground(tex: String, tile: float, half: float, w: float, y: float, lanes: float) -> void:
	var m := ShaderMaterial.new(); m.shader = GROUND
	m.set_shader_parameter("tex", Data.tex(world, tex)); m.set_shader_parameter("tile", tile)
	m.set_shader_parameter("half_width", half); m.set_shader_parameter("lanes", lanes)
	m.set_shader_parameter("shadow_col", cfg.shadow); m.set_shader_parameter("sun_dir", -sun.basis.z)
	m.set_shader_parameter("gain", cfg.get(tex + "_gain", Vector3.ONE)); m.set_shader_parameter("mist", 0.0 if arena else .85)
	_haze(m)
	var pm := PlaneMesh.new(); pm.size = Vector2(w * 2, 130); pm.subdivide_depth = 90; pm.subdivide_width = 6
	var mi := MeshInstance3D.new(); mi.mesh = pm; mi.material_override = m
	mi.position = Vector3(0, y, -52); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 60
	add_child(mi)

## The colour of the painted distance just above the horizon, at the left, the middle and the right.
func _haze(m: ShaderMaterial) -> void:
	var im := Data.tex(world, cfg.get("arena_tex", "arena") if arena else "backdrop").get_image()
	if im.is_compressed(): im.decompress()
	var v: float = 1.0 - (cfg.get("arena_h", .63) if arena else cfg.horizon) - .035
	var i := 0
	for n in ["hz_l", "hz_m", "hz_r"]:
		var c := Color(0, 0, 0)
		for a in 12:
			for b in 5: c += im.get_pixel(int((.12 + .27 * i + .02 * a) * (im.get_width() - 1)), int(clampf(v - .02 + .01 * b, 0, 1) * (im.get_height() - 1))) / 60.0
		c.a = 1; m.set_shader_parameter(n, c); i += 1

func mat(tex: String, sway := 0.0, opts := {}) -> ShaderMaterial:
	var k := [tex, sway, opts]
	if mats.has(k): return mats[k]
	var m := ShaderMaterial.new(); m.shader = CARD
	m.set_shader_parameter("tex", Data.tex(world, tex)); m.set_shader_parameter("sway", sway); m.set_shader_parameter("foot", 14.0 / Data.tex(world, tex).get_height())
	for o in opts: m.set_shader_parameter(o, opts[o])
	mats[k] = m
	return m

## A standing card of the given height in metres.
func card(tex: String, h: float, sway := 0.0, opts := {}) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = QUAD.grid(1, 4 if sway > 0 else 1, true)
	mi.material_override = mat(tex, sway, opts)
	var s := Data.tex(world, tex).get_size()
	mi.scale = Vector3(h * s.x / s.y, h, 1)
	mi.extra_cull_margin = 30
	return mi

## Two posts at the edges of the path with a line between them, for things that hang.
func washing_line(z: float, h: float) -> void:
	for sd in [-1.0, 1.0]:
		var p := card("post", h + .32, 0.0, {rob_amt = .5}); p.rotation.z = sd * .03; put(p, sd * 2.72, z)
		put(blob(.7, .4), sd * 2.72, z - .05, .014)
	var l := card("line", .085, 0.0, {rob_amt = .5, foot = .5, melt = 1.0}); l.scale.x = 5.6; put(l, 0, z, h)
func _backdrop() -> void:
	back = MeshInstance3D.new(); back.mesh = QUAD.grid(1, 1)
	var m := ShaderMaterial.new(); m.shader = BACK
	m.set_shader_parameter("tex", Data.tex(world, cfg.get("arena_tex", "arena") if arena else "backdrop"))
	back.material_override = m
	back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cam.add_child(back)
	if arena: return
	var mist := MeshInstance3D.new(); mist.mesh = QUAD.grid(1, 1, true); var mm := ShaderMaterial.new(); mm.shader = preload("res://shaders/mist.gdshader"); mm.render_priority = 3
	_haze(mm); mist.material_override = mm
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mist.position = Vector3(0, -2.6, -43); mist.scale = Vector3(90, 3.4, 1); add_child(mist)

func resize() -> void:
	var s := get_viewport().get_visible_rect().size
	var asp := s.x / s.y
	var tall := clampf((1.35 - asp) / 0.9, 0.0, 1.0)      # 0 landscape, 1 phone portrait
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.fov = lerpf(44, 56, tall)
	var D := 200.0
	var ht := tan(deg_to_rad(cam.fov * .5))
	var hv := 2.0 * D * ht
	if arena:
		low = lerpf(-.36, -.20, tall)
		cam_home = Vector3(0, lerpf(1.95, 2.8, tall), lerpf(7.4, 7.6, tall))
		cam.position = cam_home
		cam.rotation = Vector3(atan(-low * ht) - atan(cam.position.y / cam.position.z), 0, 0)
	else:
		cam_home = Vector3(0, lerpf(2.75, 3.75, tall), lerpf(5.6, 6.3, tall))
		cam.position = cam_home + Vector3(cam_x, 0, 0)
		cam.rotation = Vector3(deg_to_rad(lerpf(-9.0, -12.0, tall)), 0, 0)
	var t := Data.tex(world, cfg.get("arena_tex", "arena") if arena else "backdrop").get_size()
	var bw := maxf(hv * asp * 1.06, hv * 1.0)
	var bh := bw * t.y / t.x
	if arena:
		# the painting's waterline sits just behind the boss's feet, and always covers the screen
		var hz: float = cfg.get("arena_h", .63)
		var line := D * tan(-cam.rotation.x - atan((cam.position.y + .1) / (cam.position.z + 13.0)))
		var top := hv * .53 - line
		var bot := hv * .53 + line
		bh = maxf(maxf(top / hz, bot / (1.0 - hz)), bw * t.y / t.x); bw = bh * t.x / t.y
		back.scale = Vector3(bw, bh, 1)
		back.position = Vector3(0, line - bh * (.5 - hz), -D)
		return
	if bh < hv * .9: bh = hv * .9; bw = bh * t.x / t.y
	back.scale = Vector3(bw, bh, 1)
	# line the painting's horizon up with the edge of the page we run on
	var hy := D * tan(-cam.rotation.x) - D * 0.115
	back.position = Vector3(0, hy + bh * (0.5 - cfg.horizon), -D)

func _pick(a: Array) -> Array: return a[rng.randi() % a.size()]

func put(n: Node3D, x: float, z: float, y := 0.0, cat := "") -> void:
	n.position = Vector3(x, y, -z); root.add_child(n)
	if cat == "": items.append([z, n]); return
	items.append([z, n, cat, n.scale.y])
	if stolen.has(cat): n.scale.y = .001; n.hide()
func shadowed(n: Node3D, x: float, z: float, w: float, cat := "") -> void:
	put(n, x, z, 0.0, cat)
	put(blob(w, w * .42), x, z - .05, .014, cat)
func cat_of(n: String) -> String:
	if n in ["rocks", "bush", "p5", "p6"] and world != "rift" or n == "p7" and world == "rift": return ""
	return "trees" if n.begins_with("tree") else ("hills" if n.begins_with("cliff") or n.begins_with("hill") else "flowers")

func river(z: float, sd: float) -> bool:
	return sin(z * .021 + sd * 2.0) > -0.15 and sd < 0

func _fill() -> void:
	if arena: return
	var far := travel + AHEAD
	while next.near < far:
		for sd in [-1.0, 1.0]:
			var e := _pick(cfg.near)
			var n := card(e[0], e[1] * rng.randf_range(.8, 1.2), e[2])
			if rng.randf() < .5 and not (world == "rift" and e[0] in ["p4", "p5", "p6"]): n.scale.x *= -1
			shadowed(n, sd * rng.randf_range(3.15, 4.3), next.near + rng.randf_range(-.5, .5), absf(n.scale.x) * 1.15, cat_of(e[0]))
		next.near += rng.randf_range(1.3, 2.3)
	while next.mid < far:
		for sd in [-1.0, 1.0]:
			if river(next.mid, sd): continue
			var e := _pick(cfg.mid)
			var n := card(e[0], e[1] * rng.randf_range(.85, 1.15), e[2])
			if rng.randf() < .5 and not (world == "rift" and e[0] in ["p4", "p5", "p6"]): n.scale.x *= -1
			shadowed(n, sd * rng.randf_range(5.4, 8.4), next.mid + rng.randf_range(-1, 1), absf(n.scale.x) * .8, cat_of(e[0]))
		next.mid += rng.randf_range(3.5, 5.5)
	while next.far < far:
		for sd in [-1.0, 1.0]:
			var e := _pick(cfg.far)
			var n := card(e[0], e[1] * rng.randf_range(.85, 1.15), e[2])
			if rng.randf() < .5 and not (world == "rift" and e[0] in ["p4", "p5", "p6"]): n.scale.x *= -1
			put(n, sd * rng.randf_range(14.0, 22.0), next.far + rng.randf_range(-2, 2), 0.0, cat_of(e[0]))
		next.far += rng.randf_range(6.0, 9.0)
	while next.hills < far:
		for sd in [-1.0, 1.0]:
			var e := _pick(cfg.hills)
			var n := card(e[0], e[1] * rng.randf_range(.8, 1.2), 0)
			put(n, sd * rng.randf_range(30, 40), next.hills, -.3, "hills")
		next.hills += 13.0
	while next.water < far:
		if river(next.water, -1.0):
			var i := int(next.water / 1.7)
			var m := ShaderMaterial.new(); m.shader = WATER
			var ws: Array = cfg.waves
			var key := "w%d" % (i % ws.size())
			if not mats.has(key):
				m.set_shader_parameter("tex", Data.tex(world, ws[i % ws.size()])); mats[key] = m
			var mi := MeshInstance3D.new(); mi.mesh = QUAD.grid(6, 1, true)
			mi.material_override = mats[key]
			mi.scale = Vector3(8.6, 1.28 + .013 * (i % 17), 1); mi.extra_cull_margin = 30
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			put(mi, -9.6 + sin(i * .3) * .5, next.water, -.45, "water")
			if i % 3 == 0:
				var e := _pick(cfg.shore)
				put(card(e[0], e[1], e[2]), -5.3 + rng.randf_range(-.3, .2), next.water, 0.0, "flowers")
		next.water += 1.7

func advance(dt: float, dz: float) -> void:
	time += dt
	travel += dz
	root.position.z = travel
	RenderingServer.global_shader_parameter_set("travel", travel)
	RenderingServer.global_shader_parameter_set("gtime", time)
	while items.size() and items[0][0] < travel - BEHIND:
		items[0][1].queue_free(); items.pop_front()
	var n0 := items.size()
	_fill()
	if items.size() != n0: items.sort_custom(func(a, b): return a[0] < b[0])
	cam_shake = maxf(0.0, cam_shake - dt * 2.5)
	cam.position = cam_home + Vector3(cam_x + sin(time * 61.0) * .09 * cam_shake, 0, 0)
	cam.v_offset = cos(time * 53.0) * .07 * cam_shake
