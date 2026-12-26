extends Node
## Dictionary, word power, letter racks and the wolf's hint.
const VAL := {a=1,e=1,i=1,o=1,u=1,l=1,n=1,s=1,t=1,r=1,d=2,g=2,b=3,c=3,m=3,p=3,f=4,h=4,v=4,w=4,y=4,k=5,j=8,x=8,q=10,z=10}
const COMMON_L := "eeeeeaaaaiiioootttnnnsssrrrllddug"
const MID_L := "mbpcghfwyk"
const RARE_L := "vjxqz"
var all := {}
var common: PackedStringArray
var common_set := {}
var themes := {}
var full_len := 3         # Brave and Heroic: shorter words than this only tap the boss, so they do not count as useful
var short_hit := 1.0      # what a shorter word is worth

func _ready() -> void:
	for w in FileAccess.get_file_as_string("res://words/words.txt").split("\n", false): all[w] = true
	for w in FileAccess.get_file_as_string("res://words/common.txt").split("\n", false):
		if w.length() >= 3 and all.has(w): common.append(w); common_set[w] = true
	for l in FileAccess.get_file_as_string("res://words/themes.txt").split("\n", false):
		var kv := l.split(":"); themes[kv[0]] = {}
		for w in kv[1].split(" ", false): themes[kv[0]][w] = true

func valid(w: String) -> bool: return w.length() >= 3 and all.has(w.to_lower())
func themed(w: String, world: String) -> bool: return themes.get(world, {}).has(w.to_lower())
## 1 short and common, 2 longer or with a less common letter, 4 unusual; doubled if it belongs to this world.
func power(w: String, world: String) -> int:
	w = w.to_lower()
	var s := 0.0
	for c in w: s += VAL.get(c, 1)
	s += 1.5 * maxf(0, w.length() - 4)
	if w.length() >= 5 and not common_set.has(w): s += 3.0
	var p := 1 if s < 8.0 else (2 if s < 14.5 else 4)
	return p * (2 if themed(w, world) else 1)
## Power after the chosen challenge: short words are light taps on the harder levels.
func weak(w: String) -> bool: return w.length() < full_len
func hit(w: String, world: String) -> float: return power(w, world) * (short_hit if weak(w) else 1.0)

func can_make(w: String, letters: Array) -> bool:
	var l := letters.duplicate()
	for c in w:
		var i := l.find(c)
		if i < 0: return false
		l.remove_at(i)
	return true
func easy_words(letters: Array, used: Dictionary) -> Array:
	var out := []
	for w in common:
		if w.length() >= full_len and w.length() <= letters.size() and not used.has(w) and can_make(w, letters): out.append(w)
	return out
func hint(letters: Array, used: Dictionary, world: String) -> String:
	var best := ""; var bp := 0.0
	for w in easy_words(letters, used):
		var p: float = power(w, world) + w.length() * .1
		if p > bp: bp = p; best = w
	return best

## The letters a creature drops, as places in the word it guarded: a vowel, a surprise, and the strongest one or two from bigger creatures.
func drop(kind: int, w: String, rng: RandomNumberGenerator) -> Array:
	w = w.to_lower(); var left := range(w.length()); var out := []
	for i in left: var j := rng.randi() % left.size(); var t: int = left[i]; left[i] = left[j]; left[j] = t      # ties fall differently each time
	for k in kind:
		var best: int = left[0]
		for i in left: if VAL.get(w[i], 1) > VAL.get(w[best], 1): best = i
		out.append(best); left.erase(best)
	for i in left: if w[i] in "aeiou": out.append(i); left.erase(i); break
	while left.size() and out.size() < kind + 2: out.append(left.pop_back())
	out.sort(); return out

## A short meaning, or nothing if neither dictionary has one. The file is only read while a page needs it.
func meanings(ws: Array) -> Dictionary:
	var out := {}; var t := FileAccess.get_file_as_bytes("res://words/meanings.txt").get_string_from_utf8()
	for w in ws:
		var i := t.find("\n" + w + "\t")
		if i >= 0: i += w.length() + 2; out[w] = t.substr(i, t.find("\n", i) - i)
	return out
## A hero's name may be anything but a slur or a rude word. The list is stored as hashes, so it cannot be read.
func name_ok(n: String) -> bool:
	n = n.to_lower(); var l := {}
	for h in FileAccess.get_file_as_string("res://words/names.txt").split("\n", false): l[h] = true
	if l.has(("rift:" + n).sha256_text().left(12)): return false
	for i in n.length():
		for k in range(4, n.length() - i + 1): if l.has("*" + ("rift:" + n.substr(i, k)).sha256_text().left(12)): return false
	return true

## Refill a rack to n letters from the bag. Always leaves enough everyday words that a young reader can win.
func refill(keep: Array, bag: Array, n: int, used: Dictionary, rng: RandomNumberGenerator) -> Array:
	var need := n - keep.size()
	for attempt in 80:
		var pool := bag.duplicate()
		for c in keep: pool.erase(c)
		var add := []
		for i in need:
			if pool.size() and rng.randf() < .8: add.append(pool.pop_at(rng.randi() % pool.size()))
			else: add.append(COMMON_L[rng.randi() % COMMON_L.length()])
		var r := keep + add
		var v := 0
		for c in r: v += int(c in "aeiou")
		if v < 2 or v > n - 3: continue
		if r.has("q") and not r.has("u"): add[add.size() - 1 if add.size() and add[-1] != "q" else 0] = "u"; r = keep + add
		if easy_words(r, used).size() >= 4: return r
	# plant everyday words until there is enough to say
	for k in 60:
		var r := keep.duplicate()
		if k > 20: r = r.slice(0, maxi(0, r.size() - (k - 18) / 4))
		var w := common[rng.randi() % common.size()]
		if used.has(w) or w.length() < full_len: continue
		for c in w: if not r.has(c) and r.size() < n: r.append(c)
		while r.size() < n: r.append(COMMON_L[rng.randi() % COMMON_L.length()])
		if easy_words(r, used).size() >= 3: return r
	return "aeinrstlo".substr(0, n).split("")
