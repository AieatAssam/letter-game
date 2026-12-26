extends SceneTree
# App Store pictures at Apple's exact sizes, taken from the real game on a Mac. tools/store_shots.sh runs it for every picture:
#   godot --path game --audio-driver Dummy --fixed-fps 60 -s "$PWD/tools/store_shots.gd" -- --fresh --fixed --moment=catch --format=iphone-6.9 --out=FILE.png
# --moment is a key of MOMENTS (the robot plays until that moment comes) or of ART (a posed scene with no words or buttons).
const FORMATS := {"iphone-6.3": Vector2i(1206, 2622), "iphone-6.9": Vector2i(1320, 2868), "ipad-13": Vector2i(2064, 2752)}
const ART := {"header": Vector2i(3840, 1646), "search-results": Vector2i(3840, 2560)}
## go: what to open. when: what to wait for in a run, once nth words are won. after: seconds from then to the picture. save: what the player already has.
## In a boss fight the bag holds letters won in the run, the seed deals a rack from them, and spell is a word to make from that rack.
const MOMENTS := {
	"catch": {go = "run", world = "paper", when = "catch", nth = 4, after = .75, save = {wolf = 1, coins = 40}},
	"naiad": {go = "boss", world = "paper", spell = "water", bag = "riverwatelyposn", seed = 24, after = .5, save = {}},
	"word": {go = "run", world = "paper", when = "won", nth = 3, after = 1.2, save = {wolf = 1, coins = 60}},
	"ink": {go = "run", world = "ink", when = "open", nth = 3, after = 0.0, save = {wolf = 1, coins = 52, cape = "cape_leaf"}},
	"phoenix": {go = "boss", world = "glass", spell = "rainbow", bag = "lightrainbowsn", seed = 324, throw = true, after = .52, save = {wolf = 2, cape = "cape_star"}},
	"thread": {go = "run", world = "thread", when = "open", nth = 3, after = 0.0, save = {wolf = 2, coins = 71, hat = "hat_fox", cape = "cape_patch"}},
	"glass": {go = "run", world = "glass", when = "catch", nth = 4, after = .75, save = {wolf = 2, coins = 95, girl = true}},
	"rift": {go = "boss", world = "rift", spell = "dream", bag = "storyhopewdream", seed = 25, after = .5, save = {wolf = 2}},
	"shop": {go = "shop", world = "paper", data = {tab = 2}, after = 2.5, save = {wolf = 1, coins = 320, unlocked = 1, girl = true, cape = "cape_leaf", owned = ["cape", "tunic_teal", "hat_none", "cape_leaf"]}},
	"words": {go = "words", world = "ink", data = {log = ["octopus", "wave", "lantern", "shell", "storm", "paint", "moon", "tide"]}, after = 2.5, save = {wolf = 1, coins = 147, unlocked = 2}},
}
var a := {}
func _initialize() -> void:
	for s in OS.get_cmdline_user_args(): var kv := s.trim_prefix("--").split("="); a[kv[0]] = kv[1] if kv.size() > 1 else "1"
	go.call_deferred()
func frames(n: int) -> void: for i in n: await process_frame
func secs(s: float) -> void: await frames(roundi(s * 60))
func go() -> void:
	seed(int(a.get("seed", "3")))
	var size: Vector2i = ART[a.moment] if ART.has(a.moment) else FORMATS[a.format]
	var view: Viewport = root
	if ART.has(a.moment):      # drawn off screen, because a Mac window this large can hang
		view = SubViewport.new(); view.size = size; view.msaa_3d = root.msaa_3d; view.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(view)
		await art(a.moment, view)
	else:
		root.borderless = true; root.size = size; root.position = Vector2i.ZERO
		await frames(3); await moment(MOMENTS[a.moment])
	await RenderingServer.frame_post_draw
	var img := view.get_texture().get_image()
	if img.get_size() != size: push_error("%s came out at %s" % [a.moment, img.get_size()]); quit(1); return
	img.convert(Image.FORMAT_RGB8); img.save_png(a.out); quit()

# ------------------------------------------------------------------ the game itself
func moment(m: Dictionary) -> void:
	var save: Node = root.get_node("Save")
	for k in ["howto", "howl", "intro"]: save.d[k] = true
	save.d.words["_boss"] = true
	for k in m.save: save.d[k] = m.save[k]
	var args: Dictionary = load("res://scripts/main.gd").args; args.world = m.world
	if m.has("seed"): args.seed = str(m.seed)
	if m.go == "run": args.go = "run"; args.bot = "1"      # the robot runs
	change_scene_to_file("res://main.tscn")
	while current_scene == null: await process_frame
	var main := current_scene
	match m.go:
		"run":
			var n := 0
			while not ready_for(m, main):
				await process_frame; n += 1
				if n > 60 * 240: push_error("%s never came" % a.moment); quit(1); return
		"boss": main.boss(m.world, Array(m.bag.split(""))); await spell(main.scene, m)
		_:
			var words: Node = root.get_node("Words"); var data: Dictionary = m.data.duplicate(); data.world = m.world
			if data.has("log"): data.log = data.log.map(func(w): return [w, words.hit(w, m.world)])
			main.world = m.world; main.show_screen(m.go, data)
			if data.has("tab"): main.screen.tab = data.tab; main.screen.rebuild()
	await secs(float(a.get("after", m.after)))
func ready_for(m: Dictionary, main: Node) -> bool:
	var s: Node = main.scene
	if s == null or main.turning: return false
	match m.when:
		"catch": return s.state == "catch" and s.ei >= m.nth
		"won": return s.won.size() >= m.nth
		"open":      # a clear view: some way after a catch, things to dodge just ahead
			if s.state != "run" or s.ei < m.nth or is_instance_valid(s.said) or is_instance_valid(s.word_c) or s.inv > 0: return false
			return s.obs.any(func(o): return o.z - s.dist() > 5.5 and o.z - s.dist() < 8.0) and s.coins.filter(func(c): return not c.got and c.z - s.dist() < 14 and c.z > s.dist()).size() > 2
	return false

func spell(s: Node, m: Dictionary) -> void:
	while s.state != "spell" or s.desk.modulate.a < 1.0: await process_frame
	await secs(.5)
	for ch in m.spell:
		for t in s.tiles: if t.ch == ch and t not in s.word and t.usable(): s._toggle(t); break
		await secs(.15)
	if s._text() != m.spell: push_error("%s: the rack does not hold %s" % [a.moment, m.spell])
	if m.has("throw"): await secs(.3); s._throw()

# ------------------------------------------------------------------ the header and search results pictures
## Everything that matters stays inside the areas Apple never crops: x 1097 to 2743, y 493 to 1154 of the header, and
## x 836 to 3004, y 765 to 1795 of the search results picture.
func art(which: String, view: SubViewport) -> void:
	var stage: Node3D = load("res://scripts/stage.gd").new(); view.add_child(stage); stage.setup("paper", int(a.get("seed", "11")))
	var hero: Node3D = load("res://scripts/hero.gd").new(); stage.add_child(hero); hero.skin("paper")
	root.get_node("Save").d.wolf = 1
	var wolf: Node3D = load("res://scripts/wolf.gd").new(); stage.add_child(wolf); wolf.skin("paper")
	stage.advance(0, float(a.get("at", "6")))
	var cam: Camera3D = stage.cam; var wide := which == "header"
	cam.fov = float(a.get("fov", "38" if wide else "46"))
	cam.position = Vector3(0, float(a.get("y", "2.5")), float(a.get("z", "7.2" if wide else "6.4")))
	cam.rotation.x = deg_to_rad(float(a.get("pitch", "-12.5" if wide else "-13")))
	fit_back(stage)
	hero.position = Vector3(-.72, 0, 0); wolf.position = Vector3(.68, 0, .1)
	for p in [hero, wolf]:
		var b: Node3D = stage.blob(.86 if p == hero else .70, .50 if p == hero else 1.05, .50); b.position = Vector3(p.position.x, .016, p.position.z); stage.add_child(b)
	# letters caught on the wind
	var spots := [["W", -1.42, 1.22, -1.2, .16], ["O", -.52, 1.42, -1.4, -.08], ["R", .42, 1.42, -1.4, .08], ["D", 1.34, 1.22, -1.2, -.16]] if not wide else []
	for s in spots: tile(stage, s[0], Vector3(s[1], s[2], s[3]), s[4])
	if wide:
		var d: Node3D = stage.card("cr_3", 1.5, 0.0, {rob_amt = 0.0}); d.position = Vector3(float(a.get("dx", "-.05")), float(a.get("dy", ".12")), -5.0); stage.add_child(d)
		var b: Node3D = stage.blob(1.5, .6, .45); b.position = Vector3(d.position.x, .02, -4.95); stage.add_child(b)
	for i in int(a.get("pose", "47")):
		for p in [hero, wolf]: p.view = (cam.global_position - p.global_position - Vector3(0, .8, 0)).normalized(); p.pose(1 / 60.0)
		stage.time += 1 / 60.0; await process_frame
## The painted distance, wide enough for this lens and lined up with the edge of the page.
func fit_back(stage: Node3D) -> void:
	var cam: Camera3D = stage.cam; var D := 200.0; var hv := 2.0 * D * tan(deg_to_rad(cam.fov * .5)); var asp: float = float(cam.get_viewport().size.x) / cam.get_viewport().size.y
	var t: Vector2 = root.get_node("Data").tex("paper", "backdrop").get_size(); var bw := maxf(hv * asp * 1.06, hv); var bh := maxf(bw * t.y / t.x, hv * 1.2); bw = bh * t.x / t.y
	stage.back.scale = Vector3(bw, bh, 1); stage.back.position = Vector3(0, D * tan(-cam.rotation.x) - D * .115 + bh * (.5 - stage.cfg.horizon), -D)
func tile(stage: Node3D, ch: String, at: Vector3, turn: float) -> void:
	var n := Node3D.new(); n.position = at; n.rotation.z = turn; stage.add_child(n)
	var c: Node3D = stage.card("tile_gold", .62, 0.0, {rob_amt = 0.0}); n.add_child(c)
	var l := Label3D.new(); l.text = ch; l.font = load("res://scripts/ui.gd").bold(); l.font_size = 256; l.pixel_size = .0014; l.modulate = Color("4a2f24"); l.outline_size = 0; l.position = Vector3(0, .325, .03); l.shaded = false; n.add_child(l)
