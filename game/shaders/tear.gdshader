shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "common.gdshaderinc"
// a hole Rift has torn in the page: white torn fibre around a violet storm
instance uniform float seed = 0.0;
varying vec2 m; varying float dist;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { return n2(p) * .5 + n2(p * 2.1) * .27 + n2(p * 4.3) * .15 + n2(p * 9.1) * .08; }
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	m = (UV - 0.5) * vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz));
	dist = -w.z;
	w = bend_world(w);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}
void fragment() {
	vec2 hs = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz)) * 0.5;
	vec2 q = m / (hs * 0.92);
	float base = 1.0 - pow(pow(abs(q.x), 3.0) + pow(abs(q.y), 2.2), 0.42);
	float rag = (n2(m * 1.7 + seed) - .5) * .55 + (n2(m * 5.0 + seed) - .5) * .24 + (n2(m * 16.0 + seed) - .5) * .09;
	float d = base * 1.1 + rag * .75 - 0.06;
	float hole = smoothstep(0.16, 0.20, d);
	float lip = smoothstep(0.0, 0.02, d);
	vec2 s = m * 1.4 + vec2(gtime * .25, gtime * .55 + seed);
	float c = fbm(s + fbm(s * 1.7) * 1.6);
	vec3 storm = mix(vec3(.13, .05, .22), vec3(.50, .24, .66), smoothstep(.35, .72, c));
	float bolt = 1.0 - smoothstep(0.0, 0.035, abs(fbm(m * 1.9 + vec2(0.0, floor(gtime * 7.0))) - .5));
	storm += bolt * vec3(.75, .6, .95) * step(.72, fract(gtime * .9 + seed));
	storm *= mix(.45, 1.0, smoothstep(.18, .5, d));
	vec3 pap = vec3(1.0, .985, .95) * (0.86 + 0.14 * n2(m * 22.0)) * mix(.80, 1.0, smoothstep(.17, .05, d));
	vec3 col = mix(pap, storm, hole);
	ALBEDO = mix(col, fog_col.rgb, smoothstep(fog_range.x, fog_range.y, dist) * .85);
	ALPHA = lip;
}
