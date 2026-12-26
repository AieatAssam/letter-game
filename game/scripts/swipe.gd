class_name Swipe extends RefCounted
## Turns a finger into swipes: fires as soon as the drag is long enough, and only once until the finger lifts, so a long swipe is still one move.
signal swiped(dir: Vector2i)
signal tapped(pos: Vector2)
var from := Vector2.ZERO
var idx := -1
var fired := false
const NEED := 52.0
func feed(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed and (idx < 0 or fired or e.index == idx): idx = e.index; from = e.position; fired = false
		elif not e.pressed and e.index == idx:
			if not fired and from.distance_to(e.position) < 30: tapped.emit(e.position)
			idx = -1
	elif e is InputEventScreenDrag and e.index == idx and not fired:
		var d: Vector2 = e.position - from
		if d.length() > NEED:
			var h := absf(d.x) > absf(d.y)
			fired = true
			swiped.emit(Vector2i(int(signf(d.x)), 0) if h else Vector2i(0, int(signf(d.y))))
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_LEFT, KEY_A: swiped.emit(Vector2i(-1, 0))
			KEY_RIGHT, KEY_D: swiped.emit(Vector2i(1, 0))
			KEY_UP, KEY_W: swiped.emit(Vector2i(0, -1))
			KEY_DOWN, KEY_S: swiped.emit(Vector2i(0, 1))
			KEY_SPACE: swiped.emit(Vector2i(0, -1))
