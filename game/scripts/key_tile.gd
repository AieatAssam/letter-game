class_name KeyTile extends PaperButton
func setup(ch: String, s: float, cb: Callable) -> void:
	size = Vector2(s, s); face.size = size; face.pivot_offset = size * .5; face.add_child(UI.icon("tile", s)); sound = ""
	var l := UI.label(ch.to_upper(), int(s * .56), UI.INK, UI.bold()); l.size.x = s; UI.mid(l, s * .485); face.add_child(l); pressed.connect(cb)
