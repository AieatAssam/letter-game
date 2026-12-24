shader_type canvas_item;
uniform float amt = 1.0; uniform float seed = 0.0;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 q = UV * 2.0 - 1.0; float a = atan(q.y, q.x); float r = length(q);
	float edge = 0.66 + 0.20 * (n2(vec2(cos(a), sin(a)) * 2.6 + seed) - .3) + .10 * n2(vec2(cos(a), sin(a)) * 7.0 + seed);
	float b = smoothstep(0.0, 0.05, edge - r);
	for (int i = 0; i < 5; i++) { float k = float(i) * 1.7 + seed; vec2 c = vec2(cos(k * 2.1), sin(k * 2.1)) * (.80 + .08 * sin(k)); b = max(b, smoothstep(0.02, 0.0, length(q - c) - .045 - .03 * fract(k))); }
	float n = n2(UV * 5.0 + seed) * .6 + n2(UV * 14.0 + seed) * .4;
	float wipe = smoothstep(n - .12, n + .06, amt * 1.15);
	vec3 col = mix(vec3(.08, .09, .15), vec3(.20, .23, .34), n2(UV * 4.0 + seed) * .8 * smoothstep(.2, .7, r));
	COLOR = vec4(col, b * mix(.16 * step(.02, amt), 1.0, wipe));
}
