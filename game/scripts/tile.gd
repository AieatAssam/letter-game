class_name Tile extends Control
## A paper letter tile. Can be covered in ink, stitched shut or torn away by the boss.
var ch := "a"
var node := Control.new()
var face: TextureRect
var lab: Label
var pips: Label
var home := Vector2.ZERO
var s := 150.0
var slot := -1          # place in the word, -1 when it is on the rack
var ink := 0.0
var sewn := false
var gone := false
var held := false
var blot: ColorRect
var over: Control
var seed_ := randf() * 100.0
static var ink_shader: Shader
func setup(c: String, size_: float) -> void:
	ch = c; s = size_; size = Vector2(s, s); mouse_filter = MOUSE_FILTER_IGNORE
	add_child(node); node.size = size; node.pivot_offset = size * .5; node.mouse_filter = MOUSE_FILTER_IGNORE
	face = UI.pic(UI.tx("tile"), size); node.add_child(face)
	lab = UI.label(c.to_upper(), int(s * .60), UI.INK, UI.bold()); lab.size.x = s; UI.mid(lab, s * .485); node.add_child(lab)
	var v: int = Words.VAL.get(c, 1)
	pips = UI.label("" if v < 3 else ("•" if v < 5 else ("••" if v < 8 else "•••")), int(s * .24), UI.CORAL, UI.bold()); pips.size = Vector2(s * .9, s * .30); pips.position = Vector2(s * .05, s * .64); node.add_child(pips)
	over = Control.new(); over.size = size; over.mouse_filter = MOUSE_FILTER_IGNORE; node.add_child(over); over.draw.connect(_draw_over)
func usable() -> bool: return ink < .25 and not sewn and not gone
func look(kind: String) -> void: face.texture = UI.tx(kind)
func set_ink(v: float) -> void:
	ink = v
	if blot == null and v > 0:
		blot = ColorRect.new(); blot.size = size * 1.24; blot.position = -size * .12; blot.mouse_filter = MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new(); m.shader = preload("res://shaders/inkblot.gdshader"); m.set_shader_parameter("seed", seed_); blot.material = m; node.add_child(blot)
	if blot: blot.material.set_shader_parameter("amt", v); blot.visible = v > .02
func set_sewn(v: bool) -> void: sewn = v; over.queue_redraw(); lab.modulate.a = .55 if v else 1.0
func set_gone(v: bool) -> void:
	gone = v
	var t := create_tween().set_parallel()
	t.tween_property(node, "scale", Vector2(.01, .01) if v else Vector2.ONE, .35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN if v else Tween.EASE_OUT)
	t.tween_property(node, "rotation", 2.2 if v else 0.0, .35)
func _draw_over() -> void:
	if not sewn: return
	for k in 2:
		var a := Vector2(s * .16, s * (.24 if k == 0 else .72)); var b := Vector2(s * .84, s * (.72 if k == 0 else .24))
		for i in 6:
			var p := a.lerp(b, (i + .15) / 6.0); var q := a.lerp(b, (i + .75) / 6.0)
			over.draw_line(p + Vector2(1, 3), q + Vector2(1, 3), Color(.2, .08, .08, .4), s * .062, true)
			over.draw_line(p, q, Color("c23a3f"), s * .055, true)
func go(p: Vector2, t := .22) -> void:
	home = p
	var tw := create_tween(); tw.tween_property(self, "position", p, t).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
