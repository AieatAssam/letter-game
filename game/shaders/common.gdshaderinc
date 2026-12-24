global uniform vec2 bend;
global uniform vec4 fog_col : source_color;
global uniform vec2 fog_range;
global uniform float colour_a;   // colour level outside the wave
global uniform float colour_b;   // colour level inside the wave
global uniform float rob_g;      // dark worlds fade to pale paper too, not to flat grey
global uniform float colour_wave; // radius of the wave in metres
global uniform vec2 popup;
global uniform float gtime;

global uniform vec4 page : source_color;   // robbed paper, light
global uniform vec4 lead : source_color;   // and its pencil lines
global uniform float dusk;                 // night worlds fade to a dusky two-tone print, not to pale paper

vec3 bend_world(vec3 w) {
	float d = max(0.0, -w.z - 3.0);
	w.y -= d * d * bend.y;
	w.x += d * d * bend.x;
	return w;
}
// Rift has robbed this place: paint drains to blank page, only a faint pencil value stays
vec3 rob(vec3 c, float level) {
	float l = pow(dot(c, vec3(0.3, 0.59, 0.11)), rob_g);
	vec3 blank = mix(lead.rgb + 0.19, page.rgb, smoothstep(0.02, 0.80, l));
	return max(mix(blank, c, level), vec3(0.0));
}
vec3 horizon(float x, vec3 l, vec3 m, vec3 r) { return mix(mix(l, m, smoothstep(0.0, .5, x)), r, smoothstep(.5, 1.0, x)); }
// the same, for painted surfaces: the paint is gone and the pencil drawing under it is left on cream paper
vec3 pencil(vec3 c, vec3 soft, float level) {
	vec3 k = vec3(0.3, 0.59, 0.11); float l = dot(c, k), s = dot(soft, k);
	float v = 0.80 + (l - s) * 2.6 + (l - 0.55) * (l < 0.55 ? 0.30 : 0.42);
	v = mix(smoothstep(0.02, 0.96, v), clamp(pow(l, 0.75) * 1.12 + (l - s) * 0.8, 0.0, 1.0), dusk);
	vec3 blank = mix(lead.rgb, page.rgb, v);
	c = max(mix(blank, c, level), vec3(0.0));      // above 1 the paint is richer than new, for a moment
	return c * mix(vec3(1.0), vec3(0.72, 1.12, 1.30), dusk * 3.2 * level * max(0.0, 1.0 - level) * (1.0 - smoothstep(0.15, 0.5, dot(c, k))));   // violet turns to green by way of teal, not grey
}
float colour_level(vec3 w) {
	float r = length(w.xz) + sin(w.x * 1.7 + w.z * 1.1) * 0.8;
	return mix(colour_a, colour_b, 1.0 - smoothstep(colour_wave - 5.0, colour_wave, r));
}
