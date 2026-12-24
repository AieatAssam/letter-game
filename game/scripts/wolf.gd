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
