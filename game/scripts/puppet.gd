class_name Puppet extends Node3D
## A cut-out character. Joints are solved in 3D; every part is a card stretched between two joints and
## turned about that bone to face the reader, so limbs foreshorten properly from any camera.

const SHADER := preload("res://shaders/puppet.gdshader")
const QUAD := preload("res://scripts/quads.gd")
var parts := {}          # name -> {mi, size, a, b, m}
var world := "paper"
var kind := ""
var view := Vector3(0, 0.34, 1).normalized()   # direction from puppet to camera, in local space
var t := 0.0

func add_part(n: String, a: Vector2, b: Vector2, m: float, opts := {}) -> void:
	var mi := MeshInstance3D.new()
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mi.mesh = QUAD.grid(14, 10) if opts.has("cloth") else QUAD.grid(1, 1)
	mi.material_override = mat
	mi.extra_cull_margin = 3.0
	for k in opts: mat.set_shader_parameter(k, opts[k])
	add_child(mi)
	parts[n] = {mi = mi, mat = mat, a = a, b = b, m = m, size = Vector2.ONE, file = n}

func skin(w: String, files := {}) -> void:
	world = w
	for n in parts:
		var f: String = files.get(n, n)
		var p := "res://assets/%s/%s/%s.png" % [w, kind, f]
		if not ResourceLoader.exists(p): p = "res://assets/paper/%s/%s.png" % [kind, f]
		if not ResourceLoader.exists(p):
			parts[n].mi.visible = false
			continue
		var tx: Texture2D = load(p)
		parts[n].mat.set_shader_parameter("tex", tx)
		parts[n].size = tx.get_size()

## Stretch part n from joint A to joint B. wide scales its width, bias lifts it towards the camera (metres).
func bone(n: String, A: Vector3, B: Vector3, bias := 0.0, wide := 1.0) -> void:
	var p: Dictionary = parts[n]
	var s: Vector2 = p.size
	var pa: Vector2 = p.a * s
	var pb: Vector2 = p.b * s
	var ax := pb - pa
	var L := ax.length()
	var v := ax / L
	var u := Vector2(v.y, -v.x)            # px-space right of the bone when it points down
	var d := B - A
	var V := d / L
	var U := d.normalized().cross(view)
	if U.length() < 0.05: U = Vector3.RIGHT
	U = U.normalized() * p.m * wide
	# screen: right = +x. d points down (-y), view +z : down x view = -x, so flip
	U = -U
	var ox := s * 0.5 - pa
	var o := A + U * ox.dot(u) + V * ox.dot(v) + view * bias
	var cx := (U * u.x + V * v.x) * s.x
	var cy := -(U * u.y + V * v.y) * s.y
	p.mi.transform = Transform3D(Basis(cx, cy, view * 0.01), o)

## Face-on card with its joint at A, turned by ang in the picture plane.
func card(n: String, A: Vector3, ang := 0.0, bias := 0.0, sc := Vector2.ONE) -> void:
	var p: Dictionary = parts[n]
	var s: Vector2 = p.size
	var pa: Vector2 = p.a * s
	var up := (Vector3.UP - view * view.dot(Vector3.UP)).normalized()
	var rt := up.cross(view)
	var X: Vector3 = (rt * cos(ang) + up * sin(ang)) * p.m * sc.x
	var Y: Vector3 = (up * cos(ang) - rt * sin(ang)) * p.m * sc.y
	var ox := s * 0.5 - pa
	p.mi.transform = Transform3D(Basis(X * s.x, Y * s.y, view * 0.01), A + X * ox.x - Y * ox.y + view * bias)

## Hide a part whatever its texture (used for hats that are not worn).
func show_part(n: String, on: bool) -> void:
	parts[n].mi.visible = on

func setp(n: String, k: String, v) -> void:
	parts[n].mat.set_shader_parameter(k, v)

func flash(v: float) -> void:
	for n in parts: parts[n].mi.set_instance_shader_parameter("flash", v)
