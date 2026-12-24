shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "common.gdshaderinc"
// Rift: never drawn, only torn. A painted rip in the page; the storm behind it moves, two eyes look out, golden stitches close it.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;     // curled torn paper
uniform sampler2D storm : source_color, filter_linear_mipmap, repeat_disable;               // storm colour, alpha = where the hole is
uniform float open = 1.0; uniform float anger = 0.0; uniform float flash = 0.0; uniform float eyes = 1.0; uniform float sew = 0.0;
const vec2 ROW[17] = {vec2(0.470,0.470),vec2(0.490,0.497),vec2(0.444,0.533),vec2(0.465,0.544),vec2(0.413,0.717),vec2(0.230,0.671),vec2(0.336,0.819),vec2(0.312,0.642),vec2(0.404,0.574),vec2(0.366,0.529),vec2(0.390,0.578),vec2(0.441,0.537),vec2(0.413,0.514),vec2(0.438,0.493),vec2(0.449,0.462),vec2(0.470,0.470),vec2(0.470,0.470)};
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { return n2(p) * .55 + n2(p * 2.1) * .29 + n2(p * 4.3) * .16; }
float eye(vec2 q, float sg) { q.x *= sg; q -= vec2(.092, 0.0); q = mat2(vec2(.92, .39), vec2(-.39, .92)) * q; float w = .062; float up = .017 * (1.0 - pow(abs(q.x) / w, 2.0)) * (1.0 - anger * .45); float dn = .017 * (1.0 - pow(abs(q.x) / w, 2.0)); return smoothstep(.0035, 0.0, q.y * -1.0 - up) * smoothstep(.0035, 0.0, q.y - dn) * step(abs(q.x), w); }
vec4 swirl(vec2 u, vec2 flow, float k) { return texture(storm, u + flow * (k - .5)); }
void fragment() {
	float t = gtime; float o = clamp(open, 0.0, 1.35);
	vec2 u = UV;
	// closing: the two sides come together along the line of the tear, the flaps settle
	float line = .47 + .012 * sin(u.y * 9.0) * (1.0 - o); float w = max(.012, 1.0 - (1.0 - min(o, 1.0)) * mix(.75, 1.02, smoothstep(0.0, .35, abs(u.y - .42)))) * (1.0 + max(o - 1.0, 0.0) * .25);
	u.x = line + (u.x - line) / w;
	// flaps breathe: ends move, the middle holds still
	vec2 c = u - vec2(.47, .45); float e = smoothstep(.10, .52, length(c)); float am = .010 + .012 * anger;
	u += e * am * vec2(sin(t * 1.5 + u.y * 9.0) + .4 * sin(t * 3.7 + u.y * 21.0), sin(t * 1.25 + u.x * 8.0) + .4 * sin(t * 3.1 + u.x * 19.0));
	vec4 pc = texture(tex, u); float hole = texture(storm, u).a * smoothstep(.02, .20, o); float inb = step(0.0, u.x) * step(u.x, 1.0) * step(0.0, u.y) * step(u.y, 1.0);
	// the painted storm flows inwards and down, two overlapping phases so it never jumps
	vec2 q = u * 5.0; vec2 cu = vec2(fbm(q + vec2(0, t * .16)) - fbm(q + vec2(3.1, t * .16)), fbm(q + vec2(7.7, -t * .13)) - fbm(q + vec2(1.7, 4.2 - t * .13)));
	vec2 fl = cu * .16 + vec2(-.02 * sin(u.y * 9.0), -.075); float p1 = fract(t * .22), p2 = fract(t * .22 + .5); float m = abs(p1 * 2.0 - 1.0);
	vec3 st = mix(swirl(u, fl, p1).rgb, swirl(u, fl, p2).rgb, m); st = st * st * 1.35 + st * .10;
	float fk = step(.62, fract(sin(floor(t * 7.0)) * 91.7)); st += st * fk * .35;                                             // the painted lightning flickers
	st += st * st * exp(-fract(t * .9) * 6.0) * step(.4, fract(sin(floor(t * .9)) * 47.3)) * .9;           // now and then the whole storm lights up
	float rim = smoothstep(.45, .98, texture(storm, u + vec2(0, -.018)).a * .5 + texture(storm, u + vec2(-.012, 0)).a * .5); st *= mix(.45, 1.0, rim);       // shadow of the curled paper
	vec2 eq = vec2(u.x - .485, u.y - .292); eq.y += .004 * sin(t * 1.1); eq.x += .006 * sin(t * .6);
	st *= 1.0 - .55 * smoothstep(.17, .04, length(vec2(abs(eq.x) - .07, eq.y * 1.5))) * eyes;
	float ey = max(eye(eq, 1.0), eye(eq, -1.0)) * eyes; float blink = smoothstep(.015, .05, abs(fract(t * .17) - .5));
	st += exp(-length(vec2(abs(eq.x) - .092, eq.y * 1.5)) * 27.0) * eyes * mix(vec3(.50, .28, .85), vec3(1.0, .28, .40), anger);
	st = mix(st, mix(vec3(1.0, .96, 1.0), vec3(1.0, .82, .74), anger), ey * blink);
	vec3 pap = pc.rgb; pap = mix(pap, pap * vec3(.86, .74, 1.0), .35 * fk * anger);
	vec3 col = mix(pap, st, hole); float a = max(pc.a, hole) * inb * smoothstep(.0, .10, o);
	// golden stitches pull it closed
	float ry = u.y * 16.0; int ri = int(clamp(ry, 0.0, 15.0)); vec2 ex = mix(ROW[ri], ROW[ri + 1], fract(ry)); float cx = (ex.x + ex.y) * .5, hw = min((ex.y - ex.x) * .5, .11) + .035;
	float row = u.y * 22.0; float on = step(floor(row) / 22.0 + .001, sew) * step(.09, u.y) * step(u.y, .93); float sx = (u.x - cx) / hw;
	float bd = abs(fract(row) - .5 + sx * .20); float bar = on * smoothstep(.155, .125, bd) * smoothstep(1.03, .98, abs(sx));
	float bsh = on * smoothstep(.27, .12, abs(fract(row - .10) - .5 + sx * .20)) * smoothstep(1.06, .98, abs(sx)); col *= 1.0 - .45 * bsh * hole - .25 * bsh * (1.0 - hole);
	col = mix(col, mix(vec3(.80, .47, .10), vec3(1.0, .86, .42), smoothstep(.15, .0, bd)), bar); a = max(a, bar * smoothstep(.0, .10, o));
	// soft shadow on the page behind
	float sh = texture(tex, u + vec2(-.012, -.022), 3.5).a * .34 * inb * smoothstep(.0, .10, o);
	float fa = max(a, sh * (1.0 - a)); ALBEDO = mix(mix(vec3(.26, .17, .40), col, a / max(fa, .001) * step(.001, a)), vec3(1.0), flash * a); ALPHA = fa;
}
