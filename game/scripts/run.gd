class_name RunScene extends Node
## One world: run, dodge, catch creatures, win the stolen words back.
var pad_tex: Texture2D = Data.tex("paper", "wolf/pad")     # held here so it outlives the draw call
signal finished(bag: Array)
signal died
signal paused
const LANE := 1.45
const G := 24.0
const JUMP := 8.2
var world := "paper"; var cfg := {}
var said: Control; var word_c: Control      # the message and the won word on screen
var stage: Stage; var hero: Hero; var wolf: Wolf
var hud: CanvasLayer; var box: Control
var swipe := Swipe.new()
var rng := RandomNumberGenerator.new()
var lane := 0; var x := 0.0; var y := 0.0; var vy := 0.0; var slide_t := 0.0; var queued := Vector2i.ZERO; var queued_t := 0.0
var rest := 0.0           # seconds until the wolf fetches another coin
var luck := {}            # how this run is laid out: how often each pattern comes
var events: Array = []    # {z, k, laid, told}
var gifts: Array = []     # places of the heart gifts
var fetched := 0; var laid_coins := 0
var hp := 3; var max_hp := 3; var inv := 0.0
var speed := 9.4; var slow := 1.0; var slow_to := 1.0
var state := "run"; var st := 0.0; var over := false
var obs: Array = []       # {z, lane, kind, n, b, hit}
var coins: Array = []     # {z, x, y, n, got}
var plan_z := 34.0; var enc: Array = []; var ei := 0
var got_coins := 0; var got_xp := 0; var bag: Array = []; var won: Array = []; var caught: Array = []; var smash := 0
var cr := {}              # creature being caught
var tut: Array = []; var tut_on := ""; var tut_box: Control
var hearts: Array = []; var coin_l: Label; var bag_l: Label; var bag_i: Control; var bar: Control; var bar_p := 0.0
var robbed := false; var foot := 0.0; var land_sq := 0.0
var length := 560.0
var start_from := 0.0
var trans := false
var turn_at := 0.0

func start(w: String, first := false, resume := {}) -> void:
	world = w; cfg = Data.w(w); rng.seed = randi() if not Main.args.has("seed") else int(Main.args.seed)
	max_hp = Save.hearts(); hp = max_hp; turn_at = rng.randf() * TAU
	retune(); length = resume.get("length", roundf(cfg.length * Save.by("run", [1.45, 1.75, 2.2, 2.7])))
	stage = Stage.new(); add_child(stage); stage.setup(w, rng.randi() % 1000)
	hero = Hero.new(); stage.add_child(hero); wolf = Wolf.new(); stage.add_child(wolf)
	var from: String = Data.ORDER[maxi(0, cfg.num - 2)]
	hero.skin(from); wolf.skin(from); trans = from != w
	for p in [hero, wolf]:
		var b := stage.blob(.86 if p == hero else .70, .50 if p == hero else 1.05, .50); b.position.y = .016; stage.add_child(b); p.set_meta("blob", b)
	smash = 1 if Save.d.wolf >= 1 else 0
	if first: tut = [["low", Vector2i(0, -1), "Swipe up to jump"], ["hang", Vector2i(0, 1), "Swipe down to slide"], ["tall", Vector2i(1, 0), "Swipe sideways to dodge"]]
	_story_of(resume)
	if not resume.is_empty():
		start_from = resume.dist; ei = resume.ei; bag = resume.bag; won = resume.won; got_coins = 0
		plan_z = start_from + 30.0; robbed = true
		for i in range(ei, enc.size()):
			if enc[i].w[0] != "": stage.stolen[enc[i].w[0]] = true
		stage.travel = start_from
		for k in stage.next: stage.next[k] = start_from
		stage.set_colour(_level())
	stage.advance(0.0, 0.0)
	_hud()
	swipe.swiped.connect(_on_swipe)
	Snd.music(cfg.music)

## Take up the chosen challenge; also called when it changes in the middle of a run.
func retune() -> void: speed = cfg.speed * Save.by("run", [.84, 1.0, 1.13, 1.27])
## Every word won brings most of the paint back at once, and the last one all of it.
func _level() -> float:
	if won.is_empty(): return cfg.get("keep", .10)
	return lerpf(.94, 1.08, (won.size() - 1.0) / maxf(1.0, enc.size() - 1.0))
## No two runs alike: which words are stolen, who carries them, what the page likes to throw, and what Rift does on the way.
func _story_of(resume: Dictionary) -> void:
	for k in PATTERNS: luck[k] = PATTERNS[k][Save.lv("run")] * rng.randf_range(.25, 1.75)
	if resume.has("enc"): enc = resume.enc.map(func(e): return {z = e.z, c = e.c, w = e.w})
	else:
		var n: int = Save.by("run", [6, 7, 8, 10]); var ws := []; var more: Array = cfg.more.duplicate()
		for c in cfg.words: ws.append([c[0], c[1][rng.randi() % c[1].size()]])
		while ws.size() < n: ws.append(["", more.pop_at(rng.randi() % more.size())])
		for i in n: var j := rng.randi() % n; var t: Array = ws[i]; ws[i] = ws[j]; ws[j] = t
		var last := -1
		for i in n:
			var pool: Array = [0, 0, 1, 1, 2, 2, 3] if cfg.num < 3 else [0, 1, 1, 2, 2, 3, 3]
			var c: int = pool[rng.randi() % pool.size()]
			while c == last: c = pool[rng.randi() % pool.size()]
			if i == 0 and c > 1: c = rng.randi() % 2
			last = c; enc.append({z = 130.0 + (length - 170.0) * i / (n - 1.0) + (rng.randf_range(-9, 9) if i > 0 and i < n - 1 else 0.0), c = c, w = ws[i]})
	var kinds := EVENTS.keys(); var bag_ := []
	for i in enc.size() - 1:
		if bag_.is_empty():
			bag_ = kinds.duplicate()
			for a in bag_.size(): var b := rng.randi() % bag_.size(); var t: String = bag_[a]; bag_[a] = bag_[b]; bag_[b] = t
		if rng.randf() < .72 and enc[i + 1].z - enc[i].z > 94.0: events.append({z = enc[i].z + 33.0, k = bag_.pop_back(), laid = false, told = false})
	for f in ([.36, .72] if length > 900 else [.55]): gifts.append(length * f)
func saved() -> Dictionary: return {dist = maxf(0, dist() - 8.0), ei = ei, bag = bag, won = won, length = length, enc = enc.map(func(e): return {z = e.z, c = e.c, w = e.w})}
func dist() -> float: return stage.travel

# ------------------------------------------------------------------ the page is laid out ahead of the runner
# how often each pattern comes at [Gentle, Steady, Brave, Heroic]
const PATTERNS := {one = [1.2, 1.0, .8, .6], two = [1.0, 1.0, 1.0, 1.0], lows = [.9, .8, .8, .8], hangs = [.9, .8, .8, .8], tear = [.6, .7, .7, .7], mix = [.3, .6, .9, 1.1], island = [.7, .5, .4, .3], hop_duck = [.0, .4, .8, 1.1], weave = [.0, .4, .8, 1.1]}
const EVENTS := {coins = ["A shower of coins!", false], rips = ["Rift is ripping up the path!", true], gallery = ["Keep low!", false], weave = ["Zigzag!", false], storm = ["Rift's lightning!", true]}
func _safe_zone(z: float) -> bool:
	if z > length - 14: return false
	for e in enc:
		if z > e.z - 6.0 and z < e.z + 30.0: return false
	return true
func _plan() -> void:
	while plan_z < stage.travel + 80.0:
		var z := plan_z
		var gap: float = speed * lerpf(1.45, 1.12, clampf((cfg.num - 1) / 4.0 + z / length * .35, 0, 1)) * Save.by("run", [1.2, 1.0, .95, .90])
		if not _safe_zone(z):
			plan_z += 6.0; continue
		if tut.size() and z < 100.0 and obs.size() + ei < 40 and not has_meta("t%d" % int(z)):
			for k in tut.size(): _row([[tut[k][0], -1], [tut[k][0], 0], [tut[k][0], 1]] if k < 2 else [[tut[k][0], 0]], z + k * 21.0); 
			set_meta("t%d" % int(z), true)
			_coins(0, z + 8, 5); _coins(0, z + 29, 5); _coins(1, z + 38, 6)
			plan_z += 66.0; continue
		var ev := events.filter(func(e): return not e.laid and z >= e.z and z < e.z + 20.0)
		if ev.size(): ev[0].laid = true; ev[0].z = z; plan_z += _event(ev[0].k, z, gap); continue
		var L := [-1, 0, 1]
		for i in 3:
			var j := rng.randi() % 3; var t: int = L[i]; L[i] = L[j]; L[j] = t
		if gifts.size() and z > gifts[0]:
			gifts.pop_front(); _row([["tall", L[0]], ["tall", L[1]]], z); _coin(L[2], z, .6, true); plan_z += gap; continue
		var tot := 0.0; var pick := "one"
		for k in luck: tot += luck[k]
		var q := rng.randf() * tot
		for k in luck:
			q -= luck[k]
			if q <= 0: pick = k; break
		var room := _safe_zone(z + gap) and _safe_zone(z + gap * 2.0)
		if pick in ["hop_duck", "weave"] and not room: pick = "two"
		match pick:
			"one":
				_row([["tall", L[0]], ["low", L[1]]] if cfg.num > 1 else [["tall", L[0]]], z); _coins(L[1], z - 3, 4)
			"two": _row([["tall", L[0]], ["tall", L[1]]], z); _coins(L[2], z - 4, 5)
			"lows": _row([["low", L[0]], ["low", L[1]], ["low", L[2]]] if rng.randf() < .5 else [["low", L[0]], ["low", L[1]], ["tall", L[2]]], z); _arc(L[0], z)
			"hangs": _row([["hang", L[0]], ["hang", L[1]], ["tall", L[2]]] if rng.randf() < .6 else [["hang", -1], ["hang", 0], ["hang", 1]], z); _coins(L[0], z - 3, 5, .35)
			"tear": _row([["tear", 0]], z); _arc(L[0], z)
			"mix": _row([["low", L[0]], ["hang", L[1]], ["tall", L[2]]], z); _coins(L[1], z - 3, 4, .35)
			"island": _coins(L[0], z - 3, 4); _coins(L[1], z + 3, 4)
			"hop_duck":
				_row([["low", -1], ["low", 0], ["low", 1]], z); _row([["hang", -1], ["hang", 0], ["hang", 1]], z + gap * .95); _arc(L[0], z); plan_z += gap * .95
			"weave":
				_row([["tall", L[0]], ["tall", L[1]]], z); _row([["tall", L[2]], ["tall", L[0]]], z + gap * .9); _coins(L[2], z - 3, 3); _coins(L[1], z + gap * .9 - 2, 3); plan_z += gap * .9
		plan_z += gap * rng.randf_range(.95, 1.2)
## A stretch of path with a mood of its own. Returns how long it is.
func _event(k: String, z: float, gap: float) -> float:
	var l := rng.randi_range(-1, 1); var g := gap * .92
	match k:
		"coins":
			for i in 16:
				_coin(l, z + i * 2.1, .45 + (.9 * absf(sin(i * .8)) if i % 8 > 3 else 0.0))
				if i % 5 == 4: l = clampi(l + (1 if rng.randf() < .5 else -1), -1, 1) if l == 0 else 0
			return 40.0
		"rips":
			for i in 3: _row([["tear", 0]], z + i * g); _arc(rng.randi_range(-1, 1), z + i * g)
		"gallery":
			for i in 3: _row([["hang", -1], ["hang", 0], ["hang", 1]], z + i * g); _coins(l, z + i * g - 1, 3, .35)
		"weave", "storm":
			for i in 3:
				var a := l
				while a == l: a = rng.randi_range(-1, 1)
				l = a if absi(a - l) == 1 else 0
				var ks := []
				for q in [-1, 0, 1]: if q != l: ks.append(["bolt" if k == "storm" else "tall", q])
				_row(ks, z + i * g); _coins(l, z + i * g - 1.5, 3)
	return g * 3.0 + 4.0
func _row(a: Array, z: float) -> void:
	var hc: Array = cfg.hang[rng.randi() % cfg.hang.size()]; var line_y := 0.0
	for o in a:
		var kind: String = o[0]; var ln: int = o[1]; var n: MeshInstance3D; var b: MeshInstance3D; var yy := 0.0
		if kind == "tear":
			n = stage.tear(5.3, 2.5, rng.randf() * 50.0); yy = .012; b = null
		else:
			var c: Array = hc if kind == "hang" else (["rift:atk_up", 2.7] if kind == "bolt" else cfg[kind][rng.randi() % cfg[kind].size()])
			if kind == "hang": line_y = c[1] + c[2] - 14.0 * c[1] / Data.tex(world, c[0]).get_height() * 2.0
			n = stage.card(c[0], c[1], 0.0, {rob_amt = 0.0} if kind == "bolt" else {rob_amt = .5} if kind != "hang" else {rob_amt = .5, swing = line_y, melt = 1.0})
			if kind != "hang" and rng.randf() < .5: n.scale.x *= -1
			if absf(n.scale.x) > 1.42 and kind != "hang": n.scale *= Vector3(1.42 / absf(n.scale.x), 1.42 / absf(n.scale.x), 1)
			if kind == "hang": yy = c[2] if c.size() > 2 else 1.0
			b = stage.blob(absf(n.scale.x) * 1.2, .75 if kind != "hang" else .5, .5 if kind != "hang" else .3)
			stage.put(b, ln * LANE, z - .06, .02)
		stage.put(n, ln * LANE, z, yy)
		obs.append({z = z, lane = ln, kind = "tall" if kind == "bolt" else kind, bolt = kind == "bolt", n = n, b = b, hit = false})
	if line_y > 0: stage.washing_line(z, line_y)
func _coin(ln: float, z: float, h: float, heart := false) -> void:
	var n := stage.card("heart" if heart else "coin", .78 if heart else .52, 0.0, {rob_amt = 0.0}); stage.put(n, ln * LANE, z, h)
	coins.append({z = z, x = ln * LANE, y = h, n = n, got = false, heart = heart}); laid_coins += 1
func _coins(ln: int, z: float, n: int, h := .45) -> void:
	for i in n: if _safe_zone(z + i * 1.35): _coin(ln, z + i * 1.35, h)
func _arc(ln: int, z: float) -> void:
	for i in 7:
		var k := (i - 3) / 3.0
		_coin(ln, z + k * speed * .30, .45 + 1.15 * (1.0 - k * k))

# ------------------------------------------------------------------ input
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE: paused.emit(); return
	swipe.feed(e)
func _on_swipe(d: Vector2i) -> void:
	if over: return
	if state == "catch": _glyph(d); return
	if tut_on != "":
		var want: Vector2i = tut[0][1]
		if d == want or (want.x != 0 and d.x != 0): _tut_done()
		else: return
	_move(d)
func _move(d: Vector2i) -> void:
	if d.x != 0:
		var n := clampi(lane + d.x, -1, 1)
		if n == lane: Snd.sfx("swipe", .7, -8); return
		lane = n; Snd.sfx("swipe", rng.randf_range(.95, 1.08), -3)
	elif d.y < 0:
		if y <= 0.001 or (y < .25 and vy < 0): _jump()
		else: queued = d; queued_t = .28
	else:
		if y > .02: vy = -13.0; queued = d; queued_t = .5
		else: slide_t = .68; Snd.sfx("slide", rng.randf_range(.95, 1.05), -3)
func _jump() -> void:
	vy = JUMP; y = maxf(y, .002); slide_t = 0; Snd.sfx("jump", rng.randf_range(.96, 1.06), -2)

# ------------------------------------------------------------------ every frame
func _process(d: float) -> void:
	var dt := minf(d, 1 / 20.0) if not Main.args.has("fixed") else 1 / 60.0
	slow = move_toward(slow, slow_to, dt * 5.0)
	var k := dt * slow
	st += dt
	var v := speed * (1.0 + .16 * clampf(dist() / length, 0, 1))
	if state == "dead": v *= maxf(0.0, 1.0 - st * 2.2)
	if state == "win": v *= 1.0
	stage.advance(k, v * k)
	_plan()
	if not robbed and st > 4.6 and tut.is_empty() and state == "run": _rob()
	if trans and st > 1.5: _become()
	_body(k)
	_collide(k)
	_encounters(dt)
	for e in events:
		if e.laid and not e.told and dist() > e.z - 22.0:
			e.told = true; _say(EVENTS[e.k][0], 1.6, EVENTS[e.k][1])
			if EVENTS[e.k][1]: Snd.sfx("thunder" if e.k == "storm" else "tear", 1, -3); stage.cam_shake = .6
	# the path winds its own way each time
	RenderingServer.global_shader_parameter_set("bend", cfg.curve + Vector2(.0011 * sin(dist() * .011 + turn_at), .0003 * sin(dist() * .007 + turn_at * 2.0)))
	_tutorial()
	_puppets(k)
	_hud_tick(dt)
	if not over and dist() >= length + 6.0: _win()

func _body(dt: float) -> void:
	x = lerpf(x, lane * LANE, 1.0 - exp(-dt * 17.0))
	queued_t -= dt
	if y > 0 or vy > 0:
		y += vy * dt; vy -= G * dt
		if y <= 0:
			y = 0; vy = 0; land_sq = 1.0; Snd.sfx("land", rng.randf_range(.95, 1.05), -7)
			FX.scraps(stage, Vector3(x, .05, 0), [Color("fff6e2"), Color("e8d2aa")], 6, 1.6, .07, .5)
			if queued_t > 0:
				queued_t = 0
				if queued.y < 0: _jump()
				else: slide_t = .68; Snd.sfx("slide", 1, -3)
	slide_t = maxf(0, slide_t - dt); inv = maxf(0, inv - dt); land_sq = maxf(0, land_sq - dt * 6)
	var rows := {}; var v := speed * (1.0 + .16 * clampf(dist() / length, 0, 1))
	for o in obs:
		if o.hit or o.z - dist() > v: continue
		if not rows.has(o.z): rows[o.z] = {dz = o.z - dist(), k = {}}
		rows[o.z].k[o.lane] = o.kind
	wolf.dodge(dt, x, lane, rows.values(), v)
	foot += dt
	if y <= 0 and slide_t <= 0 and state != "dead" and foot > .27: foot = 0; Snd.sfx("step%d" % (rng.randi() % 4), rng.randf_range(.9, 1.1), -17)

func _puppets(dt: float) -> void:
	stage.cam_x = lerpf(stage.cam_x, x * .62, 1.0 - exp(-dt * 7.0))
	hero.position = Vector3(x, 0, 0); wolf.position = Vector3(wolf.at.x, 0, wolf.at.z)
	hero.air = y; hero.vy = vy
	hero.lean = lerpf(hero.lean, clampf((lane * LANE - x) * 1.1, -1, 1), 1.0 - exp(-dt * 14.0))
	hero.slide = move_toward(hero.slide, 1.0 if slide_t > 0 else 0.0, dt * 9.0)
	var stopped := state == "dead"
	hero.run = move_toward(hero.run, 0.0 if stopped else 1.0, dt * 3.0); wolf.run = move_toward(wolf.run, 0.0 if stopped else 1.0, dt * 3.0)
	var blink := inv > 0 and state != "dead" and fmod(inv, .2) > .1
	hero.scale = Vector3(1 + land_sq * .05, 1 - land_sq * .07, 1)
	for p in [hero, wolf]:
		p.view = (stage.cam.global_position - p.global_position - Vector3(0, .8, 0)).normalized()
		p.pose(dt)
		var h: float = y if p == hero else wolf.air
		var b: MeshInstance3D = p.get_meta("blob"); b.position.x = p.position.x; b.position.z = p.position.z + .02
		b.set_instance_shader_parameter("strength", .48 / (1.0 + h * 1.3))
	hero.flash(.55 if blink else 0.0)

func _collide(dt: float) -> void:
	var z := dist()
	while obs.size() and obs[0].z < z - 4: obs.pop_front()
	for o in obs:
		if o.hit or over: continue
		var dz: float = o.z - z
		if dz > 9: break
		var on: bool = o.kind == "tear" or absf(o.lane * LANE - x) < .86
		# the guardian wolf clears one obstacle a run
		if smash > 0 and on and o.kind == "tall" and dz < 3.2 and dz > 1.0: smash -= 1; _smash(o, true); continue
		if dz > .42 or dz < -.35 or not on: continue
		if o.kind == "tear" and absf(dz) > .95 * 1.1: continue
		var hit := false
		match o.kind:
			"low": hit = y < .48
			"tear": hit = y < .10
			"hang": hit = slide_t <= 0.02 and y < 1.9
			"tall": hit = true
		if hit and inv <= 0: _hurt(o)
	rest = maxf(0.0, rest - dt)
	for c in coins:
		if c.got: continue
		var dz: float = c.z - z
		if dz > 9: break
		c.n.scale.x = c.n.scale.y * cos(stage.time * 4.2 - c.z * .35) if not c.heart else c.n.scale.x
		if dz > 3.0 or dz < -.6: continue
		# the hero takes what is in the lane; the wolf fetches one from beside it, then has to rest
		if absf(c.x - x) < .8:
			if dz < 1.6: c.n.position.x = lerpf(c.x, x, 1.0 - dz / 1.6); c.n.position.y = lerpf(c.y, y + .6, clampf(1.0 - dz / 1.2, 0, 1) * (1.0 if absf(c.y - y) < 1.4 else 0.0))
			if dz < .3 and absf(c.y - y) < 1.4: _take(c)
		elif dz < 1.2 and dz > -.4 and rest <= 0 and not c.heart and absf(c.x - wolf.at.x) < .85 and wolf.duck < .3 and absf(c.y - wolf.air) < 1.5:
			rest = REST[Save.d.wolf]; fetched += 1; _take(c, true)
	while coins.size() and coins[0].z < z - 3: coins.pop_front()

const REST := [3.2, 1.3, .3]      # seconds the pup, the guardian and the storm wolf rest between coins
func _take(c: Dictionary, by_wolf := false) -> void:
	c.got = true
	if c.heart:
		c.n.hide(); Snd.sfx("good"); FX.scraps(stage, Vector3(x, 1.1, 0), [UI.CORAL, Color("ffd0c0"), UI.CREAM], 18, 3.5, .1, .8)
		if hp < max_hp: hp += 1; hearts[hp - 1].texture = UI.tx("heart"); _bump(hearts[hp - 1], 1.6)
		else: got_coins += 5; coin_l.text = str(Save.d.coins + got_coins); _bump(coin_l, 1.2)
		return
	got_coins += 1; Snd.sfx("coin", 1.0 + .03 * (got_coins % 8), -6)
	var to := Vector3(wolf.at.x, wolf.air + .75, wolf.at.z) if by_wolf else Vector3(x, c.n.position.y + .25, 0)
	FX.scraps(stage, to, FX.GOLDS, 9 if by_wolf else 4, 2.6 if by_wolf else 2.0, .07, .5 if by_wolf else .4)
	if by_wolf:
		var n: Node3D = c.n; var tw := n.create_tween(); tw.tween_property(n, "position", Vector3(to.x, to.y - .3, -to.z - dist() + .05), .09); tw.tween_callback(n.hide)
	else: c.n.hide()
	if coin_l: coin_l.text = str(Save.d.coins + got_coins); _bump(coin_l, 1.12)

func _smash(o: Dictionary, by_wolf := false) -> void:
	o.hit = true; o.n.hide()
	if o.b: o.b.hide()
	FX.scraps(stage, Vector3(o.lane * LANE, .7, -(o.z - dist())), FX.STORM if o.bolt else FX.PAPER, 22, 5.0, .15, .9)
	Snd.sfx("smash", 1.0, -2)
	if by_wolf: wolf.up = 6.0; _say("Good wolf!", 1.0)
func _hurt(o: Dictionary) -> void:
	if Main.args.has("bot"): print("BOT hurt by %s lane %d at %.1f, y %.2f slide %.2f" % [o.kind, o.lane, dist(), y, slide_t])
	hp -= 1; inv = 1.7; stage.cam_shake = 1.0; Snd.sfx("hurt")
	if OS.has_feature("ios"): Input.vibrate_handheld(60)
	if o.kind != "tear": _smash(o)
	else: vy = 6.0; y = .02
	slow = .35
	if hp >= 0 and hp < hearts.size():
		var h: TextureRect = hearts[hp]; h.texture = UI.tx("heart_off"); _bump(h, 1.5)
	if hp <= 0: _die()
func _die() -> void:
	over = true; state = "dead"; st = 0; Snd.sfx("lose"); Snd.music("")
	stage.wave_to(0.0, 1.4)
	await get_tree().create_timer(1.5, false).timeout
	died.emit()

# ------------------------------------------------------------------ the story in the page
func _become() -> void:
	trans = false
	hero.skin(world); wolf.skin(world); Snd.sfx("magic")
	for p in [hero, wolf]:
		p.flash(1.0); FX.scraps(stage, p.position + Vector3(0, .9, .3), FX.PAPER, 30, 4.0, .12, 1.0)
		var pp: Puppet = p
		create_tween().tween_method(func(v: float): pp.flash(v), 1.0, 0.0, .5)
func _rob() -> void:
	robbed = true
	Snd.sfx("thunder"); Snd.sfx("tear", 1, -4); stage.cam_shake = 1.0
	for e in enc:
		if e.w[0] != "": stage.steal(e.w[0])
	stage.wave_to(_level(), 1.6)
	_say("Rift has stolen the words!", 2.4, true)

func _encounters(dt: float) -> void:
	if state == "catch": _catch_tick(dt); return
	if ei >= enc.size() or over: return
	var e: Dictionary = enc[ei]
	if not e.has("n") and e.z < dist() + 60:
		var c: int = e.c
		var n := stage.card("cr_%d" % c, [1.35, 1.5, 1.7, 1.75][c], 0.0, {rob_amt = 0.0})
		stage.add_child(n); e.n = n
		var b := stage.blob(1.5, .6, .45); b.position.y = .02; stage.add_child(b); e.b = b
	if e.has("n"):
		var rz: float = e.z + 10.0 - dist()
		if rz <= 8.5 and y <= 0.4: _catch(e); return
		e.n.position = Vector3(0, absf(sin(stage.time * 5.0)) * .16, -maxf(rz, 7.0)); e.b.position = e.n.position * Vector3(1, 0, 1) + Vector3(0, .02, .04)
func _catch(e: Dictionary) -> void:
	state = "catch"; st = 0; slow_to = .42
	var kind: int = [0, 0, 1, 2][e.c]
	var seq: Array = []
	var dirs := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
	for i in kind + 1:
		var q: Vector2i = dirs[rng.randi() % 4]
		while i > 0 and q == seq[-1]: q = dirs[rng.randi() % 4]
		seq.append(q)
	cr = {e = e, kind = kind, seq = seq, i = 0, t = 0.0, max = [5.0, 6.0, 7.0][kind] * Save.by("run", [1.4, 1.0, .8, .62]), z = 7.5, ui = Control.new(), g = [], done = false}
	hud.add_child(cr.ui); cr.ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := 170.0; var tot := s * seq.size() + 14.0 * (seq.size() - 1)
	for i in seq.size():
		var a := UI.icon("arrow", s); a.position = Vector2(-tot * .5 + i * (s + 14.0), -s); a.pivot_offset = Vector2(s, s) * .5
		a.rotation = Vector2(seq[i]).angle() + PI * .5; cr.ui.add_child(a); cr.g.append(a); UI.pop(a, .3, .35, i * .07)
		a.set_meta("home", a.position)
	Snd.sfx("magic", 1.15, -4)
	if not Save.d.howto: _say("Swipe the arrow to catch it!" if seq.size() == 1 else "Swipe the arrows in order!", 3.0)
func _creature_pos(e: Dictionary) -> Vector2:
	var p: Vector3 = e.n.position; p.y += e.n.scale.y + .25
	return stage.cam.unproject_position(p)
func _catch_tick(dt: float) -> void:
	var e: Dictionary = cr.e; cr.t += dt
	if cr.done: return
	cr.z = lerpf(cr.z, 6.2, 1.0 - exp(-dt * 3.0))
	var sway := sin(cr.t * 2.0) * .55
	e.n.position = Vector3(sway, absf(sin(cr.t * 6.0)) * .22, -cr.z); e.b.position = Vector3(sway, .02, -cr.z + .04)
	var sp := _creature_pos(e)
	var vs := stage.get_viewport().get_visible_rect().size
	cr.ui.position = Vector2(clampf(sp.x, 290, vs.x - 290), maxf(sp.y, 420))
	for i in cr.g.size():
		var a: TextureRect = cr.g[i]
		var on: bool = i == cr.i
		var d := Vector2(cr.seq[i]) * (10.0 * sin(cr.t * 7.0) if on else 0.0)
		a.position = a.get_meta("home") + d
		if i > cr.i: a.modulate.a = move_toward(a.modulate.a, .55, dt * 3)
		elif on: a.modulate = Color.WHITE
	if cr.t > cr.max:
		cr.done = true; Snd.sfx("escape"); _say("It slipped away!", 1.2)
		var tw := create_tween().set_parallel()
		tw.tween_property(e.n, "position", Vector3(5.5, 2.4, -16), .8).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(cr.ui, "modulate:a", 0.0, .25)
		_after(e, false)
func _glyph(d: Vector2i) -> void:
	if cr.done: return
	if d == cr.seq[cr.i]:
		var a: TextureRect = cr.g[cr.i]; a.texture = UI.tx("arrow_done"); _bump(a, 1.35)
		Snd.sfx("catch%d" % mini(cr.i, 2)); cr.i += 1
		var e: Dictionary = cr.e
		FX.scraps(stage, e.n.position + Vector3(0, .8, .2), FX.GOLDS, 10, 3.0, .1, .6)
		if cr.i >= cr.seq.size(): _caught()
	else:
		Snd.sfx("nope", 1, -4)
		var a: TextureRect = cr.g[cr.i]; var tw := a.create_tween()
		for k in 4: tw.tween_property(a, "rotation", a.rotation + (.16 if k % 2 == 0 else -.16) * (0 if k == 3 else 1), .05)
func _caught() -> void:
	cr.done = true
	var e: Dictionary = cr.e; Snd.sfx("caught")
	if not Save.d.howto: Save.d.howto = true
	caught.append(e.c); Save.creature(world, e.c); got_xp += [10, 20, 35][cr.kind]
	var gold: int = [5, 10, 20][cr.kind]; got_coins += gold; coin_l.text = str(Save.d.coins + got_coins); _bump(coin_l, 1.12)
	_wave()
	var tw := create_tween().set_parallel()
	var n: Node3D = e.n
	for g in [n] + n.find_children("*", "GeometryInstance3D", true, false): if g is GeometryInstance3D: g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tw.tween_property(n, "position", Vector3(hero.position.x, 1.35, -.4), .62).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(n, "scale", n.scale * .08, .62).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(cr.ui, "modulate:a", 0.0, .3).set_delay(.25)
	tw.chain().tween_callback(func(): FX.scraps(stage, Vector3(x, 1.35, .1), FX.PAPER, 34, 5.0, .12, 1.0))
	won.append(e.w[1])
	Save.d.words[e.w[1]] = true
	stage.restore(e.w[0]); stage.wave_to(_level(), 2.0)
	_word_back(e.w[1], Words.drop(cr.kind, e.w[1], rng))
	_after(e, true)
func _after(e: Dictionary, ok: bool) -> void:
	await get_tree().create_timer(.75, false).timeout
	if ok == false:      # even an escaped creature drops the word it carried, only the letters are lost
		won.append(e.w[1]); stage.restore(e.w[0]); stage.wave_to(_level(), 2.0)
	if is_instance_valid(e.n): e.n.queue_free()
	e.b.queue_free(); cr.ui.queue_free()
	slow_to = 1.0; state = "run"; ei += 1; queued_t = 0
	plan_z = maxf(plan_z, dist() + 24)

func _win() -> void:
	over = true; state = "win"; Snd.sfx("win")
	_say("The boss is on the next page!", 1.8, true)
	await get_tree().create_timer(1.5, false).timeout
	finished.emit(bag)

# ------------------------------------------------------------------ first steps
func _tutorial() -> void:
	if tut.is_empty() or state != "run": return
	if tut_on == "":
		# stop just where the right swipe clears the obstacle at the middle of the move
		var reach_: float = {low = speed * JUMP / G + .7, hang = speed * .34 + .7, tall = 6.6}[tut[0][0]]
		for o in obs:
			if o.kind == tut[0][0] and not o.hit and o.z - dist() < reach_ and o.z - dist() > .8:
				if tut[0][0] == "tall" and lane != 0: tut.pop_front(); return
				tut_on = o.kind; slow_to = 0.0; _tut_show(); return
	else: slow = move_toward(slow, 0.0, .08)
func _tut_show() -> void:
	var vs := stage.get_viewport().get_visible_rect().size
	tut_box = Control.new(); hud.add_child(tut_box)
	var l := UI.label(tut[0][2], 66, UI.INK, UI.bold()); var w := minf(vs.x - 80, 820)
	var p := UI.panel(Vector2(w, 190)); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.position = Vector2((vs.x - w) * .5, vs.y * .24); tut_box.add_child(p)
	l.size = Vector2(w, 176); p.add_child(l); UI.fit(l, w - 130); UI.pop(p)
	var a := UI.icon("arrow", 220); var d := Vector2(tut[0][1]); a.pivot_offset = Vector2(110, 110); a.rotation = d.angle() + PI * .5
	var c := Vector2(vs.x * .5 - 110, vs.y * .24 + 250); a.position = c; tut_box.add_child(a)
	var tw := a.create_tween().set_loops()
	tw.tween_property(a, "position", c + d * 60, .5).from(c - d * 50).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT); tw.tween_interval(.35)
func _tut_done() -> void:
	tut_on = ""; tut.pop_front(); slow = 1.0; slow_to = 1.0; Snd.sfx("good")
	var b := tut_box; var tw := create_tween(); tw.tween_property(b, "modulate:a", 0.0, .2); tw.tween_callback(b.queue_free)

# ------------------------------------------------------------------ head-up display
func _tile(ch: String, s: float) -> Control:
	var c := Control.new(); c.size = Vector2(s, s); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.add_child(UI.icon("tile_gold", s))
	var l := UI.label(ch.to_upper(), int(s * .58), UI.INK, UI.bold()); l.size = Vector2(s, s * .93); c.add_child(l); return c
func _hud() -> void:
	hud = CanvasLayer.new(); hud.layer = 5; add_child(hud); box = Control.new(); hud.add_child(box); layout()
	get_viewport().size_changed.connect(func(): stage.resize(); layout())
func layout() -> void:
	for c in box.get_children(): c.queue_free()
	hearts.clear()
	var r := UI.safe(get_viewport())
	for i in max_hp:
		var h := UI.icon("heart" if i < hp else "heart_off", 92); h.position = r.position + Vector2(i * 82, 0); box.add_child(h); hearts.append(h)
	var pb := UI.round_btn("i_pause", 112, func(): paused.emit()); pb.position = Vector2(r.end.x - 112, r.position.y - 8); box.add_child(pb)
	var cn := UI.icon("coin", 84); cn.position = Vector2(r.end.x - 348, r.position.y + 4); box.add_child(cn)
	coin_l = UI.label(str(Save.d.coins + got_coins), 60, UI.CREAM, UI.bold(), 18, UI.INK); coin_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	coin_l.position = Vector2(r.end.x - 244, r.position.y - 4); coin_l.size = Vector2(140, 96); box.add_child(coin_l)
	bag_i = Control.new(); bag_i.size = Vector2(110, 110); bag_i.position = Vector2(r.position.x, r.end.y - 116); bag_i.pivot_offset = Vector2(55, 55)
	bag_i.add_child(UI.pic(Data.tex("paper", "hero/satchel"), Vector2(110, 110))); box.add_child(bag_i)
	bag_l = UI.label(str(bag.size()), 56, UI.CREAM, UI.bold(), 18, UI.INK); bag_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; bag_l.position = Vector2(r.position.x + 118, r.end.y - 104); bag_l.size = Vector2(120, 90); box.add_child(bag_l)
	bar = Control.new(); bar.mouse_filter = Control.MOUSE_FILTER_IGNORE; bar.position = Vector2(r.position.x + 260, r.end.y - 62); bar.size = Vector2(r.size.x - 290, 20); box.add_child(bar)
	bar.draw.connect(_draw_bar)
func _draw_bar() -> void:
	var w := bar.size.x; var f := clampf(dist() / length, 0, 1)
	_pill(0, w, 13, UI.INK); _pill(0, w, 8, Color("fff6e2")); _pill(0, w * f, 8, Color("e8a92c"))
	for i in enc.size():
		var p := Vector2(w * (enc[i].z + 8) / length, 10); var ok: bool = i < won.size()
		bar.draw_circle(p, 21, UI.INK, true, -1, true); bar.draw_circle(p, 15, Color("e8a92c") if ok else Color("fff6e2"), true, -1, true)
	bar.draw_texture_rect(pad_tex, Rect2(w * f - 32, -26, 64, 71), false)
func _pill(a: float, b: float, r: float, c: Color) -> void:
	bar.draw_circle(Vector2(a, 10), r, c, true, -1, true); bar.draw_circle(Vector2(b, 10), r, c, true, -1, true); bar.draw_rect(Rect2(a, 10 - r, b - a, r * 2), c)
func _hud_tick(_dt: float) -> void: bar.queue_redraw()
func _bump(n: Control, s := 1.25) -> void:
	n.pivot_offset = n.size * .5
	var t := n.create_tween(); t.tween_property(n, "scale", Vector2.ONE * s, .07); t.tween_property(n, "scale", Vector2.ONE, .22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
func _say(t: String, secs: float, dark := false) -> void:
	var vs := get_viewport().get_visible_rect().size; var w := minf(vs.x - 70, 860)
	var p := UI.panel(Vector2(w, 180), "panel_dark" if dark else "panel"); p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UI.label(t, 58, UI.CREAM if dark else UI.INK, UI.bold()); l.size = Vector2(w, 166); p.add_child(l); UI.fit(l, w - 130)
	if is_instance_valid(said): said.queue_free()
	said = p
	p.position = Vector2((vs.x - w) * .5, UI.safe(get_viewport()).position.y + (350 if is_instance_valid(word_c) else 130)); hud.add_child(p); UI.pop(p)
	var tw := p.create_tween(); tw.tween_interval(secs); tw.tween_property(p, "modulate:a", 0.0, .3); tw.tween_callback(p.queue_free)
## The stolen word comes back, and the letters its creature drops lift out of it and fly to the satchel.
func _word_back(w: String, kept: Array) -> void:
	if is_instance_valid(said): said.create_tween().tween_property(said, "modulate:a", 0.0, .2)
	var vs := get_viewport().get_visible_rect().size
	var c := Control.new(); hud.add_child(c); word_c = c; c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := minf(118.0, (vs.x - 80) / (w.length() + .8))
	c.size = Vector2(s * w.length(), s); c.position = Vector2((vs.x - c.size.x) * .5, UI.safe(get_viewport()).position.y + 216)
	var l := UI.label("You won back", 58, UI.CREAM, UI.bold(), 18, UI.INK); l.size = Vector2(vs.x, 80); l.position = Vector2(-c.position.x, -84); c.add_child(l); UI.pop(l, .1, .4, .45)
	for i in w.length():
		var t := _tile(w[i], s); t.position.x = i * s; c.add_child(t); UI.pop(t, .1, .4, .55 + i * .05)
	var e := UI.label("!", int(s * .8), UI.CREAM, UI.bold(), 18, UI.INK); e.size = Vector2(s * .4, s * .93); e.position.x = c.size.x; c.add_child(e); UI.pop(e, .1, .4, .55 + w.length() * .05)
	var had := bag.size()
	for i in kept: bag.append(w[i].to_lower())
	for k in kept.size():
		var from: Vector2 = c.position + Vector2(kept[k] * s, 0); var q := create_tween(); q.tween_interval(1.35 + k * .12)
		q.tween_callback(func():
			var t := _tile(w[kept[k]], s); hud.add_child(t); t.position = from; t.pivot_offset = t.size * .5
			var f := t.create_tween(); f.tween_property(t, "scale", Vector2.ONE * 1.25, .14); f.parallel().tween_property(t, "position", from + Vector2(0, s * .8), .2).set_ease(Tween.EASE_OUT)
			f.tween_property(t, "position", bag_i.global_position + Vector2(55, 45) - t.size * .5, .5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			f.parallel().tween_property(t, "scale", Vector2(.35, .35), .5)
			f.tween_callback(func(): Snd.sfx("tile%d" % mini(k + 2, 8), 1, -4); _bump(bag_i); t.queue_free(); bag_l.text = str(had + k + 1)))
	var tw := c.create_tween(); tw.tween_interval(2.6); tw.tween_property(c, "position:y", c.position.y - 60, .35); tw.parallel().tween_property(c, "modulate:a", 0.0, .35); tw.tween_callback(c.queue_free)
	get_tree().create_timer(.6, false).timeout.connect(func(): Snd.sfx("good"))
func _wave() -> void:
	var tw := create_tween(); tw.tween_property(hero, "throw_t", 1.0, .11).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE); tw.tween_interval(.1); tw.tween_property(hero, "throw_t", 0.0, .6)
