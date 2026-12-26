extends Node
## Test tool: --texts=prefix goes through every menu page at this window size, takes a picture of each, and
## reports writing that leaves its box, leaves the screen, or runs into other writing or a button.
var bad := 0
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; await get_tree().create_timer(.3).timeout
	if Main.args.has("size"): var z: PackedStringArray = Main.args.size.split("x"); get_window().size = Vector2i(int(z[0]), int(z[1])); await get_tree().process_frame
	print("SIZE ", get_viewport().get_visible_rect().size, " ", UI.safe(get_viewport()))
	var m := Main.me; Save.d.coins = 12345; Save.d.name = "wwwwwwwwww"
	for w in Data.ORDER: for k in 4: Save.d.book["%s_%d" % [w, k]] = 23
	var log := [["whale", 2.0], ["sea", .5], ["storm", 4.0], ["lantern", 8.0], ["crane", 2.0], ["mice", 1.0], ["zarzuelas", 4.0], ["bridge", 2.0], ["tea", .25], ["centre", 1.0]]
	var bag := Array("aetrsnlimocwhaetrsnlimo".split("")); var jobs := []
	for t in 4: jobs.append(["shop", {}, t, 0])
	for k in ["title", "name", "map", "challenge", "settings", "book"]: jobs.append([k, {}, 0, 0])
	for k in ["pause", "howl"]: jobs.append([k, {}, 0, 0])
	for k in 2: jobs.append(["help", {}, 0, k]); jobs.append(["credits", {}, 0, k])
	for k in 5: jobs.append(["story", {}, 0, k])
	for at in ["run", "boss"]: jobs.append(["lose", {at = at}, 0, 0])
	for w in Data.ORDER:
		jobs.append(["camp", {bag = bag, world = w}, 0, 0]); jobs.append(["result", {world = w, best = "strengths", coins = 105, up = true, first = true, log = log}, 0, 0])
		jobs.append(["words", {world = w, log = log}, 0, 0])
	jobs.append(["camp", {bag = [], world = "paper"}, 0, 0])
	for k in 3: jobs.append(["ending", {world = "rift"}, 0, k])
	var n := 0
	for j in jobs:
		m.world = j[1].get("world", "paper"); m.last_run = {bag = bag, dist = 0.0, ei = 0, won = []}
		m.show_screen(j[0], j[1]); var s: Screen = m.screen; s.tab = j[2]; s.step = j[3]; s.rebuild()
		for i in 3: await get_tree().process_frame
		for t in get_tree().get_processed_tweens(): if t.is_valid(): t.custom_step(9.0)
		await get_tree().process_frame
		look(s, "%s %s tab%d step%d" % [j[0], j[1].get("world", j[1].get("at", "")), j[2], j[3]])
		if DisplayServer.get_name() != "headless":
			RenderingServer.force_draw(false); get_viewport().get_texture().get_image().save_png("%s_%03d.png" % [Main.args.texts, n])
		n += 1
	print("TEXTS %d pages, %d to look at" % [n, bad]); get_tree().quit(1 if bad else 0)
## Where the ink of each line is, on screen.
static func ink(l: Label) -> Array:
	var out := []; var f := l.get_theme_font("font"); var fs := l.get_theme_font_size("font_size"); var cur := Rect2(); var txt := ""
	for i in l.text.length() + 1:
		var r := l.get_character_bounds(i) if i < l.text.length() else Rect2()
		if i == l.text.length() or (cur.size.x > 0 and absf(r.position.y - cur.position.y) > 2 and r.size.x > 0):
			if cur.size.x > 0 and txt.strip_edges() != "":
				var base := cur.position.y + f.get_ascent(fs); var low := 0.0
				for c in "gjpqyQ,;": if c in txt: low = .24
				out.append(l.get_global_transform() * Rect2(cur.position.x, base - .70 * fs, cur.size.x, (.70 + low) * fs))
			cur = Rect2(); txt = ""
		if i < l.text.length() and r.size.x > 0 and l.text[i] != " ": cur = r if cur.size.x == 0 else cur.merge(r); txt += l.text[i]
	return out
func _all(n: Node, c: Variant, out: Array) -> Array:
	for k in n.get_children():
		if k.is_queued_for_deletion() or (k is CanvasItem and not k.visible): continue
		if is_instance_of(k, c): out.append(k)
		_all(k, c, out)
	return out
func say(where: String, what: String) -> void: bad += 1; print("LOOK %s: %s" % [where, what])
func look(s: Node, where: String) -> void:
	var vs := get_viewport().get_visible_rect().size; var a := UI.safe(get_viewport()).grow(6); var ls := []; var bs := _all(s, PaperButton, [])
	for l: Label in _all(s, Label, []):
		if l.text.length() < 2 or l.get_global_transform().get_scale().x < .3: continue
		if _in_scroll(l): continue
		var rs := ink(l); var own := l.get_global_rect()
		var shown: int = rs.size()
		if l.autowrap_mode != TextServer.AUTOWRAP_OFF and l.max_lines_visible > 0: shown = mini(shown, l.max_lines_visible)
		for i in shown:
			var r: Rect2 = rs[i]
			if r.position.x < a.position.x - 24 or r.end.x > a.end.x + 24 or r.position.y < a.position.y or r.end.y > a.end.y + 10: say(where, "'%s' leaves the screen %s" % [l.text.left(40), r])
			if r.end.y > own.end.y + 4 or r.position.y < own.position.y - 4: say(where, "'%s' line %d leaves its box by %.0f" % [l.text.left(40), i, maxf(r.end.y - own.end.y, own.position.y - r.position.y)])
			ls.append([l, r])
		var fs := l.get_theme_font_size("font_size")
		if fs < (20 if vs.x > vs.y and vs.x < vs.y * 1.5 else 26): say(where, "'%s' is tiny, %d" % [l.text.left(40), fs])
	for i in ls.size():
		for k in range(i + 1, ls.size()):
			if ls[i][0] != ls[k][0] and ls[i][0].text != ls[k][0].text and ls[i][1].grow(-1).intersects(ls[k][1].grow(-1)): say(where, "'%s' meets '%s'" % [ls[i][0].text.left(30), ls[k][0].text.left(30)])
		for b: Control in bs:
			if not b.is_ancestor_of(ls[i][0]) and b.get_global_rect().grow(-10).intersects(ls[i][1]): say(where, "'%s' meets a button" % ls[i][0].text.left(40))
	for p: NinePatchRect in _all(s, NinePatchRect, []):      # the gold line printed on every panel
		if p.texture != UI.tx("panel"): continue
		var k: float = p.get_global_transform().get_scale().x; var g := Rect2(p.global_position, p.size * k).grow(-54 * k)
		for e in ls:
			if e[0].get_parent() != p and not (k < 1 and g.grow(40 * k).intersects(e[1])): continue
			if not g.encloses(e[1]): say(where, "'%s' touches the frame by %.0f %.0f %.0f %.0f" % [e[0].text.left(40), g.position.x - e[1].position.x, g.position.y - e[1].position.y, e[1].end.x - g.end.x, e[1].end.y - g.end.y])
	for b in bs:
		if "lab" in b and b.lab:
			var rs := ink(b.lab)
			if rs.size() != 1: say(where, "button '%s' has %d lines" % [b.lab.text, rs.size()]); continue
			var sy: float = b.size.y; var k := minf(1.0, sy / 190.0); var g: Rect2 = b.get_global_rect(); var f: int = b.lab.get_theme_font_size("font_size")
			var top: float = rs[0].position.y + .03 * f; var mid := top + .335 * f; var off: float = mid - (g.position.y + (sy - 11 * k) * .5)
			if absf(off) > 3.0: say(where, "button '%s' is %.1f off the middle" % [b.lab.text, off])
			if rs[0].size.x > b.size.x - 40: say(where, "button '%s' is too wide" % b.lab.text)
func _in_scroll(n: Node) -> bool:
	while n: 
		if n is ScrollContainer: return true
		n = n.get_parent()
	return false
