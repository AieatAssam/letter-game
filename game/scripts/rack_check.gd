extends SceneTree
# simulate boss fights by a young reader using only everyday words of 3-4 letters
func _init() -> void:
	var W = load("res://scripts/words.gd").new(); W._ready()
	for kind in ["none", "easy", "rare"]:
		var worst := 99; var sum := 0; var n := 0; var stuck := 0; var short0 := 0; var dup := 0; var racks := 0
		for seed_ in 60:
			var rng := RandomNumberGenerator.new(); rng.seed = seed_
			var bag := []
			if kind != "none":
				for i in 8: bag.append_array(W.drop((2 if kind == "rare" else i % 2), rng))
			while bag.size() < 14: bag.append(W.COMMON_L[rng.randi() % W.COMMON_L.length()])
			var used := {}; var r: Array = W.refill([], bag, 9, used, rng)
			for turn in 14:
				var e: Array = W.easy_words(r, used); var s := e.filter(func(x): return x.length() <= 4)
				racks += 1; worst = mini(worst, e.size()); sum += e.size(); n += 1
				if s.is_empty(): short0 += 1
				if e.is_empty(): stuck += 1; break
				var c := {}
				for l in r: c[l] = c.get(l, 0) + 1
				if c.values().max() > 3: dup += 1
				var w: String = s[rng.randi() % s.size()] if s.size() else e[0]
				used[w] = true
				var keep := r.duplicate()
				for l in w: keep.erase(l)
				r = W.refill(keep, bag, 9, used, rng)
		print(kind, " racks ", racks, " fewest everyday words ", worst, " average ", sum / float(n), " stuck ", stuck, " no short word ", short0, " 4+ same letter ", dup)
	quit()
