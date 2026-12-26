extends Node
## Test driver: takes pictures and, with --bot, plays through real touch events.
var f := 0; var n := 0; var wait := 0.0; var log_t := 0.0; var t := 0.0
func _ready() -> void: process_mode = PROCESS_MODE_ALWAYS
func _process(dt: float) -> void:
	f += 1; t += dt; wait -= dt
	var a := Main.args
	if a.has("shot"):
		var from := int(a.get("from", "20")); var every := int(a.get("every", "10")); var count := int(a.get("n", "1"))
		if f >= from and (f - from) % every == 0 and n < count:
			var me := n; n += 1
			RenderingServer.force_draw(false)      # draws even when the window is covered
			get_viewport().get_texture().get_image().save_png("%s_%03d.png" % [a.shot, me])
			if me + 1 >= count: get_tree().quit()
	if a.has("praise") and Main.me.scene is BossScene: Main.me.scene.power_l.text = a.praise      # --praise=words : show this under the word
	if a.has("bot"): _play()
	if a.has("verify"):      # for CI: one world and its boss, start to finish
		if last.begins_with("words") and Main.me.world != "rift": print("FINISH in %.0f s, coins %d, wolf bumps %d, hurt %d" % [t, Save.d.coins, bumps, hurts]); get_tree().quit()
		elif t > 900: print("GAVE UP at ", last); get_tree().quit(1)
func swipe(d: Vector2) -> void:
	var c := get_viewport().get_visible_rect().size * Vector2(.5, .6); touch(c, true)
	drag(c + d * 30, d * 30); drag(c + d * 90, d * 60); touch(c + d * 90, false)
func touch(p: Vector2, on: bool) -> void:
	var e := InputEventScreenTouch.new(); e.position = _scr(p); e.pressed = on; e.index = 0; Input.parse_input_event(e)
func drag(p: Vector2, r: Vector2) -> void:
	var e := InputEventScreenDrag.new(); e.position = _scr(p); e.relative = r * _k(); e.index = 0; Input.parse_input_event(e)
func _k() -> float: return DisplayServer.window_get_size().x / get_viewport().get_visible_rect().size.x
func _scr(p: Vector2) -> Vector2: return p * _k()
func tap(p: Vector2) -> void: touch(p, true); touch(p, false)
func note(s: String) -> void: print("BOT %6.1f %s" % [t, s])
var bumps := 0; var hurts := 0; var _lb := 0; var _lh := 99
var _sh := 0; var last := ""; var falls := int(Main.args.get("fall", "0")); var boss_falls := int(Main.args.get("bossfall", "0"))
func _play() -> void:
	var m := Main.me; var s: Node = m.scene
	var now: String = (m.screen.kind if m.screen else "") + ("/" + s.state if s else "")
	if now != last: note(now + (" hp %d dist %d" % [s.hp, s.dist()] if s is RunScene else (" boss %.0f hearts %d" % [s.hp, s.hearts] if s is BossScene else ""))); last = now
	if s and "wolf" in s and is_instance_valid(s.wolf):
		var b: int = s.wolf.bumps; bumps += maxi(0, b - _lb); _lb = b
		var hh: int = s.hp if s is RunScene else s.hearts
		if hh < _lh: hurts += maxi(0, _lh - hh) if _lh < 90 else 0
		_lh = hh
	else: _lb = 0; _lh = 99
	if m.turning or wait > 0: return
	if m.screen and is_instance_valid(m.screen):
		wait = .8; _menu(m.screen); return
	if Main.args.has("shift") and s is BossScene and s.state == ["attack", "spell"][_sh % 2] and _sh < 40:      # --shift : keep pausing to change the challenge
		_sh += 1; get_tree().paused = true; var had: int = s.atk.size(); await get_tree().create_timer(3.0).timeout
		if s.atk.size() != had: print("PAUSE LEAK %d to %d" % [had, s.atk.size()])
		Save.d.spell_lv = [0, 3][_sh / 2 % 2]; Save.d.run_lv = Save.d.spell_lv; s.retune(); Main.me.resume_game(); wait = .5
		if s.state == "spell": note("useful at level %d: %d" % [Save.d.spell_lv, Words.easy_words(s._free_letters(), s.used).size()])
		return
	if s is RunScene: _run(s)
	elif s is BossScene: _boss(s)
func _btns(n_: Node, out: Array) -> Array:
	for c in n_.get_children():
		if c is PaperButton and not c.disabled and c.is_visible_in_tree(): out.append(c)
		_btns(c, out)
	return out
func _press(b: Control) -> void: tap(b.get_global_transform() * (b.size * .5))
func _menu(sc: Screen) -> void:
	var b := _btns(sc, [])
	if b.is_empty(): return
	match sc.kind:
		"title": _press(b[0])
		"name":
			if sc.typed.length() < 4:
				for k in b: if k is KeyTile and k.face.get_child(1).text == "LUNA"[sc.typed.length()]: _press(k); return
			else: _press(b[-1])
		"map":
			var c := b.filter(func(x): return x is PageCard); _press(c[mini(Save.d.unlocked, 4)])
		"story", "ending":
			if sc.kind == "ending" and sc.step == 2: note("ENDING REACHED coins %d level %d, wolf bumps %d, hurt %d" % [Save.d.coins, Save.level(), bumps, hurts]); get_tree().quit(); return
			_press(b[-1])
		"lose":
			if sc.data.at == "run": falls -= 1
			else: boss_falls -= 1
			if boss_falls <= 0: Main.args.erase("strike")
			note("LOST coins %d, last run %s" % [Save.d.coins, str(Main.me.last_run).left(160)]); _press(b[0])
		"pause": _press(b[0])
		_: _press(b[-1])
func _run(s: RunScene) -> void:
	if s.over: return
	if s.state == "catch":
		if not s.cr.done and s.cr.t > .5: swipe(Vector2(s.cr.seq[s.cr.i])); wait = .3
		return
	if falls > 0: return      # --fall=n : run into things until it has lost n times
	if s.tut_on != "": swipe(Vector2(s.tut[0][1])); wait = .2; return
	var rows := {}
	for o in s.obs:
		var dz: float = o.z - s.dist()
		if o.hit or dz < -.4 or dz > 11: continue
		if not rows.has(o.z): rows[o.z] = {-1: "", 0: "", 1: ""}
		if o.kind == "tear": for k in 3: rows[o.z][k - 1] = "tear"
		else: rows[o.z][o.lane] = o.kind
	if rows.is_empty(): return
	var q := maxf(1.0, s.speed / 11.0)      # act further ahead when running faster
	var z: float = rows.keys().min(); var r: Dictionary = rows[z]; var dz := z - s.dist()
	if r[s.lane] == "tall":
		for k in [0, 1, -1, 2, -2]:
			var l: int = s.lane + k
			if l >= -1 and l <= 1 and r[l] != "tall": swipe(Vector2(signi(k), 0)); wait = .12; return
	elif r[s.lane] in ["low", "tear"] and dz < 2.4 * q and dz > .8 and s.y <= 0: swipe(Vector2(0, -1)); wait = .3
	elif r[s.lane] == "hang" and dz < 2.8 * q and s.slide_t <= 0: swipe(Vector2(0, 1)); wait = .3
func _boss(s: BossScene) -> void:
	if s.over: return
	if s.state == "attack":
		if boss_falls > 0: return      # --bossfall=n : stand still and take the hits
		var nx := {}      # the next thing to arrive
		for a in s.atk: if a.t / a.dur < .97 and (nx.is_empty() or a.dur - a.t < nx.dur - nx.t): nx = a
		if nx.is_empty(): return
		var left: float = nx.dur * .94 - nx.t
		if nx.k in ["low", "pillar"]:
			if s.lane in nx.lanes and left < 1.0:
				for k in [-1, 1, -2, 2]: if absi(s.lane + k) <= 1 and not (s.lane + k) in nx.lanes: swipe(Vector2(signi(k), 0)); wait = .15; return
		elif nx.k == "floor" and left < .32 and s.y <= 0: swipe(Vector2(0, -1)); wait = .3
		elif nx.k == "high" and left < .36 and s.slide_t <= .1: swipe(Vector2(0, 1)); wait = .3
		return
	if s.state == "name":
		var g: String = s.get_meta("goal")
		if s.desk.modulate.a < .9: return      # the letters are still flying in
		if not g.begins_with(s._text()): tap(s.word[-1].position + Vector2(s.ts, s.ts) * .5); wait = .3; return
		if s.word.size() < g.length():
			for x in s.tiles: if x.ch == g[s.word.size()] and x not in s.word: tap(x.position + Vector2(s.ts, s.ts) * .5); wait = .3; return
		tap(s.btn_throw.position + s.btn_throw.size * .5); wait = 1.0; return
	if s.state != "spell" or s.desk.modulate.a < .9: return
	for x in s.tiles:
		if x.ink > 0:
			var c: Vector2 = x.position + Vector2(s.ts, s.ts) * .5; touch(c, true)
			for i in 14: drag(c + Vector2(40 if i % 2 else -40, 0), Vector2(80, 0))
			touch(c, false); wait = .2; return
	if not has_meta("plan") or not Words.can_make(get_meta("plan"), s._free_letters()) or s.used.has(get_meta("plan")):
		if s.word.size(): tap(s.word[-1].position + Vector2(s.ts, s.ts) * .5); wait = .15; return
		var e := Words.easy_words(s._free_letters(), s.used)
		if e.is_empty(): note("NO WORDS " + str(s._free_letters())); wait = 1; return
		e = e.filter(func(q): return q.length() <= (3 if Main.args.has("child") else 6)) if e.any(func(q): return q.length() <= 3) else e
		set_meta("plan", e[randi() % e.size()])
	var p: String = get_meta("plan"); var w := s._text()
	if not p.begins_with(w): tap(s.word[-1].position + Vector2(s.ts, s.ts) * .5); wait = .15; return
	if w == p:
		var c: Vector2 = s.word[0].position + Vector2(s.ts, s.ts) * .5; touch(c, true); drag(c + Vector2(0, -90), Vector2(0, -90)); drag(c + Vector2(0, -220), Vector2(0, -130)); touch(c + Vector2(0, -220), false)
		note("throws %s power %d, boss %.0f" % [w, Words.power(w, s.world), s.hp]); wait = .8; return
	for x in s.tiles: if x.ch == p[w.length()] and x not in s.word and x.usable(): tap(x.position + Vector2(s.ts, s.ts) * .5); wait = .22 if not Main.args.has("child") else (9.0 if Main.args.has("slow") else 2.0); return
