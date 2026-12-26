class_name Screen extends Control
var kind := "title"; var data := {}; var main: Main
var vs := Vector2.ZERO; var a := Rect2(); var port := true; var born := true
var tab := int(Main.args.get("tab", "0")); var typed := ""; var step := int(Main.args.get("step", "0")); var scroll := 0.0
func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE if kind in ["title"] else MOUSE_FILTER_STOP
	if kind == "name": typed = Save.d.name
	rebuild()
func rebuild() -> void:
	for c in get_children(): c.queue_free()
	vs = get_viewport().get_visible_rect().size; a = UI.safe(get_viewport()); port = vs.x < vs.y
	call("_" + kind); born = false
func _fade(k := .55, col := Color("2a1524")) -> void:
	var c := ColorRect.new(); c.color = Color(col, k); c.mouse_filter = MOUSE_FILTER_IGNORE; c.size = vs; add_child(c)
func _paper() -> void:
	var t := TextureRect.new(); t.texture = Data.tex("paper", "path"); t.stretch_mode = TextureRect.STRETCH_TILE; t.size = vs; t.mouse_filter = MOUSE_FILTER_IGNORE; t.modulate = Color("fff3dd"); add_child(t)
func _put(n: Control, x: float, y: float, par: Control = self) -> Control: n.position = Vector2(x, y); par.add_child(n); return n
func _text(t: String, r: Rect2, fs: int, col := UI.INK, f: Font = null, out := 0, par: Control = self, wrap := false, cy := 0.0) -> Label:
	var l := UI.label(t, fs, col, f if f else UI.body(), out, UI.CREAM if col != UI.CREAM else UI.INK)
	if wrap: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.position = r.position; l.size = r.size; par.add_child(l)
	if not wrap: UI.fit(l, r.size.x)
	if cy > 0: UI.mid(l, cy)
	return l
func _backbtn(cb: Callable) -> void: _put(UI.round_btn("i_back", 118, cb), a.position.x, a.position.y)
func _coins() -> void:
	UI.coins(self, a.end.x - 6, a.position.y + 56, Save.d.coins)

# ------------------------------------------------------------------ title
func _title() -> void:
	var g := TextureRect.new(); var gt := GradientTexture2D.new(); var gr := Gradient.new(); gr.colors = PackedColorArray([Color(1, .96, .87, .80), Color(1, .96, .87, 0)]); gt.gradient = gr; gt.fill_to = Vector2(0, 1); g.texture = gt; g.size = Vector2(vs.x, vs.y * .46); g.mouse_filter = MOUSE_FILTER_IGNORE; g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; add_child(g)
	var tw := minf(vs.x - 40, 1000.0 if port else 980.0); var ty := a.position.y + (90.0 if port else 0.0)
	var c := Control.new(); c.size = Vector2(tw, 420); c.mouse_filter = MOUSE_FILTER_IGNORE; _put(c, (vs.x - tw) * .5, ty)
	# RIFT in cut-paper letters with one torn violet letter, then the ribbon
	var fs := int(tw * (.31 if port else .25)); var word := "RIFT"; var f := UI.TITLE; var tot := 0.0
	for ch in word: tot += f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 14
	var x := (tw - tot) * .5
	for i in 4:
		var w := f.get_string_size(word[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var h := Control.new(); h.mouse_filter = MOUSE_FILTER_IGNORE; h.size = Vector2(w, fs); h.position = Vector2(x, 0); c.add_child(h)
		for lay in [[Vector2(0, 12), Color(.25, .12, .16, .30), 26, Color(.25, .12, .16, .30)], [Vector2.ZERO, UI.CREAM, 30, UI.CREAM], [Vector2.ZERO, [Color("c94a3a"), Color("6b3f99"), Color("1f7f86"), Color("e0982a")][i], 0, UI.CREAM]]:
			var l := UI.label(word[i], fs, lay[1], f, lay[2], lay[3]); l.position = lay[0] - Vector2(20, 0); l.size = Vector2(w + 40, fs * 1.1); h.add_child(l)
		x += w + 14; h.pivot_offset = Vector2(w * .5, fs); h.rotation = [-.05, .02, -.015, .05][i]
		if born: UI.pop(h, .3, .5, .15 + i * .08)
	var rb := UI.ribbon("and the Storybook of Life", tw * (.92 if port else .74)); _put(rb, (tw - rb.size.x) * .5, fs * 1.10, c)
	if born: UI.pop(rb, .6, .4, .55)
	var by := a.end.y - 170.0; var pw := minf(560.0, a.size.x - 40)
	var play := UI.button("Play" if Save.d.name == "" else "Carry on, %s" % Save.d.name.capitalize(), "gold", Vector2(pw, 170), func(): main.go("name") if Save.d.name == "" else main.go("map" if Save.d.intro or Save.d.howto or Save.d.unlocked > 0 else "story"), 72)
	var names := ["i_cape", "i_book", "i_gear"]; var to := ["shop", "book", "settings"]
	if port:
		_put(play, (vs.x - pw) * .5, by - 190)
		for i in 3: _put(UI.round_btn(names[i], 146, func(): main.go(to[i], {from = "title"})), vs.x * .5 - 73 + (i - 1) * 190, by + 6)
	else:
		_put(play, (vs.x - pw) * .5, by)
		for i in 3: _put(UI.round_btn(names[i], 138, func(): main.go(to[i], {from = "title"})), a.end.x - 138 - (2 - i) * 0, a.end.y - 138 - (2 - i) * 158)
	if born:
		UI.pop(play, .6, .45, .7); play.create_tween().set_loops().tween_interval(9)

# ------------------------------------------------------------------ who is the hero?
func _name() -> void:
	var w := minf(vs.x - 40, 1040.0 if port else 860.0); var h := a.size.y * (.63 if port else 1.0)
	var p := UI.panel(Vector2(w, h)); _put(p, (vs.x - w) * .5 if port else a.end.x - w, a.end.y - h if port else a.position.y)
	var head := _text("Who is the hero of this story?", Rect2(50, 48, w - 100, 74), 54, UI.INK, UI.bold(), 0, p); head.name = "head"
	var hs := 170.0 if port else 150.0
	for i in 2:
		var b := UI.round_btn("round", hs, func(): Save.d.girl = i == 1; main.back.dress(); rebuild(), "round_gold" if int(Save.d.girl) == i else "round")
		b.pic.texture = Data.tex("paper", "hero/head_girl" if i else "hero/head"); b.pic.size = Vector2(hs, hs) * .8; b.pic.position = Vector2(hs, hs) * .1 - Vector2(0, 4)
		_put(b, w * .5 - hs - 14 + i * (hs + 28), 126, p)
	var y := 126 + hs + 10; var n := 10; var ss := minf(92.0, (w - 120) / n)
	for i in n:
		var on := i < typed.length()
		if on: _put(_tile(typed[i], ss), (w - ss * maxi(typed.length(), 1)) * .5 + i * ss, y, p)
	if typed == "": _text("Tap the letters of your name", Rect2(50, y, w - 100, ss), 44, Color(UI.INK, .6), null, 0, p)
	y += ss + 16
	var cols := (9 if vs.y < vs.x * 1.6 else 6) if port else 7; var ks := minf((w - 110) / cols - 8, (h - y - 175) / ceilf(27.0 / cols) - 8); var x0 := (w - cols * (ks + 8) + 8) * .5
	for i in 26:
		var ch := char(97 + i); var r := i / cols; var c := i % cols; var off := (ks + 8) * .5 * (1 if r == 3 else 0) * 0
		var t := KeyTile.new(); t.setup(ch, ks, func(): if typed.length() < 10: typed += ch; Snd.sfx("tile%d" % mini(typed.length(), 8)); rebuild())
		_put(t, x0 + c * (ks + 8) + off, y + r * (ks + 8), p)
	var del := UI.round_btn("i_back", ks, func(): typed = typed.left(-1); rebuild()); _put(del, x0 + (cols - 1) * (ks + 8), y + (ceili(27.0 / cols) - 1) * (ks + 8), p)
	var ok := UI.button("That's me!", "gold", Vector2(430, 130), func():
		if not Words.name_ok(typed): Snd.sfx("nope"); head.text = "Try another name"; return
		Save.d.name = typed; Save.put(); main.go("story" if not Save.d.intro else data.get("from", "map")), 54); ok.disabled = typed.length() < 2; _put(ok, (w - 430) * .5, h - 165, p)
func _tile(ch: String, s: float, tex := "tile_gold") -> Control:
	var c := Control.new(); c.size = Vector2(s, s); c.mouse_filter = MOUSE_FILTER_IGNORE; c.add_child(UI.icon(tex, s))
	var l := UI.label(ch.to_upper(), int(s * .58), UI.INK, UI.bold()); l.size.x = s; UI.mid(l, s * .485); c.add_child(l); return c

# ------------------------------------------------------------------ the story
const STORY := [["home", "Once, every word in the world lived in one great book: the Storybook of Life."], ["storm", "Then came a storm called Rift. It tore the page, and stole the words away."], ["blank", "With every stolen word, the world lost its magic, its people, and its colour."], ["name", "Rift even stole your name."], ["go", "But you still have your brave heart, and your loyal wolf. Turn the page, and win the words back!"]]
func _picture(tex: String, r: Rect2, par: Control = self) -> Control:
	var c := Control.new(); c.clip_contents = true; c.position = r.position; c.size = r.size; c.mouse_filter = MOUSE_FILTER_IGNORE; par.add_child(c)
	var t := TextureRect.new(); t.texture = Data.tex("story", tex); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; t.size = r.size; t.pivot_offset = r.size * .5; t.mouse_filter = MOUSE_FILTER_IGNORE; c.add_child(t)
	t.create_tween().tween_property(t, "scale", Vector2(1.10, 1.10), 9.0).from(Vector2.ONE)
	return c
func _story() -> void:
	var s: Array = STORY[step]; _paper()
	var th := 330.0 if port else 230.0
	var pr := Rect2(24, 24, vs.x - 48, vs.y - th - a.position.y * 0 - (vs.y - a.end.y) - 24)
	if s[0] == "name":
		var c := _picture("blank", pr); var dark := ColorRect.new(); dark.color = Color(.16, .07, .24, .55); dark.size = pr.size; c.add_child(dark)
		var nm: String = Save.d.name.to_upper(); var ts := minf(170.0, (pr.size.x - 60) / maxi(nm.length(), 1))
		for i in nm.length():
			var t := _tile(nm[i], ts); _put(t, pr.size.x * .5 + (i - nm.length() * .5) * ts, pr.size.y * .5 - ts * .5, c); t.pivot_offset = Vector2(ts, ts) * .5
			var tw := t.create_tween(); tw.tween_interval(1.5 + i * .16); tw.tween_callback(func(): Snd.sfx("untile", .8 + i * .05))
			tw.tween_property(t, "position", Vector2(pr.size.x * .5, -200), .9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN); tw.parallel().tween_property(t, "rotation", 6.0, .9); tw.parallel().tween_property(t, "scale", Vector2(.2, .2), .9)
	else: _picture(s[0], pr)
	var fr := NinePatchRect.new(); fr.texture = UI.tx("panel"); fr.hide(); add_child(fr)
	var l := _text(s[1], Rect2(a.position.x + 20, pr.end.y + 8, a.size.x - 40 - (0 if port else 180), th - (120 if port else 40)), 50 if port else 46, UI.INK, UI.body(), 0, self, true)
	l.modulate.a = 0; l.create_tween().tween_property(l, "modulate:a", 1.0, .6).set_delay(.3)
	var n := UI.round_btn("i_play", 124, _next_story, "round_gold"); _put(n, a.end.x - 124, a.end.y - 124); n.create_tween().set_loops().tween_interval(5)
	if port: l.size.y = th - 140
	var len_ := Snd.say("intro%d" % step)
	if step == 1: Snd.sfx("thunder")
	if step == 3: get_tree().create_timer(1.4).timeout.connect(func(): Snd.sfx("tear"))
	set_meta("step", step)
	var my := step
	get_tree().create_timer(maxf(len_ + 1.0, 5.0)).timeout.connect(func(): if is_instance_valid(self) and step == my and not main.turning: _next_story())
func _next_story() -> void:
	if main.turning: return
	if step < STORY.size() - 1: main.turn(func(): step += 1; rebuild())
	else: Snd.hush(); Save.d.intro = true; Save.put(); main.turn(func(): main.run("paper"))

# ------------------------------------------------------------------ the map: five pages of the storybook
func _map() -> void:
	_paper(); _backbtn(func(): main.go("title")); _coins()
	_text("The Storybook of Life", Rect2(a.position.x + 130, a.position.y + 6, a.size.x - 440, 100), 58, UI.INK, UI.TITLE)
	var cw := minf(a.size.x, 820.0); _put(UI.button("Challenge: " + chosen(), "teal", Vector2(cw, 100), func(): main.go("challenge", {from = "map"}), 40), (vs.x - cw) * .5, a.position.y + 128)
	var top := a.position.y + 246; var H := a.end.y - top; var n := 5; var g := 18.0
	for i in n:
		var w: String = Data.ORDER[i]; var c := Data.w(w); var open: bool = i <= Save.d.unlocked; var done: bool = w in Save.d.cleared
		var r := Rect2(a.position.x, top + i * (H + g) / n, a.size.x, (H + g) / n - g) if port else Rect2(a.position.x + i * (a.size.x + g) / n, top, (a.size.x + g) / n - g, H)
		var b := PageCard.new(); b.size = r.size; b.setup(w, c, open, done, port, i)
		b.pressed.connect(func(): if open: main.turn(func(): main.run(w)))
		_put(b, r.position.x, r.position.y)
		if born: UI.pop(b, .85, .35, .08 * i)

# ------------------------------------------------------------------ choose your own challenge
const LEVELS := ["Gentle", "Steady", "Brave", "Heroic"]
const DIALS := [
	["Running", "run", ["Slower, with more room to dodge and more time to catch creatures.", "A lively run. Bosses throw a mix of things at you.", "Faster and longer, with less time to catch creatures.", "Very fast, very long, and bosses throw more at you."]],
	["Spelling", "spell", ["Weaker bosses that wait longer before they strike.", "Every word counts. Bosses strike now and then.", "Stronger bosses. Three-letter words only hit half as hard.", "The toughest bosses. Three-letter words barely tap them."]]]
static func chosen() -> String:
	var r: String = LEVELS[Save.lv("run")]; var s: String = LEVELS[Save.lv("spell")]
	return r if r == s else "%s running, %s spelling" % [r, s.to_lower()]
func _challenge() -> void:
	var from: String = data.get("from", "map"); var over := from in ["pause", "lose"]
	if over: _fade(.7)
	else: _paper()
	var w := minf(vs.x - 40, 1000.0); var h := 1000.0; var p := UI.panel(Vector2(w, h)); _put(p, (vs.x - w) * .5, (vs.y - h) * .5)
	_text("Choose your own challenge", Rect2(70, 44, w - 140, 80), 58, UI.INK, UI.TITLE, 0, p)
	_text("Change it whenever you like. You keep everything you have won.", Rect2(70, 122, w - 140, 46), 34, UI.INK, null, 0, p)
	var y := 192.0; var bw := (w - 116) / 4.0
	for d in DIALS:
		_text(d[0], Rect2(70, y, w - 140, 60), 48, UI.INK, UI.bold(), 0, p)
		for i in 4:
			var b := UI.button(LEVELS[i], "gold" if Save.lv(d[1]) == i else "cream", Vector2(bw - 8, 124), func():
				Save.d[d[1] + "_lv"] = i; Save.put()
				if over and main.scene and not main.scene.over: main.scene.retune()
				rebuild(), 44); _put(b, 58 + i * bw + 4, y + 66, p)
		_text(d[2][Save.lv(d[1])], Rect2(70, y + 196, w - 140, 54), 36, UI.INK, null, 0, p); y += 280
	_text("Bonus for each boss you beat: +%d coins" % Save.bonus() if Save.bonus() else "Brave and Heroic earn bonus coins from every boss", Rect2(70, y - 4, w - 140, 50), 36, UI.CORAL if Save.bonus() else UI.INK, UI.bold(), 0, p)
	_put(UI.button("Ready", "gold", Vector2(minf(w - 130, 520), 130), func():
		if over: main.overlay(from, {at = data.get("at", "run"), again = true})
		else: main.go(from), 58), (w - minf(w - 130, 520)) * .5, h - 192, p)

# ------------------------------------------------------------------ wardrobe and wolf
func _shop() -> void:
	if main.back: main.back.hero.bare = tab == 3
	_backbtn(func(): _leave()); _coins()
	var w := vs.x - 32 if port else minf(860.0, vs.x * .56); var h := a.size.y * .56 if port else a.size.y - 130.0
	var p := UI.panel(Vector2(w, h)); _put(p, 16 if port else a.end.x - w, a.end.y - h)
	var tabs := [["Wolf", "i_paw"], ["Hats", "i_cape"], ["Capes", "i_cape"], ["Tunic", "i_cape"]]; var tw := (w - 90) / 4.0
	for i in 4:
		var b := UI.button(tabs[i][0], "gold" if tab == i else "cream", Vector2(tw - 8, 106), func(): tab = i; rebuild(), 42); _put(b, 45 + i * tw, 52, p)
	var y := 172.0; var list: Array = [Data.WOLF, Data.HATS, Data.CAPES, Data.TUNICS][tab]; var rh := minf(210.0, (h - y - 58) / list.size())
	for i in list.size():
		var it: Array = list[i]
		var own: bool; var on: bool; var cost: int; var label := ""; var tex: Texture2D; var sub := ""
		if tab == 0:
			own = Save.d.wolf >= i; on = Save.d.wolf == i; cost = it[1]; label = it[0]; sub = it[2]; tex = Data.tex("paper", "wolf/" + ["head_pup", "head", "head_storm"][i])
		else:
			own = it[0] in Save.d.owned or it[2] == 0; on = Save.d[["", "hat", "cape", "tunic"][tab]] == it[0]; cost = it[2]; label = it[1]
			tex = Data.tex("paper", "hero/" + ("torso" if tab == 3 else (it[0] if it[0] != "hat_none" else ("head_girl" if Save.d.girl else "head"))))
		var pw := minf(rh, 150.0)
		var ph := UI.pic(tex, Vector2(pw, pw) * .92); _put(ph, 52, y + (rh - pw * .92) * .5, p)
		if tab == 3 and i > 0: ph.material = _tint(it[3])
		var bw := 214.0; var bx := w - 60 - bw
		var l := _text(label, Rect2(64 + pw, y + (4.0 if sub != "" else 0.0), bx - pw - 78, rh * (.38 if sub != "" else .95)), 48, UI.INK, UI.bold(), 0, p); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		if sub == "": UI.mid(l, y + rh * .5 - 4)
		if sub != "":
			var s := _text(sub, Rect2(64 + pw, y + rh * .40, bx - pw - 78, rh * .58), 36, UI.INK, null, 0, p, true); s.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; s.vertical_alignment = VERTICAL_ALIGNMENT_TOP; s.add_theme_constant_override("line_spacing", -6)
		var bh := minf(100.0, rh - 14)
		if on: _put(UI.icon("i_check", bh), bx + (bw - bh) * .5, y + (rh - bh) * .5, p)
		elif own and tab == 0: _put(UI.icon("i_check", bh * .7), bx + (bw - bh * .7) * .5, y + (rh - bh * .7) * .5, p)
		else:
			var lockd: bool = tab == 0 and Save.d.wolf < i - 1
			var b := UI.button("Wear" if own else str(cost), "teal" if own else "gold", Vector2(bw, bh), func(): _buy(it, own, cost, i), 44, "" if own else "coin")
			b.disabled = lockd or (not own and Save.d.coins < cost); b.sound = "swipe" if own else "buy"; _put(b, bx, y + (rh - bh) * .5, p)
		y += rh
func _tint(c: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = Screen.tint_shader(); m.set_shader_parameter("tint", c); return m
static var _ts: Shader
static func tint_shader() -> Shader:
	if _ts == null: _ts = Shader.new(); _ts.code = "shader_type canvas_item; uniform vec4 tint : source_color; void fragment(){ vec4 c = texture(TEXTURE, UV); float k = smoothstep(.02,.12,min(c.g,c.b)-c.r); c.rgb = mix(c.rgb, tint.rgb*dot(c.rgb,vec3(.3,.59,.11))*2.4, k); COLOR = c; }"
	return _ts
func _buy(it: Array, own: bool, cost: int, i: int) -> void:
	if not own:
		if Save.d.coins < cost: return
		Save.d.coins -= cost
		if tab > 0: Save.d.owned.append(it[0])
	if tab == 0:
		Save.d.wolf = i; Snd.sfx("howl")
	else: Save.d[["", "hat", "cape", "tunic"][tab]] = it[0]
	Save.put()
	if main.back:
		main.back.dress()
		var at: Vector3 = (main.back.wolf if tab == 0 else main.back.hero).position + Vector3(0, .9, .4)
		FX.scraps(main.back.stage, at, FX.GOLDS if tab == 0 else FX.PAPER, 34, 3.5, .1, 1.0)
	rebuild()
func _leave() -> void:
	match data.get("from", "title"):
		"camp": main.go("camp", data.camp)
		"pause": main.go("title")
		var f: main.go(f)

# ------------------------------------------------------------------ the page before the boss
func _camp() -> void:
	var bag: Array = data.bag; _coins(); var c := Data.w(data.world)
	var w := vs.x - 32 if port else minf(860.0, vs.x * .56)
	var per := 9; var s := minf(88.0, (w - 140) / per); var n := mini(bag.size(), 18); var rows := ceili(n / float(per)); var grow: bool = Save.d.wolf < 2
	var h := 210.0 + rows * s + 30 + (66 if grow else 0) + 150 + 124 + 74; var p := UI.panel(Vector2(w, h)); _put(p, 16 if port else a.end.x - w, a.end.y - h if port else maxf(a.position.y + 120, (vs.y - h) * .5 + 30))
	_text(c.boss + " is on the next page", Rect2(80, 66, w - 160, 70), 54, UI.INK, UI.bold(), 0, p)
	_text("The letters you won" if bag.size() else "No creatures this time, but you still have everyday letters", Rect2(80, 136, w - 160, 50), 36, UI.INK, null, 0, p)
	var y := 206.0
	for i in n:
		var row := i / per; var cnt := mini(per, n - row * per)
		var t := _tile(bag[i], s, "tile"); _put(t, (w - cnt * s) * .5 + (i % per) * s, y + row * s, p)
		if born: UI.pop(t, .2, .3, .5 + i * .04)
	var next: int = Save.d.wolf + 1
	if next < 3:
		var can: bool = Save.d.coins >= Data.WOLF[next][1]
		_text("Your wolf is ready to grow!" if can else "The wolf grows for %d coins" % Data.WOLF[next][1], Rect2(80, h - 424, w - 160, 50), 38, UI.CORAL if can else UI.INK, UI.bold(), 0, p)
	var bw := (w - 160) * .5
	_put(UI.button("Wolf and clothes", "teal", Vector2(bw, 130), func(): main.go("shop", {from = "camp", camp = data, world = data.world}), 40), 70, h - 352, p)
	_put(UI.button("Creatures", "teal", Vector2(bw, 130), func(): main.go("book", {from = "camp", camp = data}), 40), 90 + bw, h - 352, p)
	_put(UI.button("Turn the page", "gold", Vector2(w - 140, 128), func(): main.turn(func(): main.boss(data.world, bag)), 56), 70, h - 204, p)

# ------------------------------------------------------------------ creature book
func _book() -> void:
	_paper(); _backbtn(func(): _leave()); var found: int = Save.d.book.size()
	_text("Creature Book", Rect2(a.position.x + 130, a.position.y + 2, a.size.x - 260, 74), 58, UI.INK, UI.TITLE); _text("%d of %d" % [found, Data.TOTAL_CREATURES], Rect2(a.position.x + 130, a.position.y + 74, a.size.x - 260, 44), 36)
	var top := a.position.y + 140; var H := a.end.y - top; var cols := 4 if port else 7; var rh := H / (5.0 if port else 3.0)
	var fs := 32      # one size for all, small enough for the longest word
	for w in Data.ORDER: for n in Data.w(w).creatures: for part in n.split(" "):
		while UI.bold().get_string_size(part, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > a.size.x / cols - 12: fs -= 1
	for i in 5:
		var w: String = Data.ORDER[i]; var c := Data.w(w)
		for k in 4:
			var key := "%s_%d" % [w, k]; var got: bool = Save.d.book.has(key); var cw := a.size.x / cols; var j := i * 4 + k; var px := a.position.x + (j % cols) * cw + (cw * .5 if not port and j >= 14 else 0.0); var py := top + (j / cols) * rh
			var ph := rh - 82.0; var pn := UI.panel(Vector2(cw - 10, ph) / .6, "panel"); pn.scale = Vector2(.6, .6); pn.mouse_filter = MOUSE_FILTER_IGNORE; _put(pn, px + 5, py)
			var many: bool = got and int(Save.d.book[key]) > 1      # the count gets its own corner, beside or above the picture
			var room := Vector2.ZERO if not many else (Vector2(54, 0) if cw > ph else Vector2(0, 36))
			var pic := UI.pic(Data.tex(w, "cr_%d" % k), Vector2(cw - 72 - room.x, ph - 72 - room.y)); _put(pic, px + 36, py + 34 + room.y)
			if not got: pic.modulate = Color(.30, .20, .24, .22)
			# the name stands under its card, where long ones have room for two lines
			var nl := _text(c.creatures[k] if got else "?", Rect2(px + 4, py + ph - 2, cw - 8, 68), fs, UI.INK, UI.bold(), 0, self, true); nl.vertical_alignment = VERTICAL_ALIGNMENT_TOP; nl.add_theme_constant_override("line_spacing", -7)
			if many: _text("×%d" % Save.d.book[key], Rect2(px + cw - 130, py + 36, 84, 44), 32, UI.CORAL, UI.bold(), 14).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

# ------------------------------------------------------------------ settings
func _settings() -> void:
	_paper(); _backbtn(func(): _leave()); _text("Settings", Rect2(a.position.x + 130, a.position.y + 6, a.size.x - 260, 100), 62, UI.INK, UI.TITLE)
	var w := minf(vs.x - 40, 900); var rows := [["Music", "music"], ["Sounds", "sfx"], ["Story voice", "voice"]]; var y := a.position.y + 150; var x := (vs.x - w) * .5
	var rh := minf(140.0, (a.end.y - y - 250) / 7.0)
	_put(UI.panel(Vector2(w, rh * 7 + 230)), x, y - 10); x += 58; w -= 116; y += 50
	for r in rows:
		var on: bool = Save.d[r[1]] > .01
		var l := _text(r[0], Rect2(x + 10, y, w - 300, rh * .9), 50, UI.INK, UI.bold(), 0, self, false, y + (rh - 24) * .47); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_put(UI.button("On" if on else "Off", "gold" if on else "cream", Vector2(230, rh - 24), func(): Save.d[r[1]] = 0.0 if on else 1.0; Save.put(); rebuild(), 48), x + w - 240, y); y += rh
	var cl := _text("Challenge: " + chosen(), Rect2(x + 10, y, w - 300, rh * .9), 50, UI.INK, UI.bold(), 0, self, false, y + (rh - 24) * .47); cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_put(UI.button("Change", "teal", Vector2(230, rh - 24), func(): main.go("challenge", {from = "settings"}), 44), x + w - 240, y); y += rh
	var hl := _text("How to play", Rect2(x + 10, y, w - 300, rh * .9), 50, UI.INK, UI.bold(), 0, self, false, y + (rh - 24) * .47); hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_put(UI.button("Read", "teal", Vector2(230, rh - 24), func(): main.go("help", {from = "settings"}), 44), x + w - 240, y); y += rh
	var nm := _text("Hero: " + (Save.d.name.capitalize() if Save.d.name != "" else "not named yet"), Rect2(x + 10, y, w - 300, rh * .9), 50, UI.INK, UI.bold(), 0, self, false, y + (rh - 24) * .47); nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_put(UI.button("Change", "teal", Vector2(230, rh - 24), func(): main.go("name", {from = "settings"}), 44), x + w - 240, y); y += rh
	var cr := _text("Credits", Rect2(x + 10, y, w - 300, rh * .9), 50, UI.INK, UI.bold(), 0, self, false, y + (rh - 24) * .47); cr.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_put(UI.button("Read", "teal", Vector2(230, rh - 24), func(): main.go("credits"), 44), x + w - 240, y); y += rh + 6
	var sure: bool = get_meta("sure", false)
	_put(UI.button("Tap again to erase everything" if sure else "Start the story again", "coral" if sure else "brown", Vector2(w, 120), func():
		if not sure: set_meta("sure", true); rebuild()
		else: Save.reset(); main.go("title"), 44), x, y)

const CREDITS := [
	["Pictures", "Made with OpenAI image generation"],
	["Music and voices", "Made with ElevenLabs and Eleven Music"],
	["Word meanings", "WordNet 3.1, Princeton University"],
	["Lettering", "Libre Franklin, Marcellus and Newsreader"],
	["Made with", "Godot Engine"]]
func _credits() -> void:
	_paper(); var w := minf(vs.x - 40, 1000.0); var h := minf(a.size.y, 1240.0); var p := UI.panel(Vector2(w, h)); _put(p, (vs.x - w) * .5, (vs.y - h) * .5)
	_text("Credits" if step == 0 else "Licences", Rect2(80, 52, w - 160, 80), 60, UI.INK, UI.TITLE, 0, p)
	if step == 0:
		_text("Game concept and gameplay design by E.A.", Rect2(70, 140, w - 140, 80), 46, UI.CORAL, UI.bold(), 0, p)
		var y := 240.0; var rh := (h - 240 - 196) / CREDITS.size()
		for c in CREDITS:
			_text(c[0], Rect2(70, y, w - 140, rh * .45), 40, UI.INK, UI.bold(), 0, p)
			_text(c[1], Rect2(70, y + rh * .42, w - 140, rh * .42), 34, UI.INK, null, 0, p); y += rh
	else:
		var sc := ScrollContainer.new(); sc.size = Vector2(w - 140, h - 136 - 196); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; _put(sc, 70, 136, p)
		var box := VBoxContainer.new(); box.size_flags_horizontal = SIZE_EXPAND_FILL; box.mouse_filter = MOUSE_FILTER_PASS; box.add_theme_constant_override("separation", 18); sc.add_child(box)
		for t in _licences():
			var l := UI.label(t, 26, UI.INK, UI.body()); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; l.mouse_filter = MOUSE_FILTER_PASS; box.add_child(l)
	var bw := (w - 150) * .5
	_put(UI.button("Licences" if step == 0 else "Credits", "teal", Vector2(bw, 124), func(): step = 1 - step; rebuild(), 46), 65, h - 176, p)
	_put(UI.button("Done", "gold", Vector2(bw, 124), func(): main.go("settings"), 50), 85 + bw, h - 176, p)
## The notices that the word list, the fonts, the engine and the parts inside it ask to have shown.
static func _licences() -> Array:
	var out := []
	for f in ["words/WORDNET-LICENSE", "fonts/LibreFranklin-OFL", "fonts/Marcellus-OFL", "fonts/Newsreader-OFL"]: out.append(FileAccess.get_file_as_string("res://%s.txt" % f).strip_edges())
	out.append("Godot Engine\n\n" + Engine.get_license_text().strip_edges())
	for c in Engine.get_copyright_info():
		var s: String = c.name
		for k in c.parts: s += "\n© " + "\n© ".join(k.copyright) + "\nLicence: " + k.license
		out.append(s)
	var all := Engine.get_license_info()
	for k in all: out.append(k + "\n\n" + all[k].strip_edges())
	return out

# ------------------------------------------------------------------ overlays during play
func _pause() -> void:
	_fade(); var w := minf(vs.x - 120, 720.0); var h := 950.0; var p := UI.panel(Vector2(w, h)); _put(p, (vs.x - w) * .5, (vs.y - h) * .5)
	_text("The page is holding still", Rect2(84, 60, w - 168, 80), 54, UI.INK, UI.TITLE, 0, p)
	_put(UI.button("Keep going", "gold", Vector2(w - 130, 140), func(): main.resume_game(), 60), 65, 146, p)
	var y := 296.0
	for b in [["Change the challenge", "teal", func(): main.overlay("challenge", {from = "pause"})], ["How to play", "teal", func(): main.overlay("help", {from = "pause"})], ["Start this page again", "cream", func(): var wd := main.world; main.turn(func(): main.run(wd))], ["Back to the map", "cream", func(): main.go("map")]]:
		_put(UI.button(b[0], b[1], Vector2(w - 130, 104), b[2], 44), 65, y, p); y += 113
	var x := w * .5 - 170
	for k in [["i_music", "music"], ["i_sound", "sfx"], ["i_voice", "voice"]]:
		var b := UI.round_btn(k[0], 104, func(): Save.d[k[1]] = 0.0 if Save.d[k[1]] > .01 else 1.0; Save.put(); rebuild()); b.modulate.a = 1.0 if Save.d[k[1]] > .01 else .42; _put(b, x, 760, p); x += 118
func _lose() -> void:
	_fade(.5); _coins()
	if born and not data.has("again"): Snd.say("lose")
	if main.scene: main.scene.box.hide()
	var at: String = data.at; var cost := 50 if at == "run" else 60; var w := minf(vs.x - 80, 860.0); var h := 890.0
	var p := UI.panel(Vector2(w, h)); _put(p, (vs.x - w) * .5, (vs.y - h) * .5)
	_text("Every story can turn back a page", Rect2(84, 64, w - 168, 80), 54, UI.INK, UI.TITLE, 0, p)
	_text("Coins take you back to %s, with every letter you won." % ("the spot where you fell" if at == "run" else "the boss"), Rect2(84, 150, w - 168, 110), 40, UI.INK, null, 0, p, true)
	var can: bool = Save.d.coins >= cost; var wd := main.world
	var b := UI.button("Go back for %d" % cost, "gold", Vector2(w - 130, 150), func():
		Save.d.coins -= cost; Save.put(); var lr := main.last_run
		main.turn(func(): main.run(wd, lr) if at == "run" else main.boss(wd, lr.bag)), 58, "coin"); b.disabled = not can; b.sound = "buy"; _put(b, 65, 280, p)
	_put(UI.button("Start the page again, free", "teal", Vector2(w - 130, 130), func(): main.turn(func(): main.run(wd)), 46), 65, 452, p)
	_put(UI.button("Back to the map", "cream", Vector2(w - 130, 112), func(): main.go("map"), 42), 65, 712, p)
	_put(UI.button("Change the challenge", "teal", Vector2(w - 130, 118), func(): main.overlay("challenge", {from = "lose", at = at}), 46), 65, 586, p)

# ------------------------------------------------------------------ after a boss
func _result() -> void:
	var c := Data.w(data.world); _coins()
	var rb := UI.ribbon("Page saved!", minf(vs.x - 60, 860)); _put(rb, (vs.x - rb.size.x) * .5 if port else a.position.x, a.position.y + (110 if port else 10)); if born: UI.pop(rb)
	var up: bool = data.get("up", false); var w := vs.x - 32 if port else minf(860.0, vs.x * .56); var h := 740.0 + (60 if up else 0)
	var p := UI.panel(Vector2(w, h)); _put(p, 16 if port else a.end.x - w, a.end.y - h if port else maxf(a.position.y + 120, (vs.y - h) * .5 + 30))
	_text(c.freed, Rect2(80, 60, w - 160, 110), 42, UI.INK, UI.bold(), 0, p, true)
	var y := 180.0; var best: String = data.get("best", ""); _text("Your mightiest word", Rect2(60, y, w - 120, 44), 34, UI.INK, null, 0, p)
	var s := minf(96.0, (w - 120) / maxi(best.length(), 1))
	for i in best.length():
		var t := _tile(best[i], s); _put(t, (w - s * best.length()) * .5 + i * s, y + 48, p); if born: UI.pop(t, .2, .35, .5 + i * .06)
	y += 170
	_put(UI.icon("coin", 76), w * .5 - 240, y, p); _text("+%d" % data.get("coins", 0), Rect2(w * .5 - 156, y, 120, 76), 50, UI.INK, UI.bold(), 0, p, false, y + 36)
	_put(UI.icon("star", 76), w * .5 + 10, y, p); _text("Level %d" % Save.level(), Rect2(w * .5 + 92, y, 190, 76), 46, UI.INK, UI.bold(), 0, p, false, y + 36)
	var sp := Save.level_span(); var f := clampf((Save.d.xp - sp.x) / (sp.y - sp.x), 0, 1); y += 96
	var bar := Control.new(); bar.mouse_filter = MOUSE_FILTER_IGNORE; _put(bar, 110, y, p); bar.draw.connect(func(): bar.draw_line(Vector2(0, 14), Vector2(w - 220, 14), UI.INK, 30, true); bar.draw_line(Vector2(0, 14), Vector2(w - 220, 14), Color("efdcc0"), 20, true); bar.draw_line(Vector2(0, 14), Vector2((w - 220) * f, 14), Color("e8a92c"), 20, true))
	if data.get("up", false): _text("Level up!" + (" You have a new heart!" if Save.level() in [3, 6] else ""), Rect2(80, y + 40, w - 160, 50), 38, UI.CORAL, UI.bold(), 0, p)
	_put(UI.button("See your words", "gold", Vector2(w - 130, 140), func(): main.go("words", data), 58), 65, h - 204, p)

# ------------------------------------------------------------------ everyone is saved
const END := [["The words flew home, and everyone was saved.", "home"], ["The tear closed, and the colour came flooding back.", "saved"], ["And %s and the wolf walked back into their own story.", "saved"]]
func _end_next(last: bool) -> void:
	if last: main.go("title")
	else: main.turn(func(): step += 1; rebuild())
func _ending() -> void:
	_paper(); var th := 330.0 if port else 230.0; var pr := Rect2(24, 24, vs.x - 48, vs.y - th - (vs.y - a.end.y) - 24)
	var last := step == 2; var c := _picture("saved" if step else "home", pr)
	var e: String = END[step][0]
	if last: e = e % Save.d.name.capitalize()
	for i in 26:
		var t := _tile(char(97 + i), 74); _put(t, randf() * pr.size.x, pr.size.y + 80, c); var tw := t.create_tween().set_loops(); var x := randf() * pr.size.x
		tw.tween_interval(i * .13); tw.tween_property(t, "position", Vector2(x, -110), 5.0 + randf() * 3).from(Vector2(x + randf_range(-200, 200), pr.size.y + 80)); tw.parallel().tween_property(t, "rotation", randf_range(-4, 4), 5.0); t.modulate.a = .9
	Snd.say("end%d" % step)
	if last:
		var rb := UI.ribbon("The End", minf(vs.x - 100, 760)); _put(rb, (vs.x - rb.size.x) * .5, a.position.y + 40); UI.pop(rb, .4, .5, .4)
	_text(e if not last else e + "\nFrom an idea by a very brave young author.", Rect2(a.position.x + 20, pr.end.y + 8, a.size.x - 40 - (0 if port else 170), th - (130 if port else 40)), 48, UI.INK, UI.body(), 0, self, true)
	_put(UI.round_btn("i_play" if not last else "i_home", 124, func(): _end_next(last), "round_gold"), a.end.x - 124, a.end.y - 124)

# ------------------------------------------------------------------ every word you threw, what it means and how hard it hit
static func amount(h: float) -> String:
	var f := h - floorf(h); var t := "" if f < .1 else ("¼" if f < .3 else ("½" if f < .6 else "¾"))
	return (str(int(h)) if h >= 1 or t == "" else "") + t
func _words() -> void:
	var log: Array = data.get("log", []); _coins()
	var w := vs.x - 32 if port else minf(980.0, vs.x * .60); var h := a.size.y * (.66 if port else 1.0) - (0.0 if port else 110.0)
	var p := UI.panel(Vector2(w, h)); _put(p, 16 if port else a.end.x - w, a.end.y - h)
	_text("The words you threw", Rect2(80, 44, w - 160, 74), 56, UI.INK, UI.TITLE, 0, p)
	var tot := 0.0
	for l in log: tot += l[1]
	_text("%d words hit %s for %s altogether" % [log.size(), Data.w(data.world).boss, amount(tot)], Rect2(80, 112, w - 160, 44), 34, UI.INK, null, 0, p)
	var y0 := 166.0; var foot := 176.0; var rh := 128.0; var per := maxi(2, int((h - y0 - foot) / rh)); rh = (h - y0 - foot) / per
	var pages := maxi(1, ceili(log.size() / float(per))); step = clampi(step, 0, pages - 1)
	if not has_meta("mean"): set_meta("mean", Words.meanings(log.map(func(l): return l[0])))
	var mean: Dictionary = get_meta("mean"); var top := 0.0
	for l in log: top = maxf(top, l[1])
	for i in per:
		var k := step * per + i
		if k >= log.size(): break
		var e: Array = log[k]; var y := y0 + i * rh; var m: String = mean.get(e[0], "")
		var ln := ColorRect.new(); ln.color = Color(UI.INK, .16); ln.size = Vector2(w - 130, 2); ln.mouse_filter = MOUSE_FILTER_IGNORE; _put(ln, 65, y, p)
		var t := _text(e[0].to_upper(), Rect2(70, y + 8, w - 330, 50), 44, UI.CORAL if e[1] >= top and top > 1 else UI.INK, UI.bold(), 0, p); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var b := _text("hit for " + amount(e[1]), Rect2(w - 260, y + 8, 190, 50), 38, UI.TEAL, UI.bold(), 0, p); b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		if m.begins_with("("): m = "from %s: %s" % [m.get_slice(")", 0).substr(1), m.substr(m.find(")") + 2)]
		var d := _text(m if m != "" else "A real word, but my dictionary has no meaning for it.", Rect2(70, y + 56, w - 140, rh - 60), 31, UI.INK if m != "" else Color(UI.INK, .6), null, 0, p, true)
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; d.vertical_alignment = VERTICAL_ALIGNMENT_TOP; d.add_theme_constant_override("line_spacing", -6); d.max_lines_visible = 2
	if pages > 1:
		var bk := UI.round_btn("i_back", 118, func(): step -= 1; rebuild()); bk.disabled = step == 0; _put(bk, 60, h - 162, p)
		var fw := UI.round_btn("i_play", 118, func(): step += 1; rebuild()); fw.disabled = step >= pages - 1; _put(fw, 260, h - 162, p)
		_text("%d/%d" % [step + 1, pages], Rect2(180, h - 162, 78, 110), 36, UI.INK, UI.bold(), 0, p, false, h - 106)
	var nx := 400.0 if pages > 1 else 65.0
	_put(UI.button("Next page", "gold", Vector2(w - nx - 65, 126), func(): main.go("ending", data) if data.world == "rift" else main.go("map"), 52), nx, h - 168, p)

# ------------------------------------------------------------------ how to play, and what a howl is
const HOWL := ["Stuck for a word? Tap the wolf's howl.", "Your wolf looks through your letters, finds a real word, and lays it out for you. Then swipe up to throw it."]
static func howls() -> String: return "You can howl twice in every boss fight, because yours is a storm wolf." if Save.d.wolf >= 2 else "You can howl once in every boss fight. A storm wolf can howl twice."
func _howl() -> void:
	_fade(.6); var w := minf(vs.x - 60, 880.0); var h := 830.0; var p := UI.panel(Vector2(w, h)); _put(p, (vs.x - w) * .5, (vs.y - h) * .5)
	var ic := UI.icon("round_gold", 170); _put(ic, w * .5 - 85, 50, p); _put(UI.icon("i_howl", 170), w * .5 - 85, 46, p)
	_text("The wolf's howl", Rect2(80, 226, w - 160, 74), 58, UI.INK, UI.TITLE, 0, p)
	_text(HOWL[0], Rect2(80, 306, w - 160, 56), 44, UI.CORAL, UI.bold(), 0, p)
	_text(HOWL[1], Rect2(90, 366, w - 180, 160), 40, UI.INK, null, 0, p, true)
	_text(howls(), Rect2(90, 526, w - 180, 110), 38, UI.INK, UI.bold(), 0, p, true)
	_put(UI.button("Got it!", "gold", Vector2(minf(w - 130, 520), 130), func(): main.resume_game(), 58), (w - minf(w - 130, 520)) * .5, h - 188, p)
	if born: UI.pop(p, .8, .3)
func _help() -> void:
	var over: bool = data.get("from", "") == "pause"
	if over: _fade(.7)
	else: _paper()
	var pages := [
		["Running", [["arrow", 0.0, "Swipe up to jump low things and rips in the path."], ["arrow", PI, "Swipe down to slide under things that hang."], ["arrow", PI * .5, "Swipe sideways to step round tall things."], ["i_paw", 0.0, "Creatures carry stolen words. Swipe the arrows they show to win the word back, and some of its letters."]]],
		["Boss fights", [["i_up", 0.0, "Tap letters to spell a word, then swipe up to throw it. Longer and rarer words hit harder."], ["i_shuffle", 0.0, "Mixes your letters up, so you can see new words."], ["i_howl", 0.0, HOWL[0] + " " + HOWL[1] + " " + howls()], ["heart", 0.0, "When the purple line is full, the boss strikes. Jump, crouch or step aside. A hit pushes the purple back." + (" Three-letter words only tap, but push it back a lot." if Save.lv("spell") >= 2 else "")]]]]
	var w := minf(vs.x - 40, 1000.0); var h := minf(a.size.y, 1240.0); var p := UI.panel(Vector2(w, h)); _put(p, (vs.x - w) * .5, (vs.y - h) * .5)
	var pg: Array = pages[step]; _text(pg[0], Rect2(80, 40, w - 160, 80), 60, UI.INK, UI.TITLE, 0, p)
	var y := 136.0; var hs := [1.0, 1.0, 1.0, 1.0] if step == 0 else [1.0, .75, 1.55, 1.2]; var tot := 0.0
	for k in hs: tot += k
	for i in 4:
		var r: Array = pg[1][i]; var rh: float = (h - 136 - 196) * hs[i] / tot; var s := minf(130.0, rh - 10)
		if r[0].begins_with("i_"): _put(UI.icon("round", s), 70, y + (rh - s) * .5, p)
		var ic := UI.icon(r[0], s); ic.pivot_offset = Vector2(s, s) * .5; ic.rotation = r[1]; _put(ic, 70, y + (rh - s) * .5, p)
		var fs := 40
		while fs > 26 and UI.body().get_multiline_string_size(r[2], HORIZONTAL_ALIGNMENT_LEFT, w - 300, fs).y > rh - 6: fs -= 1
		var l := _text(r[2], Rect2(222, y, w - 296, rh), fs, UI.INK, null, 0, p, true); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; y += rh
	var bw := (w - 150) * .5
	_put(UI.button("Boss fights" if step == 0 else "Running", "teal", Vector2(bw, 124), func(): step = 1 - step; rebuild(), 46), 65, h - 176, p)
	_put(UI.button("Done", "gold", Vector2(bw, 124), func():
		if over: main.overlay("pause")
		else: main.go(data.get("from", "settings")), 50), 85 + bw, h - 176, p)
