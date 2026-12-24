extends Node
## Sound effects, narration and crossfading music.
var pool: Array[AudioStreamPlayer] = []
var ma := AudioStreamPlayer.new()
var mb := AudioStreamPlayer.new()
var vp := AudioStreamPlayer.new()
var cur := ""
var duck := 0.0
var trace := "--bot" in OS.get_cmdline_user_args()   # the robot's log also lists what is played
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for i in 12:
		var p := AudioStreamPlayer.new(); add_child(p); pool.append(p)
	for p in [ma, mb, vp]: add_child(p)
func sfx(n: String, pitch := 1.0, vol := 0.0) -> void:
	if Save.d.sfx <= 0.01: return
	var path := "res://audio/sfx/%s.wav" % n
	if not ResourceLoader.exists(path): return
	var best := pool[0]
	for p in pool:
		if not p.playing: best = p; break
	best.stream = load(path); best.pitch_scale = pitch; best.volume_db = linear_to_db(Save.d.sfx) + vol; best.play()
func music(n: String) -> void:
	if n == cur: return
	cur = n
	if trace: print("BOT music ", n, "" if n == "" or ResourceLoader.exists("res://audio/music/%s.ogg" % n) else " MISSING")
	var t := ma; ma = mb; mb = t
	var path := "res://audio/music/%s.ogg" % n
	if n != "" and ResourceLoader.exists(path):
		var s: AudioStream = load(path)
		if s is AudioStreamOggVorbis: s.loop = true
		ma.stream = s; ma.volume_db = -60; ma.play()
	else: ma.stop()
func say(n: String) -> float:
	vp.stop()
	var path := "res://audio/voice/%s.ogg" % n
	if trace: print("BOT voice ", n, "" if ResourceLoader.exists(path) else " MISSING")
	if Save.d.voice <= 0.01 or not ResourceLoader.exists(path): return 0.0
	vp.stream = load(path); vp.volume_db = linear_to_db(Save.d.voice); vp.play()
	return vp.stream.get_length()
func hush() -> void: vp.stop()
func _process(dt: float) -> void:
	duck = move_toward(duck, 1.0 if vp.playing else 0.0, dt * 3)
	var v := linear_to_db(maxf(Save.d.music, 0.0001)) - 5.0 - 7.0 * duck
	ma.volume_db = move_toward(ma.volume_db, v, dt * 45)
	mb.volume_db = move_toward(mb.volume_db, -60, dt * 45)
	if mb.playing and mb.volume_db < -58: mb.stop()
