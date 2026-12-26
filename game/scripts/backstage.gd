class_name Backstage extends Node
## The living page behind the menus.
var world := "paper"; var stage: Stage; var hero: Hero; var wolf: Wolf; var mode := "title"; var v := 2.4; var side := 0.0; var zoom := 0.0; var z := 0.0
func start(w: String) -> void:
	world = w; stage = Stage.new(); add_child(stage); stage.setup(w, 11)
	hero = Hero.new(); stage.add_child(hero); wolf = Wolf.new(); stage.add_child(wolf); dress()
	for p in [hero, wolf]:
		var b := stage.blob(.86 if p == hero else .70, .50 if p == hero else 1.05, .50); b.position.y = .016; stage.add_child(b); p.set_meta("blob", b)
	stage.advance(0, 6.0)
func dress() -> void: hero.skin(world); wolf.skin(world)
func pose_for(k: String) -> void: mode = k; hero.bare = false; dress()
func _process(d: float) -> void:
	var dt := minf(d, .05) if not Main.args.has("fixed") else 1 / 60.0
	var moving := mode == "title"
	v = move_toward(v, 5.5 if moving else 0.0, dt * 6)
	stage.advance(dt, v * dt)
	hero.run = clampf(v / 5.5, 0, 1) * .8; wolf.run = hero.run
	hero.cheer = move_toward(hero.cheer, .9 if mode in ["result", "words"] else 0.0, dt * 3)
	var close := mode in ["shop", "camp", "result", "words", "name"]; zoom = lerpf(zoom, 1.0 if close else 0.0, 1.0 - exp(-dt * 5))
	var s := get_viewport().get_visible_rect().size; var port := s.x < s.y
	var hz := -2.0 * (1.0 - zoom) if port else -1.2 * (1.0 - zoom)
	hero.position = Vector3(-.62, 0, hz); wolf.position = Vector3(.40 if Save.d.wolf == 2 else .62, 0, .1 + hz)
	stage.cam.position = stage.cam_home.lerp(Vector3(0.0 if port else 1.35, 1.75, 4.6 if port else 4.1), zoom); stage.cam.rotation.x = lerpf(deg_to_rad(-11), deg_to_rad(-26 if port else -12), zoom)
	stage.cam_x = 0
	for p in [hero, wolf]:
		p.view = (stage.cam.global_position - p.global_position - Vector3(0, .8, 0)).normalized(); p.pose(dt)
		p.get_meta("blob").position = Vector3(p.position.x, .016, p.position.z)
