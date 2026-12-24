class_name Wolf extends Puppet
const M := 0.00150
var run := 1.0
var air := 0.0
var lean := 0.0
var phase := 0.0
var stage := 1       # 0 pup, 1 guardian, 2 storm wolf
var howl := 0.0
var duck := 0.0

func _init() -> void:
	kind = "wolf"
	add_part("fleg_l", Vector2(.62, .08), Vector2(.38, .93), M * .8)
	add_part("fleg_r", Vector2(.38, .08), Vector2(.62, .93), M * .8)
	add_part("hup_l", Vector2(.62, .16), Vector2(.55, .9), M)
	add_part("hup_r", Vector2(.38, .16), Vector2(.45, .9), M)
	add_part("hlo_l", Vector2(.68, .08), Vector2(.36, .92), M * .82)
	add_part("hlo_r", Vector2(.32, .08), Vector2(.64, .92), M * .82)
	add_part("pad_l", Vector2(.5, .5), Vector2(.5, .9), M * .62)
	add_part("pad_r", Vector2(.5, .5), Vector2(.5, .9), M * .62)
	add_part("body", Vector2(.5, .06), Vector2(.5, .9), M * 1.12)
	add_part("ribbon", Vector2(.03, .84), Vector2(.97, .2), M * .82, {cloth = 2.0, keep = 1.0, flutter = .12})
	add_part("scarf", Vector2(.5, .5), Vector2(.5, .9), M * .82, {keep = 1.0})
	add_part("head", Vector2(.5, .88), Vector2(.5, .1), M)
	add_part("tail", Vector2(.08, .12), Vector2(.9, .5), M, {cloth = 3.0, flutter = .1, rate = 6.0})

func skin(w: String, files := {}) -> void:
	files.merge({pad_l = "pad", pad_r = "pad"})
	stage = Save.d.wolf
	files.merge([{head = "head_pup", tail = "tail_pup"}, {body = "body_guard"}, {head = "head_storm", body = "body_storm", tail = "tail_storm"}][stage])
	parts.head.a = [Vector2(.5, .86), Vector2(.5, .88), Vector2(.5, .56)][stage]
	parts.tail.a = [Vector2(.30, .80), Vector2(.08, .12), Vector2(.10, .66)][stage]
	super.skin(w, files)
	scale = Vector3.ONE * [.74, 1.0, 1.14][stage]

func pose(dt: float) -> void:
	t += dt
	phase += dt * lerpf(1.5, 11.0, run)
	var r := run
	var pit := sin(phase) * 0.055 * r                     # gallop rock
	var g := {}; var he := lerpf(.5, .18, duck); var fe := he
	for s in ["l", "r"]:
		var ph := phase + (0.0 if s == "l" else 0.55)
		var th := lerpf(0.1, .08 + sin(ph) * .72, r)
		var kn := lerpf(-0.12, -.12 + maxf(0.0, -sin(ph - .9)) * -1.15, r)
		var ft := lerpf(0.02, .10 + sin(ph + 2.5) * .85, r)
		if air > .05: th = -.5; kn = -.6; ft = 1.1
		if duck > 0: th = lerpf(th, -1.18 + sin(ph) * .16, duck); kn = lerpf(kn, 2.36, duck); ft = lerpf(ft, 1.36 + sin(ph) * .14, duck)      # legs fold, belly low
		g[s] = [th, kn, ft]
		he = maxf(he, cos(th) * .27 + cos(th + kn) * .33); fe = maxf(fe, cos(ft) * .64)
	var hop := (.5 + .5 * sin(phase + .7)) * .035 * r + air
	var R := Vector3(sin(t * 1.3) * .006, he + .03 + hop * (1.0 - .6 * duck) - duck * .03, 0.26)       # each pair of legs carries its own end of the wolf
	var S := Vector3(lean * .06, fe + .14 + (hop + pit * .3) * (1.0 - .6 * duck) - duck * .10, -0.36 + duck * .24)
	for s in ["l", "r"]:
		var sg := -1.0 if s == "l" else 1.0
		var th: float = g[s][0]; var kn: float = g[s][1]; var ft: float = g[s][2]
		var hip := R + Vector3(sg * .135, -.02, .03)
		var K := hip + Vector3(sg * .02, -cos(th), -sin(th)) * .27
		var F := K + Vector3(sg * .01, -cos(th + kn), -sin(th + kn)) * .33
		bone("hup_" + s, hip, K, 0.05, 1.18)
		bone("hlo_" + s, K, F, 0.045, 1.42)
		var d := (F - K).normalized()
		var kicked := d.dot(view) > .55
		show_part("pad_" + s, kicked)
		if kicked: card("pad_" + s, F, sg * -.1, .06, Vector2(1, clampf(d.dot(view), .5, 1)))
		var fs := S + Vector3(sg * .115, -.12, 0)
		bone("fleg_" + s, fs, fs + Vector3(sg * .02, -cos(ft), -sin(ft)) * .64, 0.0, 1.3)
	var hl := howl
	bone("body", S + Vector3(0, .10, 0), R + Vector3(0, -.15 + duck * .07, .04), 0.07, 1.14 + duck * .16)
	var N := S + Vector3(0, .10, -.10)
	card("scarf", N + Vector3(0, .03, 0), .04 + lean * -.1, 0.12, Vector2(1.12, .95))
	card("head", N + Vector3(lean * .05, .035 - duck * .12 + sin(phase + .4) * .015 * r, -.04), lean * -.12 + sin(t * .8) * .03 * (1 - r), 0.13, Vector2(1.08, 1.08 - .12 * hl))
	card("ribbon", N + Vector3(.10, .02, .06), .12, 0.17)
	setp("ribbon", "flutter", lerpf(.03, .10, run))
	setp("ribbon", "rate", lerpf(2.5, 9.0, run))
	setp("ribbon", "wind", Vector3(lerpf(-.35, 0.0, run) - lean * .2, lerpf(-.45, .02, run), .1))
	var tw := sin(phase * .5) * .22 * r + sin(t * 2.4) * .16 * (1.0 - r)
	card("tail", R + Vector3(-.01, -.05, .12), -.35 + tw + .12 * r, 0.16)

# ------------------------------------------------------------------ getting out of the way
const LANE := 1.45
const HALF := .98          # half an obstacle plus half a wolf
var at := Vector3(.95, 0, .12); var up := 0.0; var side := 1.0; var bumps := 0; var _bad := false
## Moves the wolf beside the hero and past whatever comes. hx, lane: the hero. v: metres a second.
## rows: [{dz = metres ahead of the hero, k = {lane: "low" | "tear" | "hang" | "tall" | "pillar"}}]. It goes round, over or under, never through.
func dodge(dt: float, hx: float, lane: int, rows: Array, v: float, want := INF) -> void:
	v = maxf(v, 1.0)
	if lane == 1: side = -1.0
	elif lane == -1: side = 1.0
	var close := []; var hang_near := false
	for r in rows:
		if r.dz > -1.0 and r.dz < v * .95: close.append(r)
		if r.dz > -1.2 and r.dz < v * .5 and "hang" in r.k.values(): hang_near = true
	# where to be: this side, the other side, just ahead of the hero, or any lane that is free
	var spots := [Vector2(hx + side * HALF, 0), Vector2(hx - side * HALF, 0), Vector2(lane * LANE + side * .12, -1.15)]
	if want != INF: spots.push_front(Vector2(want, 0))
	for l in [0, -1, 1]: spots.append(Vector2(l * LANE, -1.15 if absf(l * LANE - hx) < .8 else 0.0))
	var go: Vector2 = spots[0]; var found := false
	for s in spots:
		if absf(s.x) > LANE + .15 and close.size() or absf(s.x) > 2.5: continue
		if not close.any(func(r): return _shut(r, s.x)): go = s; found = true; break
	if not found and close.size():      # only the first row matters now
		for s in spots: if absf(s.x) <= LANE + .15 and not _shut(close[0], s.x): go = s; break
	if signf(go.x - hx) != 0 and absf(go.x - hx) > .5: side = signf(go.x - hx)
	var cross := (at.x - hx) * (go.x - hx) < 0 and absf(at.x - go.x) > .9
	if cross and at.y <= 0 and up <= 0 and not hang_near: up = 5.2
	at.z = lerpf(at.z, .12 + (-1.15 if cross else go.y), 1.0 - exp(-dt * (13.0 if cross else 6.0)))
	var nx := lerpf(at.x, go.x, 1.0 - exp(-dt * 10.0)); var low := false
	for r in close:
		var dz: float = r.dz + at.z
		for l in r.k:
			var c: float = l * LANE; var kind: String = r.k[l]
			if kind in ["tall", "pillar"]:
				if dz < .75 and dz > -.6 and at.y < 1.75 and absf(nx - c) < HALF + .02:       # beside it: do not step in
					nx = c + (HALF + .02) * (signf(at.x - c) if at.x != c else 1.0) if absf(at.x - c) > .55 else at.x
			if absf(at.x - c) > {tear = 9.0, hang = .9}.get(kind, HALF): continue
			if kind == "hang":
				if dz < maxf(1.6, v * .24) and dz > -.85: low = true
			elif kind != "pillar" and dz > .05:
				var need: float = {low = 1.0, tear = .5, tall = 2.0}[kind]; var t := dz / v
				if t < (.46 if kind == "tall" else .32) and at.y + up * t - 11.0 * t * t < need: up = minf((need - at.y + 11.0 * t * t) / t, 11.0)
	at.x = nx
	if low and at.y > 0: up = minf(up, -10.0)
	duck = move_toward(duck, 1.0 if low or Main.args.has("duck") else 0.0, dt * 11.0)
	if at.y > 0 or up > 0:
		at.y += up * dt; up -= 22.0 * dt
		if at.y <= 0: at.y = 0; up = 0
	air = at.y
	lean = lerpf(lean, clampf((go.x - at.x) * 1.2, -1, 1), 1.0 - exp(-dt * 10.0))
	if Main.args.has("nododge"): at = Vector3(.72, 0, .12); duck = 0      # proves that the robot does notice
	var bad := false      # counted by the robot
	for r in close:
		if absf(r.dz + at.z) > .22: continue
		for l in r.k:
			if absf(at.x - l * LANE) < (.80 if r.k[l] != "tear" else 9.0) and ((r.k[l] == "low" and at.y < .55) or (r.k[l] == "tear" and at.y < .05) or (r.k[l] == "hang" and (duck < .7 or at.y > .2)) or (r.k[l] == "tall" and at.y < 1.4) or r.k[l] == "pillar"): bad = true
	if bad and not _bad:
		bumps += 1
		if Main.args.has("bot"): print("WOLF BUMP at %s going to %s lane %d v %.1f rows %s" % [at, go, lane, v, str(close)])
	_bad = bad
func _shut(r: Dictionary, x_: float) -> bool:
	var ks := []
	for l in r.k: if absf(l * LANE - x_) < (.9 if r.k[l] == "hang" else HALF - .02): ks.append(r.k[l])
	return "tall" in ks or "pillar" in ks or ("hang" in ks and "low" in ks)      # it cannot jump and duck at once
