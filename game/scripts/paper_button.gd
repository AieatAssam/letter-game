class_name PaperButton extends Control
signal pressed
var face := Control.new()
var lab: Label
var pic: TextureRect
var down := false
var disabled := false: set = set_disabled
var sound := "button"
func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(face)
func make(text: String, style: String, sz: Vector2, fs: int, ic := "") -> void:
	size = sz; custom_minimum_size = sz; face.size = sz; face.pivot_offset = sz * .5
	var n := NinePatchRect.new(); n.texture = UI.tx("btn_" + style); n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n.set_patch_margin(SIDE_LEFT, 60); n.set_patch_margin(SIDE_RIGHT, 60); n.set_patch_margin(SIDE_TOP, 60); n.set_patch_margin(SIDE_BOTTOM, 66)
	var k := minf(1.0, sz.y / 190.0)
	n.size = sz / k; n.scale = Vector2(k, k); face.add_child(n)
	var dark := style in ["cream", "gold"]
	var ix := 0.0
	if ic != "":
		pic = UI.icon(ic, sz.y * .56); ix = sz.y * .62; face.add_child(pic)
	lab = UI.label(text, mini(fs, int(sz.y * .52)), UI.INK if dark else UI.CREAM, UI.bold())
	face.add_child(lab); lab.size.x = sz.x - ix - sz.y * .5; lab.position = Vector2(sz.y * .25 + ix, 0)
	var cy := (sz.y - 11 * k) * .5      # the middle of the paper face, above its shadow
	UI.fit(lab, sz.x - ix - sz.y * .5); UI.mid(lab, cy)
	if pic:
		var tw := UI.bold().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, lab.get_theme_font_size("font_size")).x
		pic.position = Vector2(lab.position.x + (lab.size.x - tw) * .5 - ix * 1.02, cy - sz.y * .28)
func make_round(ic: String, s: float, tex := "round") -> void:
	size = Vector2(s, s); custom_minimum_size = size; face.size = size; face.pivot_offset = size * .5
	face.add_child(UI.icon(tex, s))
	pic = UI.icon(ic, s * .52); pic.position = Vector2(s, s) * .24 - Vector2(0, s * .025); face.add_child(pic)
func set_disabled(v: bool) -> void:
	disabled = v; modulate = Color(1, 1, 1, .5) if v else Color.WHITE
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if e.pressed:
			down = true; _sq(.93)
		elif down:
			down = false; _sq(1.0)
			if Rect2(Vector2.ZERO, size).grow(24).has_point(e.position):
				if disabled: Snd.sfx("nope")
				else:
					Snd.sfx(sound); pressed.emit()
	elif e is InputEventMouseMotion and down: accept_event()
func _sq(s: float) -> void:
	var t := face.create_tween(); t.tween_property(face, "scale", Vector2(s, s), .12 if s < 1 else .25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
