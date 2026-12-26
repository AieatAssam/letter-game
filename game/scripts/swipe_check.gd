extends SceneTree
# Checks that one swipe is always one move, however long, fast or crooked it is.
# godot --headless --path game -s res://scripts/swipe_check.gd
var got: Array = []; var bad := 0
func _touch(s, i: int, p: Vector2, on: bool) -> void:
	var e := InputEventScreenTouch.new(); e.index = i; e.position = p; e.pressed = on; s.feed(e)
func _to(s, i: int, a: Vector2, b: Vector2, steps: int) -> void:
	for k in steps: var e := InputEventScreenDrag.new(); e.index = i; e.position = a.lerp(b, (k + 1.0) / steps); s.feed(e)
func _is(what: String, want: Array) -> void:
	if got != want: bad += 1
	print("%s %s: %s" % ["ok " if got == want else "BAD", what, got]); got.clear()
func _init() -> void:
	var s = load(OS.get_environment("SWIPE") if OS.has_environment("SWIPE") else "res://scripts/swipe.gd").new(); s.swiped.connect(func(d): got.append(d))
	var o := Vector2(500, 900); var R := Vector2i(1, 0); var L := Vector2i(-1, 0); var U := Vector2i(0, -1)
	for px in [60, 140, 160, 400, 900]:
		for steps in [1, 3, 40]:
			_touch(s, 0, o, true); _to(s, 0, o, o + Vector2(px, 20), steps); _touch(s, 0, o + Vector2(px, 20), false); _is("right %d in %d steps" % [px, steps], [R])
	_touch(s, 0, o, true); _to(s, 0, o, o + Vector2(300, 0), 9); _to(s, 0, o + Vector2(300, 0), o + Vector2(280, 300), 9); _touch(s, 0, o, false); _is("right, then the finger curls down", [R])
	for k in 2: _touch(s, 0, o, true); _to(s, 0, o, o - Vector2(200, 0), 5); _touch(s, 0, o, false)
	_is("two quick swipes left", [L, L])
	_touch(s, 0, o, true); _touch(s, 1, o, true); _to(s, 0, o, o + Vector2(300, 0), 5); _to(s, 1, o, o + Vector2(300, 0), 5); _touch(s, 0, o, false); _touch(s, 1, o, false); _is("two fingers together", [R])
	_touch(s, 0, o, true); _to(s, 0, o, o + Vector2(300, 0), 5); _touch(s, 1, o, true); _to(s, 1, o, o - Vector2(0, 200), 5); _touch(s, 1, o, false); _touch(s, 0, o, false); _is("other thumb jumps while the first rests", [R, U])
	_touch(s, 0, o, true); _touch(s, 0, o, true); _to(s, 0, o, o + Vector2(200, 0), 5); _touch(s, 0, o, false); _is("a lift that was never seen", [R])
	print("OK" if bad == 0 else "FAILED"); quit(0 if bad == 0 else 1)
