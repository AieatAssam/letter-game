extends SceneTree
# Plays the letter side of every boss fight at all four levels, tricks included, and checks that there is always something useful to say.
# godot --headless --path game -s res://scripts/rack_check.gd
func _init() -> void:
	var W = load("res://scripts/words.gd").new(); W._ready(); var bad := 0
	for lv in 4:
		W.full_len = [3, 3, 4, 4][lv]
		for world in ["paper", "ink", "thread", "glass", "rift"]:
			var fewest := 99; var least_mid := 99; var sum := 0; var n := 0; var stuck := 0
			for seed_ in 40:
				var rng := RandomNumberGenerator.new(); rng.seed = seed_ * 7 + lv
				var bag := []
				for i in seed_ % 9: bag.append_array(W.drop([0, 1, 2][(i + seed_) % 3], rng))
				while bag.size() < 14: bag.append(W.COMMON_L[rng.randi() % W.COMMON_L.length()])
				var used := {}; var r: Array = W.refill([], bag, 9, used, rng)
				for turn in 22:
					var e: Array = W.easy_words(r, used); fewest = mini(fewest, e.size()); sum += e.size(); n += 1
					if e.is_empty(): stuck += 1; break
					# the boss takes letters away, exactly as _limit does
					var free := r.duplicate(); var pool := range(9); var k := 0
					if world in ["thread", "rift", "ink"]:
						for i in 9: var j := rng.randi() % 9; var t: int = pool[i]; pool[i] = pool[j]; pool[j] = t
						for i in pool:
							if k >= 3: break
							var left := free.duplicate(); left.erase(r[i])
							if world != "ink" and W.easy_words(left, used).size() < 3: continue      # ink can be rubbed off, so it is never lost
							if world != "ink": free = left
							k += 1
					e = W.easy_words(free, used); least_mid = mini(least_mid, e.size())
					if e.is_empty(): stuck += 1; break
					if W.hint(free, used, world) == "": stuck += 1
					# half the time throw a short word if there is one, as a child would
					var w: String = e[rng.randi() % e.size()]; var used_l := free
					if rng.randf() < .4 and lv >= 2:
						for c in W.common: if c.length() == 3 and not used.has(c) and W.can_make(c, free): w = c; break
					used[w] = true
					var keep := r.duplicate()
					for l in w: keep.erase(l)
					r = W.refill(keep, bag, 9, used, rng)
			bad += stuck
			print("level %d %s: %d turns, fewest useful words %d, after the boss's trick %d, average %.0f, stuck %d" % [lv, world, n, fewest, least_mid, sum / float(n), stuck])
	print("OK" if bad == 0 else "FAILED"); quit(0 if bad == 0 else 1)
