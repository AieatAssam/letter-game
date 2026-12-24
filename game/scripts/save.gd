extends Node
## Everything the player keeps. One small JSON file, written after each change that matters.
const PATH := "user://save.json"
const FRESH := {
	name = "", girl = false, coins = 0, xp = 0, wolf = 0, owned = ["cape", "tunic_teal", "hat_none"],
	cape = "cape", tunic = "tunic_teal", hat = "hat_none", unlocked = 0, cleared = [], book = {}, words = {},
	run_lv = 1, spell_lv = 1, music = 1.0, sfx = 1.0, voice = 1.0, intro = false, finished = false, howto = false, howl = false, dots = false, moves = [], best = "", retry = {},
}
var d := {}
func _ready() -> void:
	d = FRESH.duplicate(true)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fresh"): return
	if FileAccess.file_exists(PATH):
		var j = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if j is Dictionary:
			for k in j:
				if FRESH.has(k): d[k] = j[k]
			if j.get("easy", false) and not j.has("run_lv"): d.run_lv = 0; d.spell_lv = 0      # the old Gentle mode
func put() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fresh"): return
	var tmp := PATH + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d)); f.close()
		DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(PATH))
func reset() -> void:
	var keep := {music = d.music, sfx = d.sfx, voice = d.voice}
	d = FRESH.duplicate(true); d.merge(keep, true); put()
func _notification(w: int) -> void:
	if w == NOTIFICATION_APPLICATION_PAUSED or w == NOTIFICATION_WM_CLOSE_REQUEST: put()
## Experience: level 1 at 0, then 100, 250, 450 ...
func level() -> int:
	var l := 1
	while d.xp >= 25 * l * (l + 3): l += 1
	return l
func level_span() -> Vector2:
	var l := level()
	return Vector2(25 * (l - 1) * (l + 2) if l > 1 else 0, 25 * l * (l + 3))
## The challenge the player chose, 0 to 3: [Gentle, Steady, Brave, Heroic]. k is "run" or "spell".
func lv(k: String) -> int: return clampi(int(d[k + "_lv"]), 0, 3)
## The value for the chosen level out of a list of four.
func by(k: String, four: Array) -> Variant: return four[lv(k)]
## Extra coins for each boss: 10 for every step above Steady.
func bonus() -> int: return 10 * (maxi(0, lv("run") - 1) + maxi(0, lv("spell") - 1))
func hearts() -> int: return 3 + (1 if level() >= 3 else 0) + (1 if level() >= 6 else 0)
func creature(world: String, i: int) -> void:
	var k := "%s_%d" % [world, i]
	d.book[k] = int(d.book.get(k, 0)) + 1
