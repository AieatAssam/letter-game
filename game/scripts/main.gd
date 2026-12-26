class_name Main extends Node
## Turns the pages: menus, runs, bosses and the story between them.
static var args := {}
static var me: Main
var scene: Node            # the run or the boss
var back: Backstage        # living page behind the menus
var ui := CanvasLayer.new()
var top := CanvasLayer.new()
var screen: Screen
var turning := false
var world := "paper"
var last_run := {}         # what a paid return needs
var bot: Node
func _init() -> void:
	me = self
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	ui.layer = 10; top.layer = 50; add_child(ui); add_child(top)
	for k in ["coins", "wolf", "unlocked"]: if args.has(k): Save.d[k] = int(args[k])
	for k in ["cape", "hat", "tunic", "name"]: if args.has(k): Save.d[k] = args[k]
	if args.has("girl"): Save.d.girl = true
	for k in ["run_lv", "spell_lv"]: if args.has(k): Save.d[k] = int(args[k])
	if args.has("bot") or args.has("shot"): bot = load("res://scripts/bot.gd").new(); add_child(bot)
	if args.has("texts"): add_child(load("res://scripts/text_check.gd").new())
	world = args.get("world", "paper")
	match args.get("go", "title"):
		"run": run(world)
		"boss": boss(world, "aetrsnlimocwh".split(""))
		var s: show_screen(s, {bag = "aetrsnlimocwh".split(""), world = world, best = "whale", coins = 45, up = true, first = true} if s in ["camp", "result", "ending"] else ({world = world, log = [["whale", 2.0], ["sea", .5], ["storm", 4.0], ["lantern", 8.0], ["crane", 2.0], ["mice", 1.0], ["zarzuelas", 4.0], ["bridge", 2.0], ["tea", .25], ["centre", 1.0]]} if s == "words" else {}))
	if args.has("over"): get_tree().create_timer(4.0).timeout.connect(func(): (pause() if args.over == "pause" else explain("howl") if args.over == "howl" else overlay("lose", {at = args.over})))
	get_viewport().size_changed.connect(func(): if screen: screen.rebuild())

# ------------------------------------------------------------------ page turns
func turn(change: Callable) -> void:
	if turning: return
	turning = true
	if DisplayServer.get_name() == "headless": change.call(); turning = false; return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var r := TextureRect.new(); r.texture = ImageTexture.create_from_image(img); r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.set_anchors_preset(Control.PRESET_FULL_RECT); r.mouse_filter = Control.MOUSE_FILTER_STOP
	var m := ShaderMaterial.new(); m.shader = preload("res://shaders/pageturn.gdshader"); var vs := get_viewport().get_visible_rect().size
	m.set_shader_parameter("aspect", vs.x / vs.y); m.set_shader_parameter("p", 0.0); m.set_shader_parameter("r", minf(.12, vs.x / vs.y * .16)); r.material = m
	top.add_child(r)
	change.call()
	await get_tree().process_frame
	await get_tree().process_frame
	Snd.sfx("page")
	var tw := create_tween(); tw.tween_method(func(v: float): m.set_shader_parameter("p", v), 0.0, 1.0, .85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	r.queue_free(); turning = false
func _clear() -> void:
	get_tree().paused = false
	if scene: scene.queue_free(); scene = null
	if screen: screen.queue_free(); screen = null
	for c in ui.get_children(): c.queue_free()
func _drop_back() -> void:
	if back: back.queue_free(); back = null

func go(name_: String, data := {}) -> void: turn(func(): show_screen(name_, data))
func show_screen(name_: String, data := {}) -> void:
	_clear()
	var s := Screen.new(); s.kind = name_; s.data = data; s.main = self
	if name_ in ["title", "shop", "camp", "name", "result", "words"]:
		var w: String = data.get("world", Data.ORDER[mini(Save.d.unlocked, 4)] if name_ == "title" else world)
		if back == null or back.world != w: _drop_back(); back = Backstage.new(); add_child(back); back.start(w)
		back.pose_for(name_)
	else: _drop_back()
	screen = s; ui.add_child(s)
	Snd.music(Data.w(world).music if name_ in ["result", "words"] else ("ending" if name_ == "ending" else "title"))

func run(w: String, resume := {}) -> void:
	world = w; _clear(); _drop_back()
	var r := RunScene.new(); scene = r; add_child(r); r.process_mode = PROCESS_MODE_PAUSABLE
	r.start(w, w == "paper" and not Save.d.howto and resume.is_empty(), resume)
	r.paused.connect(pause)
	r.finished.connect(func(bag: Array):
		_bank(r); last_run = {bag = bag}; go("camp", {bag = bag, world = w}))
	r.died.connect(func():
		_bank(r); last_run = r.saved()
		overlay("lose", {at = "run"}))
	if resume.is_empty() and Snd.say("w_" + w) >= 0: _chapter(w)
func _chapter(w: String) -> void:
	var c := Data.w(w); var vs := get_viewport().get_visible_rect().size
	var r := UI.ribbon(c.title, minf(vs.x - 50, 940)); r.position = Vector2((vs.x - r.size.x) * .5, vs.y * .23); scene.add_child(r); r.reparent(ui); UI.pop(r, .4, .4, .5)
	var l := UI.label(c.intro, 54, UI.INK, UI.bold(), 22); l.size = Vector2(vs.x, 80); l.position = Vector2(0, r.position.y + r.size.y + 10); ui.add_child(l); UI.fit(l, vs.x - 70); UI.pop(l, .6, .4, .8)
	for n in [r, l]:
		var tw: Tween = n.create_tween(); tw.tween_interval(3.4); tw.tween_property(n, "modulate:a", 0.0, .35); tw.tween_callback(n.queue_free)
func _bank(r: RunScene) -> void:
	if args.has("bot"): print("BANK %s coins %d of %d laid, wolf fetched %d, creatures %d, length %d" % [world, r.got_coins, r.laid_coins, r.fetched, r.caught.size(), r.length])
	Save.d.coins += r.got_coins; r.got_coins = 0; Save.d.xp += r.got_xp; r.got_xp = 0; Save.put()
func boss(w: String, bag: Array) -> void:
	world = w; _clear(); _drop_back(); last_run = {bag = bag}
	var b := BossScene.new(); scene = b; add_child(b); b.process_mode = PROCESS_MODE_PAUSABLE; b.start(w, bag)
	b.paused.connect(pause)
	b.died.connect(func(): overlay("lose", {at = "boss"}))
	b.finished.connect(func(st: Dictionary):
		var n: int = Data.w(w).num; var first: bool = w not in Save.d.cleared
		var coins := (30 + 15 * n if first else 20) + Save.bonus(); var l0 := Save.level()
		Save.d.coins += coins; Save.d.xp += 60
		if first: Save.d.cleared.append(w)
		Save.d.unlocked = maxi(Save.d.unlocked, mini(n, 4))
		if st.best.length() > Save.d.best.length(): Save.d.best = st.best
		if w == "rift": Save.d.finished = true
		Save.put()
		st.merge({world = w, coins = coins, up = Save.level() > l0, first = first})
		if w == "rift": go("words", st)
		else: go("result", st))
func pause() -> void:
	if turning or get_tree().paused or scene == null: return
	Snd.sfx("button"); get_tree().paused = true; Snd.hush(); overlay("pause")
## Hold the page still and explain something.
func explain(kind: String) -> void:
	if turning or get_tree().paused or scene == null: return
	get_tree().paused = true; overlay(kind)
func overlay(kind: String, data := {}) -> void:
	if screen: screen.queue_free()
	var s := Screen.new(); s.kind = kind; s.data = data; s.main = self; screen = s; ui.add_child(s); s.modulate.a = 0; s.create_tween().tween_property(s, "modulate:a", 1.0, .2)
func resume_game() -> void:
	if screen: screen.queue_free(); screen = null
	get_tree().paused = false
func _notification(w: int) -> void:
	if w == NOTIFICATION_APPLICATION_PAUSED or w == NOTIFICATION_APPLICATION_FOCUS_OUT and OS.has_feature("ios"):
		if scene and not get_tree().paused and screen == null and not turning: pause()
