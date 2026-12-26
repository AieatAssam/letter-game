class_name Hero extends Puppet
## Hero seen from behind. State comes from the run or boss scene: speed 0..1, air height, slide 0..1, lean.
const M := 0.00158
var run := 1.0      # 0 standing, 1 running
var air := 0.0      # metres above ground
var vy := 0.0
var slide := 0.0
var lean := 0.0
var phase := 0.0
var cheer := 0.0
var throw_t := 0.0
var girl := false
var bare := false   # cape off, to show the tunic in the wardrobe

func _init() -> void:
	kind = "hero"
	add_part("cape", Vector2(.5, .06), Vector2(.5, .97), M, {cloth = 1.0, keep = 1.0, flutter = .1})
	add_part("shin_l", Vector2(.5, .06), Vector2(.5, .93), M)
	add_part("shin_r", Vector2(.5, .06), Vector2(.5, .93), M)
	add_part("sole_l", Vector2(.5, .06), Vector2(.5, .93), M)
	add_part("sole_r", Vector2(.5, .06), Vector2(.5, .93), M)
	add_part("thigh_l", Vector2(.52, .08), Vector2(.5, .93), M)
	add_part("thigh_r", Vector2(.48, .08), Vector2(.5, .93), M)
	add_part("farm_l", Vector2(.5, .06), Vector2(.5, .85), M)
	add_part("farm_r", Vector2(.5, .06), Vector2(.5, .85), M)
	add_part("uarm_l", Vector2(.62, .14), Vector2(.42, .86), M, {keep = 1.0})
	add_part("uarm_r", Vector2(.38, .14), Vector2(.58, .86), M, {keep = 1.0})
	add_part("torso", Vector2(.5, .06), Vector2(.5, .82), M, {keep = 1.0})      # the tunic never loses its colour either
	add_part("satchel", Vector2(.5, .05), Vector2(.5, .95), M * .82)
	add_part("head", Vector2(.5, .93), Vector2(.5, .1), M)
	add_part("plait", Vector2(.5, .74), Vector2(.5, .1), M, {plait = 1.0})      # the girl's plait again, in front of the cape
	add_part("hat", Vector2(.5, 1.0), Vector2(.5, .1), M)

const HAT := {hat_explorer = [.215, 1.04], hat_flower = [.20, .98], hat_fox = [.10, 1.18], hat_crown = [.30, .92]}   # height above the neck, size
var hat := "hat_none"
func skin(w: String, files := {}) -> void:
	girl = Save.d.girl; hat = Save.d.hat
	files.merge({sole_l = "sole", sole_r = "sole", cape = Save.d.cape, hat = hat})
	if girl: files["head"] = "head_girl"
	files["plait"] = "head_girl"
	parts.head.a = Vector2(.5, .74) if girl else Vector2(.5, .93)
	parts.hat.mi.visible = true
	super.skin(w, files)
	if w == "rift":      # the pencil kingdom has a grey tunic: keep the folded paper one, so its colour shows
		for n in ["torso", "uarm_l", "uarm_r"]:
			var tx := Data.tex("paper", "hero/" + n); setp(n, "tex", tx); parts[n].size = tx.get_size()
	parts.plait.mi.visible = girl
	for c in Data.TUNICS:
		if c[0] == Save.d.tunic:
			for n in ["torso", "uarm_l", "uarm_r"]:
				setp(n, "tint", c[3]); setp(n, "tint_amt", 0.0 if c[0] == "tunic_teal" else 1.0)

## Thigh and knee angles of one leg at this moment.
func gait(s: String, ph: float, r: float) -> Vector2:
	var th := lerpf(0.04, 0.30 + 0.80 * sin(ph), r)
	var kn := lerpf(0.06, 0.28 + 1.55 * pow(maxf(0.0, sin(ph - 1.15 + PI) * .5 + .5), 1.6), r)
	if air > 0.02:
		var k := clampf(air * 2.0, 0, 1)
		# spring off one leg, tuck at the top, reach down to land
		var up := smoothstep(2.0, 7.0, vy); var dn := smoothstep(-2.0, -7.0, vy); var mid := 1.0 - up - dn
		th = lerpf(th, up * (1.30 if s == "l" else -.25) + mid * (1.30 if s == "l" else .95) + dn * (.45 if s == "l" else .12), k)
		kn = lerpf(kn, up * (1.45 if s == "l" else .15) + mid * (1.85 if s == "l" else 1.70) + dn * (.35 if s == "l" else .25), k)
	th = lerpf(th, 1.35, slide)
	kn = lerpf(kn, 0.25 if s == "l" else 0.9, slide)
	return Vector2(th, kn)
func reach(g: Vector2) -> float: return .33 * cos(g.x) + .42 * cos(g.x - g.y)
func leg(s: String, hip: Vector3, g: Vector2) -> void:
	var th := g.x; var kn := g.y
	var out := 0.03 if s == "r" else -0.03
	var K := hip + Vector3(out, -cos(th), -sin(th)) * 0.33
	var F := K + Vector3(-out * .4, -cos(th - kn), -sin(th - kn)) * 0.42
	bone("thigh_" + s, hip, K, 0.0)
	var d := (F - K).normalized()
	var facing := d.dot(view)
	var sole := facing > 0.62
	show_part("shin_" + s, not sole)
	show_part("sole_" + s, sole)
	if sole:
		# foot kicked up: sole towards the reader, never shorter than a real foreshortened boot
		var up := (Vector3.UP - view * view.dot(Vector3.UP)).normalized()
		var along := d - view * facing
		var len2 := maxf(along.length(), 0.62)
		var dir := along.normalized() if along.length() > .1 else -up
		if dir.dot(up) > -0.3: dir = (dir - up * 1.0).normalized()
		bone("sole_" + s, K, K + dir * 0.42 * len2, 0.05)
	else:
		bone("shin_" + s, K, F, 0.02)

func pose(dt: float) -> void:
	t += dt
	phase += dt * lerpf(1.6, 11.6, run)
	var r := run * (1.0 - slide)
	var gl := gait("l", phase, r); var gr := gait("r", phase + PI, r)
	var stand := maxf(maxf(reach(gl), reach(gr)), .60)            # the lower foot carries the weight, so it stays on the page
	var hy := lerpf(stand, .70, clampf(air * 5.0, 0, 1)) + sin(t * 2.2) * 0.008 * (1.0 - run) - slide * 0.40 + air
	var tilt := lean * -0.16 + sin(phase) * 0.035 * r
	var H := Vector3(0, hy, 0)
	var fwd := lerpf(0.02, 0.22, r) - slide * 0.75
	var up := Vector3(sin(-tilt), cos(fwd), -sin(fwd)).normalized()
	var N := H + up * 0.50                               # neck base
	leg("l", H + Vector3(-.105, 0.0, 0), gl)
	leg("r", H + Vector3(.105, 0.0, 0), gr)
	bone("torso", N, H + up * -0.03, 0.06)
	var sh := up.cross(view).normalized()
	for s in ["l", "r"]:
		var sg := -1.0 if s == "l" else 1.0
		var sw := sin(phase + (PI if s == "l" else 0.0)) * r
		var S := N - up * 0.075 + sh * sg * 0.135 * (1.0 if sh.x > 0 else -1.0)
		var ua := lerpf(0.05, 0.1 + sw * 0.85, r)       # forward swing
		var ol := lerpf(0.22, 0.42, r) + cheer * 1.9 + slide * .7 + clampf(air, 0, 1) * (.75 + .35 * smoothstep(0.0, -7.0, vy))
		var E := S + Vector3(sg * sin(ol), -cos(ol) * cos(ua), -sin(ua) * cos(ol)).normalized() * 0.235
		var fa := ua + lerpf(0.18, 1.0, r)
		var fo := lerpf(0.02, 0.34, r) + cheer * 2.7 + slide * .5
		if throw_t > 0 and s == "r":
			ol = lerpf(ol, 2.6, throw_t); var up_e := Vector3(sg * sin(ol), -cos(ol), -.2)
			E = S + ((E - S).normalized() * (1.0 - throw_t) + up_e.normalized() * throw_t).normalized() * 0.235
			fo = lerpf(fo, 3.0, throw_t); fa = lerpf(fa, .3, throw_t)
		var W := E + Vector3(sg * sin(fo), -cos(fa) * cos(fo), -sin(fa) * absf(cos(fo))).normalized() * 0.285
		bone("uarm_" + s, S, E, 0.075 if sw < 0.2 else 0.045)
		bone("farm_" + s, E, W, 0.03 if ua > 0 else 0.07)
	card("head", N + up * 0.005, -tilt * 0.6 + lean * .08, 0.075, Vector2(1, 1.0 + 0.012 * sin(phase * 2) * r))
	if girl: card("plait", N + up * 0.005, -tilt * 0.6 + lean * .08, 0.17, Vector2(1, 1.0 + 0.012 * sin(phase * 2) * r))
	if parts.hat.mi.visible:
		var hd: Array = HAT.get(hat, [.2, 1.0])
		parts.hat.a = Vector2(.5, 1.0 + hd[0] / (parts.hat.size.y * M * hd[1]))
		card("hat", N + up * .005, -tilt * .6 + lean * .08, .10, Vector2.ONE * hd[1])
	bone("satchel", H + up * 0.13 + Vector3(.14, 0, 0) + Vector3(0, sin(phase * 2 + .6) * .014 * r, 0), H + up * -0.13 + Vector3(.17 + sin(phase) * .02 * r, 0, 0), 0.13)
	bone("cape", N + up * 0.055, N + up * lerpf(-.47, -.62, run), 0.10,      # standing still, the cape stops above the skirt of the tunic
		 1.0 + .16 * run)
	show_part("cape", not bare)
	var gust := 0.5 + 0.5 * sin(t * 0.9)
	setp("cape", "wind", Vector3(-lerpf(.10, .50 + .10 * gust, run) - lean * .25, lerpf(.02, .34 + .05 * gust, run) - clampf(vy * .03, -.16, .12) - slide * .22, lerpf(.02, .30, run)))
	setp("cape", "flutter", lerpf(.035, .105, run))
	setp("cape", "rate", lerpf(2.2, 8.5, run))
