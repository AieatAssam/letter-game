class_name BossScene extends Node
## The word fight. Letters won in the run become words, words become power.
signal finished(stats: Dictionary)
signal died
signal paused
const LANE := 1.45
const N := 9
var world := "paper"; var cfg := {}
var stage: Stage; var hero: Hero; var wolf: Wolf
var boss: MeshInstance3D; var bm: ShaderMaterial; var bh := 5.0; var bhome := Vector3.ZERO; var bscale := 1.0
var hud: CanvasLayer; var box: Control; var desk: Control; var bar: Control
var hp := 8.0; var max_hp := 8.0; var show_hp := 8.0
var hearts := 3; var max_hearts := 3
var rng := RandomNumberGenerator.new()
var tiles: Array = []; var word: Array = []; var bag: Array = []; var used := {}
var msg_w := 900.0; var share := false; var state := "intro"; var charge := 0.0; var charge_max := 32.0; var thrown := 0; var best := ""; var best_p := 0
var hints := 1; var drag: Tile; var drag_from := Vector2.ZERO; var drag_t := 0.0; var drag_word := false; var dragged := false; var didx := -1
var ts := 150.0; var slots_y := 0.0; var rack_pos: Array = []; var vs := Vector2.ZERO; var area := Rect2()
var btn_throw: PaperButton; var btn_wolf: PaperButton; var btn_mix: PaperButton; var msg: Label; var power_l: Label
var lane := 0; var x := 0.0; var y := 0.0; var vy := 0.0; var swipe := Swipe.new(); var inv := 0.0; var atk: Array = []
var time := 0.0; var knock := 0.0; var flash := 0.0; var phase := 0; var burst := 0.0; var rift_open := 0.0; var sew := 0.0; var anger := 0.0
var rage := 0.0; var naming := false; var name_t: Array = []; var over := false; var idle_t := 0.0; var log: Array = []      # [word, what it hit for]
var slide_t := 0.0; var moves: Array = []; var stage_no := 0

func start(w: String, letters: Array) -> void:
	world = w; cfg = Data.w(w); rng.seed = randi() if not Main.args.has("seed") else int(Main.args.seed)
	bag = letters.duplicate()
	while bag.size() < 14: bag.append(Words.COMMON_L[rng.randi() % Words.COMMON_L.length()])
	hp = max_hp; retune(); show_hp = hp
	max_hearts = Save.hearts(); hearts = max_hearts
	hints = 2 if Save.d.wolf >= 2 else 1
	stage = Stage.new(); add_child(stage); stage.setup(w, 5, true); stage.set_colour(_tint(1.0))
	hero = Hero.new(); stage.add_child(hero); hero.skin(w); wolf = Wolf.new(); stage.add_child(wolf); wolf.skin(w)
	for p in [hero, wolf]:
		p.run = 0.0
		var b := stage.blob(.86 if p == hero else .70, .50 if p == hero else 1.05, .50); b.position.y = .016; stage.add_child(b); p.set_meta("blob", b)
	_make_boss()
	hud = CanvasLayer.new(); hud.layer = 5; add_child(hud)
	box = Control.new(); hud.add_child(box); desk = Control.new(); hud.add_child(desk)
	get_viewport().size_changed.connect(_resized)
	swipe.swiped.connect(_dodge)
	_deal()
	_resized()
	desk.modulate.a = 0
	Snd.music("boss" if world != "rift" else "finale")
	_enter()

## The page is almost whole again already; each hit brings back the rest.
func _tint(left: float) -> float: return lerpf(1.08, .95, left)
## Take up the chosen challenge. In the middle of a fight the boss keeps the same share of its strength.
func retune() -> void:
	if hp <= 0: return
	var f := hp / max_hp; var c := charge / charge_max
	max_hp = roundf(cfg.hp * Save.by("spell", [.75, 1.0, 1.2, 1.4])); hp = maxf(1, roundf(max_hp * f)); show_hp = hp
	charge_max = Save.by("spell", [48.0, 34.0, 28.0, 23.0]) * [1.0, .86, .74][stage_no]; charge = c * charge_max
	Words.full_len = Save.by("spell", [3, 3, 4, 4]); Words.short_hit = Save.by("spell", [1.0, 1.0, .5, .25])
	if state == "spell": _enough()
## After a change of challenge the letters on the rack may hold nothing long enough: deal new ones.
func _enough() -> void:
	if tiles.is_empty(): return
	if Words.easy_words(_free_letters(), used).size() < 3:
		word.clear()
		for t in tiles: t.queue_free()
		tiles.clear()
		for l in Words.refill([], bag, N, used, rng): _resize_tile(_new_tile(l))
	_place()

# ------------------------------------------------------------------ the boss on the stage
var foam: Array[MeshInstance3D] = []
func _make_boss() -> void:
	boss = MeshInstance3D.new(); bm = ShaderMaterial.new(); boss.material_override = bm; boss.extra_cull_margin = 30
	boss.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if world == "rift":
		bm.shader = preload("res://shaders/rift.gdshader"); bm.set_shader_parameter("tex", Data.tex("rift", "boss")); bm.set_shader_parameter("storm", Data.tex("rift", "storm")); boss.mesh = Stage.QUAD.grid(1, 1, true)
	else:
		bm.shader = preload("res://shaders/boss.gdshader"); bm.set_shader_parameter("tex", Data.tex(world, "boss"))
		boss.mesh = _shards(18, 18); bm.set_shader_parameter("flap", cfg.get("flap", 0.0))
	stage.add_child(boss)
	if cfg.get("boss_waves", true):
		for i in 3:
			var mi := MeshInstance3D.new(); mi.mesh = Stage.QUAD.grid(6, 1, true)
			var m := ShaderMaterial.new(); m.shader = Stage.WATER; m.set_shader_parameter("tex", Data.tex(world, cfg.waves[i % cfg.waves.size()])); m.set_shader_parameter("width_m", 26.0); m.set_shader_parameter("gap", 0.0 if i == 0 else 3.3); m.set_shader_parameter("lap", .42)
			mi.material_override = m; mi.scale = Vector3(26, 1.35 + .1 * i, 1); mi.position = Vector3(0, -.12 - i * .42, -8.7 + i * .8); mi.extra_cull_margin = 30
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; stage.add_child(mi)
		# foam laps over the end of the path, where the boss rises
		for i in 2:
			var mi := MeshInstance3D.new(); mi.mesh = Stage.QUAD.grid(6, 1, true); mi.set_meta("foam", i)
			var m := ShaderMaterial.new(); m.shader = Stage.WATER; m.set_shader_parameter("tex", Data.tex(world, cfg.waves[(i + 1) % cfg.waves.size()])); m.set_shader_parameter("width_m", 7.4); m.set_shader_parameter("strip_m", 3.6); m.set_shader_parameter("lap", .34)
			mi.material_override = m; mi.scale = Vector3(7.4, .70 - .06 * i, 1); mi.extra_cull_margin = 30
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; stage.add_child(mi); foam.append(mi)
## A grid of loose, slightly crooked shards. With burst at zero it is one unbroken picture.
func _shards(nx: int, ny: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new(); r.seed = 4; var P := []
	for j in ny + 1:
		for i in nx + 1:
			var jx := r.randf_range(-.36, .36) if i > 0 and i < nx else 0.0; var jy := r.randf_range(-.36, .36) if j > 0 and j < ny else 0.0
			P.append(Vector2((i + jx) / nx, (j + jy) / ny))
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in ny:
		for i in nx:
			var a: Vector2 = P[j * (nx + 1) + i]; var b: Vector2 = P[j * (nx + 1) + i + 1]; var c: Vector2 = P[(j + 1) * (nx + 1) + i]; var d: Vector2 = P[(j + 1) * (nx + 1) + i + 1]
			for t in ([[a, b, d], [a, d, c]] if r.randf() < .5 else [[a, b, c], [b, d, c]]):
				var m: Vector2 = (t[0] + t[1] + t[2]) / 3.0; var k := r.randf()
				for q in t:
					s.set_color(Color(m.x, 1.0 - m.y, k)); s.set_uv(q); s.set_normal(Vector3.BACK); s.add_vertex(Vector3(q.x - .5, 1.0 - q.y, 0))
	return s.commit()
func _fit_boss() -> void:
	var asp := vs.x / vs.y; var z: float = cfg.get("boss_z", -9.6) if asp < .95 else (-7.4 if world != "rift" else -3.9)
	var dist := stage.cam.position.z - z; var ht := tan(deg_to_rad(stage.cam.fov * .5))
	var rt := 1.0 if world == "rift" else Data.tex(world, "boss").get_size().aspect()
	var top_px := UI.safe(get_viewport()).position.y + (150.0 if vs.x < vs.y * .95 else 84.0)
	if cfg.get("flap", 0.0) > 0: top_px += 46
	if world == "rift": top_px -= 12
	var ndc := 1.0 - 2.0 * top_px / vs.y
	var top := stage.cam.position.y + dist * tan(stage.cam.rotation.x + atan(ndc * ht))
	var base: float = cfg.get("boss_y", -.55)
	bh = minf(top - base, dist * ht * asp * 2.0 * cfg.get("boss_w", .98) / rt)
	bhome = Vector3(0, base + maxf(0.0, (top - base - bh) * cfg.get("boss_lift", .35)), z)
	boss.set_meta("rt", rt)
	for i in foam.size(): foam[i].position = Vector3(.3 * i, -.10 - .05 * i, z + .25 + .45 * i)
func _enter() -> void:
	var from := -bh * 1.15 if world in ["paper", "ink"] else 0.0
	boss.set_meta("off", Vector3(0, from, 0))
	if world == "thread": boss.set_meta("off", Vector3(0, bh * 1.3, 0))
	if world == "glass": boss.set_meta("off", Vector3(0, bh * 1.2, -6))
	await get_tree().create_timer(.5, false).timeout
	Snd.sfx("whoosh" if world != "rift" else "thunder"); stage.cam_shake = .8
	var tw := create_tween().set_parallel()
	tw.tween_method(func(v: Vector3): boss.set_meta("off", v), boss.get_meta("off"), Vector3.ZERO, 1.5).set_trans(Tween.TRANS_BACK if world == "paper" else Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "rift_open", 1.0, 1.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var r := UI.ribbon(cfg.boss, minf(vs.x - 40, 980)); hud.add_child(r); r.position = Vector2((vs.x - r.size.x) * .5, vs.y * .52); UI.pop(r, .4, .4, .7)
	var l := UI.label(cfg.boss_line, 50, UI.INK, UI.bold(), 20); l.size = Vector2(vs.x, 80); l.position = Vector2(0, r.position.y + r.size.y + 14); hud.add_child(l); UI.fit(l, vs.x - 80); UI.pop(l, .6, .4, 1.0)
	var t := Snd.say("b_" + world)
	await get_tree().create_timer(maxf(2.9, t * .8), false).timeout
	var o := create_tween().set_parallel(); o.tween_property(r, "modulate:a", 0.0, .25); o.tween_property(l, "modulate:a", 0.0, .25); o.tween_property(desk, "modulate:a", 1.0, .35)
	o.chain().tween_callback(func(): r.queue_free(); l.queue_free())
	state = "spell"
	if not Save.d.words.has("_boss"): Save.d.words["_boss"] = true; _msg("Tap letters to spell, then swipe up!", 5.0)

# ------------------------------------------------------------------ letters
func _deal() -> void:
	for i in N: _new_tile("a")
	var r := Words.refill([], bag, N, used, rng)
	for i in N: tiles[i].free()
	tiles.clear()
	for c in r: _new_tile(c)
func _new_tile(c: String) -> Tile:
	var t := Tile.new(); t.setup(c, ts); tiles.append(t); desk.add_child(t); return t
func _resized() -> void:
	stage.resize(); vs = get_viewport().get_visible_rect().size; area = UI.safe(get_viewport()); _fit_boss(); _layout()
func _layout() -> void:
	var portrait := vs.x < vs.y * .95
	for c in box.get_children(): c.queue_free()
	for b in [btn_throw, btn_wolf, btn_mix, msg, power_l]: if b: b.queue_free()
	var rows := [5, 4] if portrait else [9]
	var gap := 10.0
	var side := 150.0
	var wide := portrait and vs.y < vs.x * 1.6       # an upright iPad: smaller tiles, messages beside the buttons
	ts = floorf(minf((area.size.x - gap * 4) / 5.0, 140.0 if wide else 176.0)) if portrait else floorf(minf((area.size.x - gap * 8 - 20) / 9.0, 132.0))
	rack_pos.clear()
	var yy := area.end.y - ts * rows.size() - gap * (rows.size() - 1) - (8.0 if portrait else 4.0)
	var i := 0
	for r in rows:
		var w: float = r * ts + (r - 1) * gap; var x0: float = (vs.x - w) * .5
		if portrait and r == 4: x0 = area.position.x + (area.size.x - 5 * ts - 4 * gap) * .5 + (ts + gap) * .5
		for k in r: rack_pos.append(Vector2(x0 + k * (ts + gap), yy)); i += 1
		yy += ts + gap
	slots_y = area.end.y - (ts + gap) * rows.size() - ts - (34.0 if portrait else 26.0)
	for t in tiles: _resize_tile(t)
	var bs := 128.0
	btn_throw = UI.round_btn("i_up", bs * 1.1, func(): _throw(), "round_gold"); btn_wolf = UI.round_btn("i_howl", bs, func(): _howl()); btn_mix = UI.round_btn("i_shuffle", bs, func(): _mix())
	for b in [btn_throw, btn_wolf, btn_mix]: desk.add_child(b)
	if portrait:
		var by := slots_y - bs - 26
		btn_mix.position = Vector2(area.position.x, by); btn_wolf.position = Vector2(area.position.x + bs + 14, by); btn_throw.position = Vector2(area.end.x - bs * 1.1, by - 8)
	else:
		btn_mix.position = Vector2(area.position.x, slots_y); btn_wolf.position = Vector2(area.position.x + bs + 12, slots_y); btn_throw.position = Vector2(area.end.x - bs * 1.1, slots_y - 4)
	btn_wolf.sound = ""
	var hc := UI.label("", 40, UI.CREAM, UI.bold(), 14, UI.INK); hc.name = "left"; hc.size = Vector2(60, 50); hc.position = Vector2(bs - 50, bs - 46); btn_wolf.add_child(hc); _wolf_look()
	msg = UI.label("", 46, UI.INK, UI.bold(), 0); msg.size = Vector2(vs.x - 60, 70); msg.position = Vector2(30, slots_y - (bs + 112 if portrait else 82.0)); desk.add_child(msg); msg.modulate.a = 0
	msg_w = area.size.x - bs * 3.1 - 60 if wide else vs.x - 60
	if wide: msg.position = Vector2(area.position.x + bs * 2 + 34, slots_y - bs - 26 + 28)
	var mp := UI.panel(Vector2.ONE); mp.name = "plate"; mp.show_behind_parent = true; mp.mouse_filter = Control.MOUSE_FILTER_IGNORE; msg.add_child(mp)
	power_l = UI.label("", 46, UI.CORAL, UI.bold(), 18); power_l.size = Vector2(vs.x - 60, 60); power_l.position = Vector2(30, slots_y - 66.0); desk.add_child(power_l)
	if portrait:      # between the round buttons, on two lines when it is long
		var x := area.position.x + bs * 2 + 26; power_l.position = Vector2(x, slots_y - bs - 28); power_l.size = Vector2(btn_throw.position.x - 12 - x, bs)
		power_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; power_l.add_theme_constant_override("line_spacing", -4)
	share = wide or not portrait
	# top of the page
	for k in max_hearts:
		var h := UI.icon("heart" if k < hearts else "heart_off", 84); h.position = area.position + Vector2(k * 74, 0); box.add_child(h)
	var pb := UI.round_btn("i_pause", 112, func(): paused.emit()); pb.position = Vector2(area.end.x - 112, area.position.y - 8); box.add_child(pb)
	bar = Control.new(); bar.mouse_filter = Control.MOUSE_FILTER_IGNORE; box.add_child(bar)
	if portrait: bar.position = area.position + Vector2(0, 108); bar.size = Vector2(area.size.x, 40)
	else: bar.position = area.position + Vector2(max_hearts * 74 + 30, 22); bar.size = Vector2(area.size.x - max_hearts * 74 - 190, 40)
	bar.draw.connect(_draw_bar)
	_place(false)
func _resize_tile(t: Tile) -> void:
	t.scale = Vector2.ONE * (ts / t.s)
func _word_x(i: int, n: int) -> Vector2:
	var avail := area.size.x if vs.x < vs.y * .95 else area.size.x - 580.0
	var step := minf(ts + 6.0, (avail - ts) / maxf(1, n - 1)) if n > 1 else 0.0
	return Vector2(vs.x * .5 - (step * (n - 1) + ts) * .5 + step * i, slots_y)
func _place(anim := true) -> void:
	for i in tiles.size():
		var t: Tile = tiles[i]
		if t == drag and dragged: continue
		var p: Vector2 = _word_x(word.find(t), word.size()) if t in word else rack_pos[i]
		t.z_index = 1 + word.find(t) if t in word else 0
		if anim: t.go(p)
		else: t.position = p; t.home = p
	var w := _text(); var ok := Words.valid(w) and not used.has(w)
	for t in tiles: t.look("tile_gold" if t in word and ok else "tile")
	btn_throw.disabled = word.size() < 3 and state != "name"
	if ok and Words.weak(w): power_l.text = "A light tap, but it holds back the purple"
	elif ok:
		var p := Words.power(w, world)
		power_l.text = ["", "Good word!", "Strong word!", "", "Mighty word!", "", "", "", "Magic word!"][mini(p, 8)] + (("\n" if vs.x < vs.y * .95 else "  ") + "Double power here!" if Words.themed(w, world) else "")
	else: power_l.text = "Already thrown" if used.has(w) else ""
func _text() -> String:
	var s := ""
	for t in word: s += t.ch
	return s
func _wolf_look() -> void:
	btn_wolf.disabled = hints <= 0
	if btn_wolf.has_node("left"): btn_wolf.get_node("left").text = "×%d" % hints if hints > 0 else ""
var _mt: Tween
func _plate(t: String) -> void:
	msg.text = t; msg.add_theme_font_size_override("font_size", 46); UI.fit(msg, msg_w - 110); msg.size.x = msg_w
	var w := msg.get_theme_font("font").get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, msg.get_theme_font_size("font_size")).x + 110
	var mp: NinePatchRect = msg.get_node("plate"); mp.scale = Vector2(.6, .6); mp.size = Vector2(w, 112) / .6; mp.position = Vector2((msg.size.x - w) * .5, UI.eye(msg, msg.size.y) - 54)
func _msg(t: String, secs := 2.0) -> void:
	_plate(t); if _mt: _mt.kill()
	_mt = msg.create_tween(); _mt.tween_property(msg, "modulate:a", 1.0, .15); _mt.tween_interval(secs); _mt.tween_property(msg, "modulate:a", 0.0, .3)

func _at(p: Vector2) -> Tile:
	var hit: Tile = null; var bd := ts * .72
	for t in tiles:
		if t.gone: continue
		var d: float = (t.position + Vector2(ts, ts) * .5).distance_to(p)
		if d < bd: bd = d; hit = t
	return hit
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_ESCAPE: paused.emit(); return
		if state == "spell" or state == "name":
			if e.keycode == KEY_ENTER: _throw(); return
			if e.keycode == KEY_BACKSPACE and word.size(): _toggle(word[-1]); return
			var c := OS.get_keycode_string(e.keycode).to_lower()
			for t in tiles: if t.ch == c and t not in word and t.usable(): _toggle(t); return
	if state == "attack": swipe.feed(e); return
	if state != "spell" and state != "name": return
	if e is InputEventScreenTouch:
		if e.pressed and didx < 0:
			didx = e.index; drag_from = e.position; drag_t = time; dragged = false
			drag = _at(e.position); drag_word = drag != null and drag in word or (absf(e.position.y - slots_y - ts * .5) < ts * .7 and word.size() > 0)
			if drag: drag.create_tween().tween_property(drag.node, "scale", Vector2(1.08, 1.08), .08)
		elif not e.pressed and e.index == didx:
			didx = -1
			var t := drag; drag = null
			if t: t.create_tween().tween_property(t.node, "scale", Vector2.ONE, .15)
			var d: Vector2 = e.position - drag_from
			if drag_word and d.y < -110 and absf(d.y) > absf(d.x) * 1.1 and time - drag_t < .7: _place(); _throw(); return
			if t == null: return
			if not dragged:
				if t.ink <= .25 or not t.ink > 0: _toggle(t)
				return
			if t.usable(): _drop(t, e.position)
			_place()
	elif e is InputEventScreenDrag and e.index == didx:
		if world == "ink":
			var t := _at(e.position)
			if t and t.ink > 0: _rub(t, e.relative.length()); return
		if drag and drag.usable() and e.position.distance_to(drag_from) > 26 and not (drag_word and e.position.y < drag_from.y - 40 and time - drag_t < .35):
			dragged = true
		if dragged and drag: drag.position = e.position - Vector2(ts, ts) * .5 - Vector2(0, ts * .18); drag.z_index = 30
func _rub(t: Tile, l: float) -> void:
	var was := t.ink; t.set_ink(maxf(0.0, t.ink - l / 620.0))
	if int(was * 6) != int(t.ink * 6): Snd.sfx("rub", rng.randf_range(.9, 1.15), -4)
	if was >= .25 and t.ink < .25: t.set_ink(0.0); Snd.sfx("tile4")
func _toggle(t: Tile) -> void:
	if t.gone: return
	if t.ink >= .25: Snd.sfx("nope", 1, -6); _msg("Rub the ink away with your finger"); return
	if t.sewn: Snd.sfx("nope", 1, -6); _msg("Stitched shut! Throw any word to snip it free"); return
	idle_t = 0
	if t in word: word.erase(t); Snd.sfx("untile", 1, -3)
	else: word.append(t); Snd.sfx("tile%d" % mini(word.size() - 1, 8), 1, -3)
	_place()
func _drop(t: Tile, p: Vector2) -> void:
	word.erase(t)
	if p.y < slots_y + ts * 1.15:
		var i := 0
		while i < word.size() and word[i].position.x + ts * .5 < p.x: i += 1
		word.insert(i, t); Snd.sfx("tile%d" % mini(i, 8), 1, -3)
	else: Snd.sfx("untile", 1, -3)
func _mix() -> void:
	tiles.shuffle(); _place(); Snd.sfx("page", 1.2, -4)
func _free_letters() -> Array:
	var a := []
	for t in tiles: if t.usable(): a.append(t.ch)
	return a
func _howl() -> void:
	if state != "spell" or hints <= 0: return
	hints -= 1; _wolf_look(); Snd.sfx("howl")
	create_tween().tween_property(wolf, "howl", 0.0, 1.6).from(1.0)
	var w := Words.hint(_free_letters(), used, world)
	if w == "": return
	word.clear()
	for c in w:
		for t in tiles: if t.ch == c and t not in word and t.usable(): word.append(t); break
	_place(); _msg(("%s found a word! One more howl left" if hints > 0 else "%s found a word! Swipe up to throw it") % ["Your wolf", "Your wolf", "The storm wolf"][Save.d.wolf], 2.6)

func _throw() -> void:
	if state == "name": _check_name(); return
	if state != "spell" or word.size() < 3: return
	var w := _text(); idle_t = 0
	if not Words.valid(w) or used.has(w):
		Snd.sfx("nope"); _msg("You have thrown that one already" if used.has(w) else "That is not a word I know")
		for t in word:
			var tw: Tween = t.create_tween()
			for k in 4: tw.tween_property(t.node, "position:x", [14.0, -12.0, 8.0, 0.0][k], .05)
		return
	state = "throw"; used[w] = true; thrown += 1; Save.d.words[w] = true
	var p := Words.power(w, world); var h := Words.hit(w, world); log.append([w, h])
	if p > best_p or (p == best_p and w.length() > best.length()): best_p = p; best = w
	power_l.text = ""; Snd.sfx("throw")
	var hw := create_tween(); hw.tween_property(hero, "throw_t", 1.0, .11).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE); hw.tween_interval(.12); hw.tween_property(hero, "throw_t", 0.0, .55)
	var target := stage.cam.unproject_position(bhome + Vector3(0, bh * cfg.get("hit_y", .55), 0)) - Vector2(ts, ts) * .5
	var shots := word.duplicate(); word.clear()
	for i in shots.size():
		var t: Tile = shots[i]; t.z_index = 40; var a := t.position; var c := a.lerp(target, .4) + Vector2(rng.randf_range(-260, 260), -260)
		var tw := create_tween(); tw.tween_interval(i * .055)
		tw.tween_method(func(k: float):
			t.position = a.lerp(c, k).lerp(c.lerp(target + Vector2(rng.randf_range(-8, 8), 0), k), k); t.scale = Vector2.ONE * (ts / t.s) * lerpf(1.0, .42, k); t.rotation = k * 5.0, 0.0, 1.0, .5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func(): t.hide(); Snd.sfx("tile%d" % mini(i + 1, 8), 1.3, -8); knock = minf(1.0, knock + .3))
	await get_tree().create_timer(.52 + shots.size() * .055, false).timeout
	_hit(p, w, h)
	await get_tree().create_timer(.55 if p < 4 else .8, false).timeout
	for t in shots: tiles.erase(t); t.queue_free()
	for t in tiles:
		if t.sewn: t.set_sewn(false); Snd.sfx("tile6")
		if t.gone: t.set_gone(false)
	if hp <= 0: _beaten(); return
	if world == "rift" and stage_no < 2 and hp <= max_hp * (2 - stage_no) / 3.0: await _rise()
	if world == "glass" and phase < 2 and hp <= max_hp * (2 - phase) / 3.0: await _shatter()
	var keep := []
	for t in tiles: keep.append(t.ch)
	var r := Words.refill(keep, bag, N, used, rng)
	if r.slice(0, keep.size()) != keep:      # the rack was stuck, so deal a fresh one
		for t in tiles: t.queue_free()
		tiles.clear(); keep = []
	for i in range(keep.size(), N):
		var t := _new_tile(r[i]); _resize_tile(t); t.position = Vector2(vs.x * .5 - ts * .5, vs.y + 60)
	_place(); Snd.sfx("page", 1.1, -6)
	state = "spell"
	if thrown == 2 and not Save.d.get("dots", false) and tiles.any(func(t): return t.pips.text != ""): Save.d.dots = true; Save.put(); _msg("Letters with red dots hit harder", 2.6)
	if thrown == 1:
		await get_tree().create_timer(.5, false).timeout
		if not Save.d.howl and state == "spell": Save.d.howl = true; Save.put(); Main.me.explain("howl"); return
		_trick()
func _hit(p: int, w: String, h: float) -> void:
	var weak := Words.weak(w)
	if weak: p = 1
	hp = maxf(0, hp - h)
	if hp < .1: hp = 0
	charge = maxf(0, charge - (charge_max * .28 if weak else h * 1.6))
	flash = 1.0; knock = 1.0; stage.cam_shake = .4 + .2 * p
	if weak and not Save.d.moves.has("weak"): Save.d.moves.append("weak"); _msg("Short words tap lightly, but push the purple back", 3.0)
	Snd.sfx("hit%d" % (1 if p < 2 else (2 if p < 4 else 4)))
	var at := bhome + Vector3(0, bh * cfg.get("hit_y", .55), .8)
	FX.scraps(stage, at, FX.GOLDS if p >= 4 else FX.PAPER, 20 + p * 12, 5.0 + p, .26 + .03 * p, 1.2)
	var l := UI.label(w.to_upper() + "!", 84 + 10 * mini(p, 6), Color("b9761a") if p >= 4 else UI.CORAL, UI.bold(), 0); UI.fit(l, vs.x - 220)
	var fw := l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x; l.size = Vector2(fw + 110, 150); l.pivot_offset = l.size * .5
	var mp := UI.panel(l.size / .6); mp.scale = Vector2(.6, .6); mp.position.y = UI.eye(l, 150) - 73; mp.show_behind_parent = true; mp.mouse_filter = Control.MOUSE_FILTER_IGNORE; l.add_child(mp)
	var sp := stage.cam.unproject_position(bhome + Vector3(0, bh * .26, .8)); l.position = Vector2((vs.x - l.size.x) * .5, sp.y - 90); hud.add_child(l); UI.pop(l, .3, .3); l.rotation = rng.randf_range(-.05, .05)
	var tw := l.create_tween(); tw.tween_interval(.75); tw.tween_property(l, "position:y", l.position.y - 130, .4); tw.parallel().tween_property(l, "modulate:a", 0.0, .4); tw.tween_callback(l.queue_free)
	stage.wave_to(_tint(hp / max_hp), 1.0)
	create_tween().tween_property(self, "show_hp", hp, .5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
## The last fight has three stages. Rift grows, and takes up what it stole from the other four.
func _rise() -> void:
	stage_no += 1; retune(); charge = 0
	Snd.sfx("thunder", .8); Snd.sfx("tear", .7); stage.cam_shake = 1.6
	create_tween().tween_property(desk, "position:y", vs.y - slots_y + 220, .3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "bscale", [1.0, 1.09, 1.18][stage_no], 1.2).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT); tw.tween_property(self, "rage", stage_no * .5, 1.0)
	tw.tween_property(self, "anger", 1.0, .3)
	FX.scraps(stage, bhome + Vector3(0, bh * .5, .6), FX.STORM, 60, 9.0, .3, 1.6)
	_big(["", "Rift takes the ink and the thread!", "The whole storm wakes!"][stage_no], 1.9)
	await get_tree().create_timer(2.0, false).timeout
	create_tween().tween_property(self, "anger", 0.0, .5)
	var t2 := create_tween(); t2.tween_property(desk, "position:y", 0.0, .45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await t2.finished
func _shatter() -> void:
	phase += 1; Snd.sfx("smash", .8); Snd.sfx("smash", 1.5); stage.cam_shake = 1.2
	var tw := create_tween(); tw.tween_property(self, "burst", 1.0, .7).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): bscale = [1.0, .80, .62][phase]; Snd.sfx("magic", .8))
	tw.tween_interval(.25); tw.tween_property(self, "burst", 0.0, .8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_msg("It mends itself, but smaller!", 1.6); await tw.finished

## Every boss spoils the letters in its own way.
func _trick() -> void:
	if state != "spell" or hp <= 0: return
	var pool: Array = tiles.filter(func(t): return t.usable() and t not in word); pool.shuffle()
	match world:
		"paper":
			if word.is_empty(): tiles.shuffle(); _place(); Snd.sfx("whoosh"); _msg("Her waves wash the letters about")
		"ink": _ink(pool, 3)
		"thread": _stitch(pool, 3)
		"rift":
			var k := (thrown + stage_no) % (stage_no + 1)      # stage one tears, stage two adds ink, stage three adds stitches
			if stage_no == 2 and Save.lv("spell") > 0: _stitch(pool.slice(0, 4), 2); _ink(pool.slice(4), 1 + Save.lv("spell") / 2); _msg("Ink and stitches at once!"); return
			match k:
				0: _limit(pool, 3, func(t): t.set_gone(true)); Snd.sfx("tear"); _msg("Rift tore letters away! Hit it to win them back")
				1: _ink(pool, 3)
				_: _stitch(pool, 3)
func _ink(pool: Array, n: int) -> void:
	for t in pool.slice(0, n): t.set_ink(1.0)
	Snd.sfx("rub", .6); _msg("Ink! Rub it off with your finger")
func _stitch(pool: Array, n: int) -> void:
	_limit(pool, n, func(t): t.set_sewn(true)); Snd.sfx("tear", 1.5, -6); _msg("Stitched! Throw any word to snip them free")
## Take up to n tiles out of play, but never so many that no useful everyday word is left.
func _limit(pool: Array, n: int, f: Callable) -> void:
	var k := 0
	for t in pool:
		if k >= n: return
		var left := _free_letters(); left.erase(t.ch)
		if Words.easy_words(left, used).size() < 3: continue
		f.call(t); k += 1

# ------------------------------------------------------------------ the boss strikes back
# low: jump it or step aside.  floor: right across, so jump.  high: right across at head height, so crouch.
# pillar: floor to sky, top and bottom at once, so only a side-step helps.
const HELP := {low = "Jump, or step aside!", floor = "Jump!", high = "Crouch! Swipe down", pillar = "Step aside!"}
func _attack() -> void:
	state = "attack"; word.clear(); _place(); lane = 0; Snd.sfx("charge"); atk.clear(); slide_t = 0
	var tw := create_tween(); tw.tween_property(desk, "position:y", vs.y - slots_y + 220, .4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	create_tween().tween_property(self, "anger", 1.0, .5)
	_big("Watch out!", 1.0)
	await get_tree().create_timer(1.3, false).timeout
	var lv := Save.lv("run"); var n: int = [3, 4, 5, 6][lv] + (1 + stage_no if world == "rift" else 0) - (1 if lv == 0 and world == "rift" else 0)
	var gap: float = [2.1, 1.65, 1.35, 1.12][lv] * [1.0, .94, .88][stage_no]
	for i in n:
		if over: return
		var k := _next_move(); var m: int = 1 if lv == 0 or (lv == 1 and rng.randf() < .5) else 2
		var L := [-1, 0, 1]
		if k in ["low", "pillar"]:
			L.erase(lane); L.shuffle(); L = [lane] + L.slice(0, m - 1)      # always aimed at the hero
		if not k in Save.d.moves: Save.d.moves.append(k); _big(HELP[k], 1.5); await get_tree().create_timer(.35, false).timeout
		_volley(k, L)
		await get_tree().create_timer(gap, false).timeout
		if lv == 3 and i == n / 2 and not over:      # Heroic: two in one breath
			_volley("floor", [-1, 0, 1]); await get_tree().create_timer(.78, false).timeout
			if over: return
			_volley("high", [-1, 0, 1]); await get_tree().create_timer(gap, false).timeout
	await get_tree().create_timer(_tele() + _fly() - gap + .7, false).timeout
	if over: return
	lane = 0; charge = 0; create_tween().tween_property(self, "anger", 0.0, .5)
	var t2 := create_tween(); t2.tween_property(desk, "position:y", 0.0, .45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await t2.finished
	if over: return
	_enough(); state = "spell"; _trick()
## Moves come out of a shuffled bag, so none is forgotten and none comes three times running.
func _next_move() -> String:
	if Main.args.has("moves"): stage_no = int(Main.args.get("stage", "0")); rage = stage_no * .5; moves = Array(Main.args.moves.split(",")); Main.args.moves = ",".join(moves.slice(1) + [moves[0]]); return moves[0]
	if moves.is_empty():
		moves = Save.by("run", [["low", "floor", "high", "pillar"], ["low", "floor", "high", "pillar", "pillar"], ["low", "floor", "floor", "high", "high", "pillar", "pillar"], ["floor", "floor", "high", "high", "pillar", "pillar", "low"]]).duplicate()
		for i in moves.size(): var j := rng.randi() % moves.size(); var t: String = moves[i]; moves[i] = moves[j]; moves[j] = t
	return moves.pop_back()
func _tele() -> float: return Save.by("run", [.95, .72, .62, .52]) * (.9 if stage_no == 2 else 1.0)
func _fly() -> float: return Save.by("run", [1.05, .90, .82, .74])
func _volley(k: String, lanes: Array) -> void:
	# whose move is it? Rift borrows from everyone it robbed
	var who := world
	if world == "rift" and stage_no > 0: who = (["rift", "ink", "thread"] if stage_no == 1 else ["rift", "rift", "paper", "ink", "thread", "glass"])[rng.randi() % (3 if stage_no == 1 else 6)]
	var tele := _tele(); var drop: bool = k == "pillar" and who in ["ink", "thread", "rift"]      # stamps down on the spot instead of rolling in
	for ln in lanes:
		var w := MeshInstance3D.new(); w.mesh = stage.plane; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color = Color(.42, .26, .82, 0.0) if k == "high" else Color(.85, .22, .25, 0.0)      # red: get off the ground or out of the lane; violet: get down
		m.render_priority = 3
		w.material_override = m; w.scale = Vector3(1.28, 1, 2.4 if drop else 9.0); w.position = Vector3(ln * LANE, .03, -.5 if drop else -3.2); stage.add_child(w)
		var tw := create_tween(); tw.tween_property(m, "albedo_color:a", .46, tele * .2); tw.tween_property(m, "albedo_color:a", .18, tele * .35); tw.tween_property(m, "albedo_color:a", .5, tele * .35); tw.tween_property(m, "albedo_color:a", 0.0, _fly() if drop else .5); tw.tween_callback(w.queue_free)
	if Save.lv("run") < 3 and (k in ["floor", "high"] or lane in lanes): _arrow(k, lanes, tele + _fly() * .55)
	var part: String = {low = "atk_low", floor = "atk_low", high = "atk_high", pillar = "atk_up"}[k]
	var asp := Data.tex(world, who + ":" + part).get_size().aspect(); var at: Array = lanes if k in ["low", "pillar"] else [0]
	var ns := []
	for ln in at:
		var n: MeshInstance3D = stage.card(who + ":" + part, 1.0, 0.0, {popup_on = 0.0, rob_amt = 0.0, melt = 1.0, fog_amt = 0.0}); stage.add_child(n)
		match k:
			"low": n.scale = Vector3(1.55, clampf(1.55 / asp, .62, .85), 1)
			"floor": n.scale = Vector3(4.6, clampf(4.6 / asp, .8, 1.0), 1)
			"high": n.scale = Vector3(4.7, clampf(4.7 / asp, 1.1, 2.0), 1)
			"pillar": n.scale = Vector3(minf(1.6, 3.6 * asp), 3.6, 1)
		if rng.randf() < .5 and k != "high": n.scale.x *= -1
		n.set_meta("x", ln * LANE); n.position = Vector3(ln * LANE, -9, -7.6); ns.append(n)
	atk.append({ns = ns, k = k, lanes = lanes, t = -tele, dur = _fly(), hit = false, drop = drop, sweep = k == "high" and who in ["ink", "thread", "rift"], sg = 1.0 if rng.randf() < .5 else -1.0, thud = false})
	Snd.sfx("whoosh" if who != "rift" else "charge", rng.randf_range(.8, 1.0), -3)
## A paper arrow shows the way out.
func _arrow(k: String, lanes: Array, secs: float) -> void:
	var d := Vector2(0, -1)
	if k == "high": d = Vector2(0, 1)
	elif k == "pillar" or (k == "low" and lanes.size() == 1 and rng.randf() < .5):
		for l in [lane + 1, lane - 1, lane + 2, lane - 2]: if absi(l) <= 1 and not l in lanes: d = Vector2(signi(l - lane), 0); break
	var a := UI.icon("arrow", 190); a.pivot_offset = Vector2(95, 95); a.rotation = d.angle() + PI * .5
	var p := stage.cam.unproject_position(Vector3(lane * LANE, 2.35, 0)) - Vector2(95, 95); p.x = clampf(p.x, 20, vs.x - 210); a.position = p; hud.add_child(a); UI.pop(a, .4, .2)
	var tw := a.create_tween(); tw.tween_interval(.2)
	for i in 3: tw.tween_property(a, "position", p + d * 34, secs / 6.0); tw.tween_property(a, "position", p, secs / 6.0)
	tw.tween_property(a, "modulate:a", 0.0, .15); tw.tween_callback(a.queue_free)
func _dodge(d: Vector2i) -> void:
	if d.x != 0: lane = clampi(lane + d.x, -1, 1); Snd.sfx("swipe", 1, -3)
	elif d.y < 0:
		if y <= 0: vy = 8.2; slide_t = 0; Snd.sfx("jump", 1, -3)
	elif y > .02: vy = -13.0; slide_t = .72
	else: slide_t = .72; Snd.sfx("slide", rng.randf_range(.95, 1.05), -3)
func _move_attack(a: Dictionary, dt: float) -> void:
	a.t += dt; var k: float = a.t / a.dur; var c := clampf(k, 0, 1.45); var bob := absf(sin(time * 9.0)) * .08
	for n in a.ns:
		var hx: float = n.get_meta("x"); var pos := Vector3(hx, 0, lerpf(-7.6, .4, c))
		if k < 0: pos.y = lerpf(-n.scale.y - 1.0, 0.0, clampf(1.0 + k * a.dur / .4, 0, 1)) if a.k in ["low", "floor", "pillar"] else 9.0 + 8.0 * k
		if a.k in ["low", "floor"] and k >= 0: pos.y = bob
		if a.k == "high":
			pos.y = 1.12 + bob * .5 + (4.0 * minf(1.0, -k) if k < 0 else 0.0)
			if a.sweep: pos = Vector3(a.sg * 8.5 * pow(clampf(1.0 - k, 0, 1), 1.3) - a.sg * maxf(0, k - 1.0) * 14.0, 1.12, lerpf(-3.4, -.05, clampf(k, 0, 1)))
		if a.drop:      # hangs over the spot, then comes down hard
			var h := 5.4 if k < .80 else lerpf(5.4, 0.0, clampf((k - .80) / .1, 0, 1)); if k > 1.12: h = (k - 1.12) * 16.0
			pos = Vector3(hx, h + (0.0 if k > .8 else bob * 3.0), -.05)
		n.position = pos
	if a.drop and k > .9 and not a.thud:
		a.thud = true; stage.cam_shake = .7; Snd.sfx("smash", .7, -3)
		for l in a.lanes: FX.scraps(stage, Vector3(l * LANE, .1, .1), FX.STORM if world == "rift" else FX.PAPER, 10, 3.0, .1, .6)
	if not a.hit and k > .885 and k < 1.0 and inv <= 0 and not over and a.lanes.any(func(l): return absf(l * LANE - x) < .8):
		var struck: bool = {low = y < .5, floor = y < .5, high = slide_t <= .02, pillar = true}[a.k]
		if struck: a.hit = true; _hurt()
	if k >= 1.42: for n in a.ns: n.queue_free()
func _hurt() -> void:
	hearts -= 1; inv = 1.4; stage.cam_shake = 1.0; Snd.sfx("hurt"); _layout()
	if OS.has_feature("ios"): Input.vibrate_handheld(60)
	if hearts <= 0:
		over = true; state = "dead"; Snd.sfx("lose"); Snd.music(""); stage.wave_to(0.0, 1.2)
		await get_tree().create_timer(1.5, false).timeout
		died.emit()
func _big(t: String, secs: float) -> void:
	var l := UI.label(t, 92, UI.CORAL, UI.bold(), 30); l.size = Vector2(vs.x, 130); l.position = Vector2(0, vs.y * .66); UI.fit(l, vs.x - 80); hud.add_child(l); UI.pop(l)
	var tw := l.create_tween(); tw.tween_interval(secs); tw.tween_property(l, "modulate:a", 0.0, .3); tw.tween_callback(l.queue_free)

# ------------------------------------------------------------------ winning
func _beaten() -> void:
	state = "freed"; Snd.sfx("win")
	create_tween().tween_property(desk, "modulate:a", 0.0, .3)
	if world == "rift": _name_round(); return
	over = true; stage.wave_to(1.06, 1.8); Snd.music(cfg.music)
	for i in 4:
		FX.scraps(stage, bhome + Vector3(rng.randf_range(-2, 2), bh * rng.randf_range(.3, .8), 1), FX.PAPER, 40, 7.0, .3, 1.8)
		await get_tree().create_timer(.22, false).timeout
	create_tween().tween_property(hero, "cheer", 1.0, .3)
	var ft := maxf(2.2, Snd.say("f_" + world))
	_big(cfg.freed, ft)
	await get_tree().create_timer(ft + .5, false).timeout
	finished.emit({thrown = thrown, best = best, power = best_p, log = log})
## The last word: the first one Rift stole.
func _name_round() -> void:
	naming = true; stage.wave_to(.8, 1.5)
	create_tween().tween_property(self, "rift_open", .55, 1.4)
	for t in tiles: t.queue_free()
	tiles.clear(); word.clear()
	Snd.say("name"); _big("One word is left. Spell your name!", 2.6)
	await get_tree().create_timer(2.0, false).timeout
	var a: Array = Array(Save.d.name.to_lower().split("")); 
	if a.size() < 2: a = ["h", "e", "r", "o"]
	var goal := "".join(a); var b := a.duplicate()
	for k in 12: b.shuffle(); if "".join(b) != goal: break
	for c in b: _new_tile(c)
	for t in tiles: _resize_tile(t); t.position = Vector2(vs.x * .5, vs.y + 80)
	btn_mix.hide(); btn_wolf.hide(); set_meta("goal", goal)
	_place(); create_tween().tween_property(desk, "modulate:a", 1.0, .3); state = "name"
func _check_name() -> void:
	if _text() != get_meta("goal"):
		Snd.sfx("nope"); _msg("Not quite. How do you spell your name?"); return
	state = "end"; over = true; Snd.sfx("good"); Snd.music("")
	for t in word: t.look("tile_gold")
	create_tween().tween_property(hero, "cheer", 1.0, .25)
	var tw := create_tween(); tw.tween_interval(.5)
	tw.tween_property(self, "sew", 1.05, 2.4); tw.tween_callback(func(): Snd.sfx("win"); stage.wave_to(1.0, 2.0))
	tw.tween_property(self, "rift_open", 0.0, .9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	for i in 8: get_tree().create_timer(.5 + i * .3, false).timeout.connect(func(): Snd.sfx("tile%d" % i))
	await tw.finished
	for i in 5:
		FX.scraps(stage, bhome + Vector3(rng.randf_range(-3, 3), bh * rng.randf_range(.3, .8), 1), FX.PAPER, 40, 8.0, .3, 2.0)
		await get_tree().create_timer(.2, false).timeout
	await get_tree().create_timer(.8, false).timeout
	finished.emit({thrown = thrown, best = best, power = best_p, log = log})

# ------------------------------------------------------------------ every frame
func _process(d: float) -> void:
	var dt := minf(d, .05) if not Main.args.has("fixed") else 1 / 60.0
	time += dt; stage.advance(dt, 0.0)
	power_l.modulate.a = 1.0 - msg.modulate.a if share else 1.0      # a message in the same place takes its turn
	knock = maxf(0, knock - dt * 3.2); flash = maxf(0, flash - dt * 4.5); inv = maxf(0, inv - dt)
	x = lerpf(x, lane * LANE, 1.0 - exp(-dt * 16.0))
	if vy != 0 or y > 0:
		y += vy * dt; vy -= 24 * dt
		if y <= 0: y = 0; vy = 0
	var rest := Vector2(-.78, .78) if vs.x < vs.y * .95 else Vector2(-2.35, 2.35)
	var act := state == "attack" or state == "dead"
	var hx := x if act else rest.x; hero.position.x = lerpf(hero.position.x, hx, 1.0 - exp(-dt * (12.0 if not act else 40.0)))
	slide_t = maxf(0, slide_t - dt); hero.slide = move_toward(hero.slide, 1.0 if slide_t > 0 else 0.0, dt * 9.0)
	if act:
		var rows := []
		for a in atk:
			var v: float = 8.0 / a.dur; var r := {dz = (a.dur * .94 - a.t) * v, k = {}}
			for l in a.lanes: r.k[l] = {low = "low", floor = "low", high = "hang", pillar = "pillar"}[a.k]
			if not a.hit: rows.append(r)
		wolf.dodge(dt, x, lane, rows, 8.0 / _fly())
	else:
		wolf.at = Vector3(lerpf(wolf.at.x, rest.y, 1.0 - exp(-dt * 7.0)), 0, .12); wolf.air = 0; wolf.up = 0; wolf.duck = 0; wolf.lean = 0
	wolf.position = Vector3(wolf.at.x, 0, wolf.at.z)
	hero.lean = clampf((hx - hero.position.x) * 1.1, -1, 1)
	hero.air = y; hero.vy = vy
	for p in [hero, wolf]:
		p.view = (stage.cam.global_position - p.global_position - Vector3(0, .8, 0)).normalized(); p.pose(dt)
		p.get_meta("blob").position.x = p.position.x
	hero.flash(.55 if inv > 0 and fmod(inv, .2) > .1 else 0.0)
	var off: Vector3 = boss.get_meta("off", Vector3.ZERO); var sc := bh * bscale
	var fl: float = sin(time * 1.2) * .16 if cfg.get("hover", false) else 0.0
	boss.scale = Vector3(sc * boss.get_meta("rt") * (1.0 + knock * .05), sc * (1.0 - knock * .05), 1)
	boss.position = bhome + off + Vector3(sin(time * 41.0) * .10 * knock, fl + bh * (1 - bscale) * .45, -knock * .5 + anger * .6)
	bm.set_shader_parameter("flash", flash * .32)
	if world == "rift":
		bm.set_shader_parameter("open", rift_open * lerpf(.72, 1.0, hp / max_hp)); bm.set_shader_parameter("anger", maxf(anger, rage * .6)); bm.set_shader_parameter("rage", rage); bm.set_shader_parameter("sew", sew); stage.back.material_override.set_shader_parameter("storm", rift_open * (.55 + .45 * rage)); bm.set_shader_parameter("eyes", clampf(rift_open * 1.4 - .4, 0, 1))
	else: bm.set_shader_parameter("burst", burst)
	for a in atk:
		_move_attack(a, dt)
	atk = atk.filter(func(a): return a.t / a.dur < 1.42)
	if state == "spell":
		idle_t += dt
		if Main.args.has("strike"): charge = charge_max; thrown = maxi(thrown, 1)
		if thrown > (2 if Save.lv("spell") == 0 else 0): charge += dt
		if charge > charge_max * .45 and not has_meta("warned"): set_meta("warned", true); _msg("When the purple line fills, %s strikes" % ("Rift" if world == "rift" else "it"), 2.6)
		if charge >= charge_max: _attack()
	bar.queue_redraw()
func _pill(a: float, b: float, y0: float, th: float, col: Color) -> void:
	bar.draw_circle(Vector2(a + th * .5, y0), th * .5, col, true, -1, true); bar.draw_circle(Vector2(b - th * .5, y0), th * .5, col, true, -1, true); bar.draw_rect(Rect2(a + th * .5, y0 - th * .5, b - a - th, th), col)
func _draw_bar() -> void:
	var w := bar.size.x; var h := 34.0; var f := clampf(show_hp / max_hp, 0, 1); var m := h * .5
	_pill(0, w, m + 5, h + 14, Color(.24, .13, .12, .28)); _pill(0, w, m, h + 14, UI.INK); _pill(4, w - 4, m, h + 6, Color("e9b44c")); _pill(8, w - 8, m, h - 2, Color("5a3330"))
	if f > .01:
		var e := maxf(8 + h, 8 + (w - 16) * f); _pill(8, e, m, h - 2, Color("d8463c")); _pill(18, e - 10, m - 7, 7, Color(1, .78, .68, .6))
	for i in range(1, int(max_hp)): bar.draw_line(Vector2(8 + (w - 16) * i / max_hp, m - 12), Vector2(8 + (w - 16) * i / max_hp, m + 12), Color(.24, .13, .12, .30), 3)
	var c := clampf(charge / charge_max, 0, 1)
	if c > 0 and state == "spell":
		var col := Color("7b4aa8").lerp(Color("e0483c"), smoothstep(.75, 1.0, c))
		_pill(14, w - 14, h + 26, 18, Color(.24, .13, .12, .55)); _pill(17, maxf(29, 17 + (w - 34) * c), h + 26, 12, col)
