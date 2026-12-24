shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "common.gdshaderinc"
// A low bank of torn mist where the page curves out of sight
uniform vec4 hz_l : source_color; uniform vec4 hz_m : source_color; uniform vec4 hz_r : source_color;
global uniform float travel;
float h1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float n1(float x) { float i = floor(x); float f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(h1(i), h1(i + 1.0), f); }
void fragment() {
	float x = UV.x * 26.0; float y = 1.0 - UV.y; float t = gtime;
	float top = .42 + .30 * n1(x * .8 + t * .10) + .16 * n1(x * 2.1 - t * .16) + .06 * n1(x * 6.0);
	float a = smoothstep(top, top - .42, y) * smoothstep(0.0, .22, y);
	float lvl = mix(colour_a, colour_b, smoothstep(30.0, 60.0, colour_wave));
	vec3 hz = horizon(SCREEN_UV.x, hz_l.rgb, hz_m.rgb, hz_r.rgb); hz = mix(hz, vec3(1.0, .985, .95), .28);
	ALBEDO = pencil(hz, hz, lvl); ALPHA = a * .86;
}
